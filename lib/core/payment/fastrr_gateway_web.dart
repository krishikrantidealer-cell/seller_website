// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:http/http.dart' as http;
import '../constants/api_endpoints.dart';
import '../network/api_client.dart';
import '../storage/token_storage.dart';
import '../tracking/attribution_service.dart';
import 'fastrr_checkout_gateway.dart';

FastrrCheckoutGateway createFastrrGateway() => WebFastrrCheckoutGateway();

class WebFastrrCheckoutGateway implements FastrrCheckoutGateway {
  bool _isInFlight = false;

  @override
  Future<FastrrCheckoutResult> openCheckout({
    required String storeKey,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    String? customerPhone,
    String? customerName,
  }) async {
    if (_isInFlight) {
      return const FastrrCheckoutResult(
        success: false,
        errorMessage: 'Checkout is already open',
      );
    }
    _isInFlight = true;
    final completer = Completer<FastrrCheckoutResult>();
    void finish(FastrrCheckoutResult result) {
      _isInFlight = false;
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    String? checkoutToken;
    String? confirmToken;
    String? apiKey;
    String? storeUrl;
    String? eventId;
    final authToken = await TokenStorage().getAccessToken();
    final reqHeaders = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authToken != null && authToken.isNotEmpty)
        'Authorization': 'Bearer $authToken',
    };
    try {
      final tokenUri = Uri.parse('${ApiEndpoints.baseUrl}${ApiEndpoints.fastrrCheckoutToken}');
      final tokenReqItems = items.map((e) => {
        'productId': e['productId'] ?? e['id'] ?? '',
        if (e['variantId'] != null) 'variantId': e['variantId'],
        'quantity': e['quantity'] ?? 1,
      }).toList();

      eventId = AttributionService.instance.generateEventId('pur');
      final icIds = items
          .map((e) => (e['productId'] ?? e['id'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toList();
      final icCount = items.fold<int>(0, (sum, e) => sum + ((e['quantity'] as num?)?.toInt() ?? 1));
      AttributionService.instance.trackInitiateCheckout(
        contentIds: icIds,
        numItems: icCount > 0 ? icCount : 1,
      );
      final requestBody = jsonEncode({
        'items': tokenReqItems,
        'attribution': AttributionService.instance.getAttributionPayload(eventId: eventId),
        if (customerPhone != null && customerPhone.isNotEmpty) 'phone': customerPhone,
        if (Uri.base.hasAuthority &&
            (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1'))
          'redirectUrl': Uri.base.origin,
      });

      var tokenResp = await http
          .post(
            tokenUri,
            headers: reqHeaders,
            body: requestBody,
          )
          .timeout(const Duration(seconds: 12));

      if (tokenResp.statusCode == 401 && reqHeaders.containsKey('Authorization')) {
        final refreshed = await ApiClient.shared.refreshSessionIfNeeded();
        if (refreshed) {
          final newToken = await TokenStorage().getAccessToken();
          if (newToken != null && newToken.isNotEmpty) {
            reqHeaders['Authorization'] = 'Bearer $newToken';
            tokenResp = await http
                .post(
                  tokenUri,
                  headers: reqHeaders,
                  body: requestBody,
                )
                .timeout(const Duration(seconds: 12));
          }
        }
      }

      final decoded = jsonDecode(tokenResp.body);
      if (tokenResp.statusCode < 200 || tokenResp.statusCode >= 300 || decoded is! Map) {
        final msg = (decoded is Map ? decoded['message'] : null)?.toString() ??
            'Failed to initialize Fastrr Checkout (${tokenResp.statusCode}).';
        _isInFlight = false;
        return FastrrCheckoutResult(success: false, errorMessage: msg);
      }

      final data = decoded['data'];
      if (data is Map) {
        checkoutToken = data['token']?.toString();
        confirmToken = data['confirmToken']?.toString();
        apiKey = data['apiKey']?.toString();
        storeUrl = data['storeUrl']?.toString();
      }
      if (checkoutToken == null || checkoutToken.isEmpty) {
        _isInFlight = false;
        return const FastrrCheckoutResult(
          success: false,
          errorMessage: 'Backend did not return a valid Fastrr checkout token.',
        );
      }
    } catch (e) {
      _isInFlight = false;
      return FastrrCheckoutResult(
        success: false,
        errorMessage: 'Unable to reach checkout server: $e',
      );
    }

    final payload = {
      'token': checkoutToken,
      if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
      if (storeUrl != null && storeUrl.isNotEmpty) 'storeUrl': storeUrl,
      'storeKey': storeKey,
      'amount': totalAmount,
      'currency': 'INR',
      'items': items,
      if (customerPhone != null && customerPhone.isNotEmpty) 'phone': customerPhone,
      if (customerName != null && customerName.isNotEmpty) 'name': customerName,
    };

    try {
      final hasLauncher = globalContext.has('launchFastrrCheckout');
      if (!hasLauncher) {
        _isInFlight = false;
        return const FastrrCheckoutResult(
          success: false,
          errorMessage: 'Fastrr Checkout SDK not detected in browser.',
        );
      }

      final successCallback = ((JSString responseJson) {
        final raw = responseJson.toDart;
        unawaited(() async {
          String? orderId;
          try {
            final parsed = jsonDecode(raw);
            final Map<String, dynamic> confirmPayload =
                parsed is Map ? Map<String, dynamic>.from(parsed) : <String, dynamic>{};
            final nestedData = confirmPayload['data'] is Map
                ? Map<String, dynamic>.from(confirmPayload['data'] as Map)
                : null;
            orderId = (confirmPayload['order_id'] ??
                    confirmPayload['orderId'] ??
                    confirmPayload['fastrr_order_id'] ??
                    confirmPayload['cart_id'] ??
                    confirmPayload['cartId'] ??
                    confirmPayload['id'] ??
                    nestedData?['order_id'] ??
                    nestedData?['orderId'] ??
                    nestedData?['fastrr_order_id'] ??
                    nestedData?['cart_id'] ??
                    nestedData?['cartId'] ??
                    nestedData?['id'])
                ?.toString();
            if (confirmPayload['items'] == null && confirmPayload['line_items'] == null) {
              confirmPayload['items'] = items
                  .map((e) => {
                        'productId': e['productId'] ?? e['id'] ?? '',
                        if (e['variantId'] != null) 'variantId': e['variantId'],
                        'quantity': e['quantity'] ?? 1,
                      })
                  .toList();
            }
            if (customerPhone != null &&
                customerPhone.isNotEmpty &&
                confirmPayload['phone'] == null) {
              confirmPayload['phone'] = customerPhone;
            }
            if (customerName != null &&
                customerName.isNotEmpty &&
                confirmPayload['customer_name'] == null) {
              confirmPayload['customer_name'] = customerName;
            }
            if (confirmToken != null && confirmToken.isNotEmpty) {
              confirmPayload['confirmToken'] = confirmToken;
              confirmPayload['fastrrToken'] = checkoutToken;
            }
            confirmPayload['attribution'] =
                AttributionService.instance.getAttributionPayload(eventId: eventId);
            if (orderId == null || orderId.isEmpty) {
              finish(FastrrCheckoutResult(
                success: false,
                errorMessage:
                    'Order ID missing from checkout response. Please check My Orders or contact support.',
                rawResponse: raw,
              ));
              return;
            }
            final confirmResp = await http
                .post(
                  Uri.parse('${ApiEndpoints.baseUrl}${ApiEndpoints.fastrrCheckoutConfirm}'),
                  headers: reqHeaders,
                  body: jsonEncode(confirmPayload),
                )
                .timeout(const Duration(seconds: 10));
            if (confirmResp.statusCode < 200 || confirmResp.statusCode >= 300) {
              finish(FastrrCheckoutResult(
                success: false,
                errorMessage:
                    'Order confirmation failed (${confirmResp.statusCode}). Please check My Orders or contact support.',
                rawResponse: raw,
              ));
              return;
            }
            try {
              String txId = orderId;
              double txValue = totalAmount;
              final confirmJson = jsonDecode(confirmResp.body);
              if (confirmJson is Map) {
                final data = confirmJson['data'] is Map ? confirmJson['data'] as Map : confirmJson;
                final cgId = (data['checkoutGroupId'] ?? '').toString().trim();
                final ordNum = (data['orderNumber'] ?? '').toString().trim();
                if (ordNum.isNotEmpty) {
                  txId = ordNum;
                } else if (cgId.isNotEmpty) {
                  txId = cgId;
                }
                final parsedTotal = double.tryParse('${data['totalAmount'] ?? ''}');
                if (parsedTotal != null && parsedTotal > 0) txValue = parsedTotal;
              }
              final gaItems = items
                  .map((e) => <String, dynamic>{
                        'item_id': (e['variantId'] ?? e['productId'] ?? e['id'] ?? '').toString(),
                        if (e['title'] != null) 'item_name': e['title'].toString(),
                        'quantity': int.tryParse('${e['quantity'] ?? 1}') ?? 1,
                        if (e['price'] != null) 'price': double.tryParse('${e['price']}') ?? 0.0,
                      })
                  .toList();
              AttributionService.instance.trackPurchase(
                transactionId: txId,
                value: txValue,
                items: gaItems,
                eventId: eventId,
              );
            } catch (_) {}
          } catch (e) {
            finish(FastrrCheckoutResult(
              success: false,
              errorMessage: 'Failed to confirm order with server: $e',
              rawResponse: raw,
            ));
            return;
          }
          finish(FastrrCheckoutResult(
            success: true,
            rawResponse: raw,
          ));
        }());
      }).toJS;

      final dismissCallback = (() {
        finish(const FastrrCheckoutResult(
          success: false,
          errorMessage: 'Checkout dismissed by customer',
        ));
      }).toJS;

      final failureCallback = ((JSString error) {
        finish(FastrrCheckoutResult(
          success: false,
          errorMessage: error.toDart,
        ));
      }).toJS;

      globalContext.callMethod(
        'launchFastrrCheckout'.toJS,
        jsonEncode(payload).toJS,
        successCallback,
        dismissCallback,
        failureCallback,
      );
    } catch (e) {
      finish(FastrrCheckoutResult(
        success: false,
        errorMessage: e.toString(),
      ));
    }

    return completer.future;
  }
}
