import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import 'attribution_config.dart';
import 'consent_service.dart';
import '../utils/web_url_helper.dart';
import 'cookie_interop_stub.dart' if (dart.library.js_interop) 'cookie_interop_web.dart';

class AttributionService {
  static final AttributionService instance = AttributionService._();
  AttributionService._();

  static const String _ftFallbackKey = 'ebs_ft_fallback_v1';
  static const String _ltFallbackKey = 'ebs_lt_fallback_v1';
  static const String _sessionKey = 'ebs_mkt_session_id_v1';

  TouchPointData? _firstTouch;
  TouchPointData? _lastTouch;
  String? _sessionId;
  bool _initialized = false;
  bool _visitLogged = false;
  Timer? _heartbeatTimer;
  Timer? _routePingDebounce;

  TouchPointData? get firstTouch => _firstTouch;
  TouchPointData? get lastTouch => _lastTouch;
  String get currentChannel => (_lastTouch ?? _firstTouch)?.channel ?? 'Direct';

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _sessionId = prefs.getString(_sessionKey);
      final isNewSession = _sessionId == null || _sessionId!.isEmpty;
      if (isNewSession) {
        _sessionId = _generateUuidV4();
        await prefs.setString(_sessionKey, _sessionId!);
      }

      _firstTouch = await _readTouch(
        AttributionConfig.firstTouchCookieName,
        _ftFallbackKey,
        prefs,
      );
      _lastTouch = await _readTouch(
        AttributionConfig.lastTouchCookieName,
        _ltFallbackKey,
        prefs,
      );

      final initialUrl = getInitialLandingUrl();
      final initialRef = getInitialReferrer();
      await captureUrlAndReferrer(
        rawUrl: initialUrl,
        rawReferrer: initialRef,
        isNewSession: isNewSession,
        prefs: prefs,
      );
      if (!_visitLogged && _sessionId != null && _sessionId!.isNotEmpty) {
        _postHeartbeat();
      }
      if (_sessionId != null && _sessionId!.isNotEmpty) {
        registerLeaveBeacon('${ApiEndpoints.baseUrl}/api/v1/tracking/leave', _sessionId!);
        WebUrlHelper.onRouteChanged = _scheduleRoutePing;
      }
      _startHeartbeat();
    } catch (_) {}
  }

  Future<void> captureUrlAndReferrer({
    required String rawUrl,
    String? rawReferrer,
    bool isNewSession = false,
    SharedPreferences? prefs,
  }) async {
    final params = _extractQueryParams(rawUrl);
    final excludedRef = AttributionConfig.isExcludedReferrer(rawReferrer);
    final cleanRef = excludedRef ? null : rawReferrer?.trim();
    final hasCampaign = _hasCampaignParams(params);
    final hasExtRef = cleanRef != null && cleanRef.isNotEmpty;

    if (!isNewSession && !hasCampaign && !hasExtRef && _firstTouch != null) {
      return;
    }

    final channel = AttributionConfig.classifyChannel(
      params: params,
      referrer: cleanRef,
    );
    final sanitizedUrl = AttributionConfig.sanitizeLandingUrl(rawUrl);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final touch = TouchPointData(
      channel: channel,
      utmSource: _opt(params['utm_source']),
      utmMedium: _opt(params['utm_medium']),
      utmCampaign: _opt(params['utm_campaign']),
      utmTerm: _opt(params['utm_term']),
      utmContent: _opt(params['utm_content']),
      utmId: _opt(params['utm_id']),
      fbclid: _opt(params['fbclid']),
      gclid: _opt(params['gclid']),
      gbraid: _opt(params['gbraid']),
      wbraid: _opt(params['wbraid']),
      srsltid: _opt(params['srsltid']),
      msclkid: _opt(params['msclkid']),
      referrer: cleanRef,
      landingPageUrl: sanitizedUrl.isEmpty ? null : sanitizedUrl,
      visitedAt: nowIso,
    );

    final store = prefs ?? await SharedPreferences.getInstance();

    // First touch: save once and never overwrite while it exists
    if (_firstTouch == null) {
      _firstTouch = touch;
      await _writeTouch(
        AttributionConfig.firstTouchCookieName,
        _ftFallbackKey,
        AttributionConfig.firstTouchDays,
        touch,
        store,
      );
    }

    // Last touch: update on new session if missing, or whenever campaign params / external referrer arrive
    if (_lastTouch == null || hasCampaign || hasExtRef) {
      _lastTouch = touch;
      await _writeTouch(
        AttributionConfig.lastTouchCookieName,
        _ltFallbackKey,
        AttributionConfig.lastTouchDays,
        touch,
        store,
      );
    }

    if (!_visitLogged && (_sessionId != null && _sessionId!.isNotEmpty)) {
      _visitLogged = true;
      _postVisitToServer();
    }
  }

  Map<String, dynamic> getAttributionPayload({String? eventId}) {
    final consentGranted = ConsentService.instance.isMarketingGranted;
    final fbp = consentGranted ? readBrowserCookie('_fbp') : null;
    final fbc = consentGranted ? readBrowserCookie('_fbc') : null;
    final gaRaw = consentGranted ? readBrowserCookie('_ga') : null;
    final gaClientId = _parseGaClientId(gaRaw);

    return {
      if (_sessionId != null) 'sessionId': _sessionId,
      if (eventId != null && eventId.isNotEmpty) 'eventId': eventId,
      'currentPage': getCurrentBrowserPath(),
      'consentMarketing': consentGranted,
      if (fbp != null && fbp.isNotEmpty) 'fbp': fbp,
      if (fbc != null && fbc.isNotEmpty) 'fbc': fbc,
      if (gaClientId != null && gaClientId.isNotEmpty) 'gaClientId': gaClientId,
      if (_firstTouch != null) 'firstTouch': _firstTouch!.toJson(),
      if (_lastTouch != null) 'lastTouch': _lastTouch!.toJson(),
    };
  }

  String generateEventId(String prefix) {
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
  }

  void trackViewContent({
    required String contentId,
    required String contentName,
    required double value,
    String? category,
  }) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final eventId = generateEventId('vc');
    trackMetaPixelEvent('ViewContent', {
      'content_ids': [contentId],
      'content_name': contentName,
      if (category != null && category.isNotEmpty) 'content_category': category,
      'content_type': 'product',
      'value': value,
      'currency': 'INR',
    }, eventId);
    final gaItem = {
      'item_id': contentId,
      'item_name': contentName,
      if (category != null && category.isNotEmpty) 'item_category': category,
      'price': value,
      'quantity': 1,
    };
    trackGaEvent('view_item', {
      'currency': 'INR',
      'value': value,
      'items': [gaItem],
    });
    pushDataLayerEvent({
      'event': 'view_item',
      'ecommerce': {
        'currency': 'INR',
        'value': value,
        'items': [gaItem],
      },
    });
  }

  void trackAddToCart({
    required String contentId,
    required String contentName,
    required double unitPrice,
    int quantity = 1,
    String? variantLabel,
  }) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final total = unitPrice * quantity;
    final eventId = generateEventId('atc');
    trackMetaPixelEvent('AddToCart', {
      'content_ids': [contentId],
      'content_name': contentName,
      'content_type': 'product',
      'value': total,
      'currency': 'INR',
    }, eventId);
    final gaItem = {
      'item_id': contentId,
      'item_name': contentName,
      if (variantLabel != null && variantLabel.isNotEmpty) 'item_variant': variantLabel,
      'price': unitPrice,
      'quantity': quantity,
    };
    trackGaEvent('add_to_cart', {
      'currency': 'INR',
      'value': total,
      'items': [gaItem],
    });
    pushDataLayerEvent({
      'event': 'add_to_cart',
      'ecommerce': {
        'currency': 'INR',
        'value': total,
        'items': [gaItem],
      },
    });
  }

  void trackInitiateCheckout({
    required List<String> contentIds,
    required int numItems,
    double? value,
  }) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final eventId = generateEventId('ic');
    trackMetaPixelEvent('InitiateCheckout', {
      if (contentIds.isNotEmpty) 'content_ids': contentIds,
      'content_type': 'product',
      'num_items': numItems,
      if (value != null && value > 0) 'value': value,
      'currency': 'INR',
    }, eventId);
    trackGaEvent('begin_checkout', {
      'currency': 'INR',
      if (value != null && value > 0) 'value': value,
    });
    pushDataLayerEvent({
      'event': 'begin_checkout',
      'ecommerce': {
        'currency': 'INR',
        if (value != null && value > 0) 'value': value,
      },
    });
  }

  void trackSearch({required String searchString}) {
    final trimmed = searchString.trim();
    if (trimmed.isEmpty || !ConsentService.instance.isMarketingGranted) return;
    final eventId = generateEventId('srch');
    trackMetaPixelEvent('Search', {
      'search_string': trimmed,
      'content_type': 'product',
    }, eventId);
    trackGaEvent('search', {'search_term': trimmed});
    pushDataLayerEvent({'event': 'search', 'search_term': trimmed});
  }

  void trackAddToWishlist({
    required String contentId,
    required String contentName,
    required double value,
  }) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final eventId = generateEventId('wl');
    trackMetaPixelEvent('AddToWishlist', {
      'content_ids': [contentId],
      'content_name': contentName,
      'content_type': 'product',
      'value': value,
      'currency': 'INR',
    }, eventId);
    final gaItem = {
      'item_id': contentId,
      'item_name': contentName,
      'price': value,
      'quantity': 1,
    };
    trackGaEvent('add_to_wishlist', {
      'currency': 'INR',
      'value': value,
      'items': [gaItem],
    });
    pushDataLayerEvent({
      'event': 'add_to_wishlist',
      'ecommerce': {'currency': 'INR', 'value': value, 'items': [gaItem]},
    });
  }

  void trackLead({
    required String leadType,
    String? contentName,
    String? eventId,
  }) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final eid = (eventId != null && eventId.isNotEmpty) ? eventId : generateEventId('lead');
    trackMetaPixelEvent('Lead', {
      'content_category': leadType,
      if (contentName != null && contentName.isNotEmpty) 'content_name': contentName,
    }, eid);
    trackGaEvent('generate_lead', {
      'lead_type': leadType,
      if (contentName != null && contentName.isNotEmpty) 'lead_source': contentName,
    });
    pushDataLayerEvent({
      'event': 'generate_lead',
      'lead_type': leadType,
      if (contentName != null && contentName.isNotEmpty) 'lead_source': contentName,
    });
  }

  void trackContact({required String clickType, String target = ''}) {
    if (!ConsentService.instance.isMarketingGranted) return;
    final eventId = generateEventId('cnt');
    trackMetaPixelEvent('Contact', {
      'content_category': clickType,
      if (target.isNotEmpty) 'content_name': target,
    }, eventId);
    trackGaEvent('contact', {
      'contact_method': clickType,
      if (target.isNotEmpty) 'contact_target': target,
    });
    pushDataLayerEvent({
      'event': 'contact',
      'contact_method': clickType,
      if (target.isNotEmpty) 'contact_target': target,
    });
  }

  Future<void> logClick({required String clickType, String target = ''}) async {
    trackContact(clickType: clickType, target: target);
    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}/api/v1/tracking/click');
      final body = {
        'clickType': clickType,
        'target': target,
        ...getAttributionPayload(),
      };
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<void> _postVisitToServer() => _postTracking('/api/v1/tracking/visit');

  void _scheduleRoutePing() {
    _routePingDebounce?.cancel();
    _routePingDebounce = Timer(const Duration(seconds: 2), () {
      _postHeartbeat();
    });
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _postHeartbeat();
    });
  }

  Future<void> _postHeartbeat() {
    if (_sessionId == null || _sessionId!.isEmpty) return Future.value();
    return _postTracking('/api/v1/tracking/heartbeat');
  }

  Future<void> _postTracking(String path) async {
    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
      await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(getAttributionPayload()),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<TouchPointData?> _readTouch(
    String cookieName,
    String fallbackKey,
    SharedPreferences prefs,
  ) async {
    final cookieVal = readBrowserCookie(cookieName);
    final raw = (cookieVal != null && cookieVal.isNotEmpty)
        ? cookieVal
        : prefs.getString(fallbackKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return TouchPointData.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeTouch(
    String cookieName,
    String fallbackKey,
    int days,
    TouchPointData touch,
    SharedPreferences prefs,
  ) async {
    final encoded = jsonEncode(touch.toJson());
    writeFirstPartyCookie(cookieName, encoded, days);
    await prefs.setString(fallbackKey, encoded);
  }

  static Map<String, String> _extractQueryParams(String rawUrl) {
    final result = <String, String>{};
    if (rawUrl.trim().isEmpty) return result;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return result;
    result.addAll(uri.queryParameters);
    if (uri.fragment.contains('?')) {
      final fragQuery = uri.fragment.substring(uri.fragment.indexOf('?') + 1);
      final fragUri = Uri.tryParse('https://placeholder.local/?$fragQuery');
      if (fragUri != null) {
        result.addAll(fragUri.queryParameters);
      }
    }
    return result;
  }

  static bool _hasCampaignParams(Map<String, String> params) {
    const keys = [
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_term',
      'utm_content',
      'utm_id',
      'fbclid',
      'gclid',
      'gbraid',
      'wbraid',
      'srsltid',
      'msclkid',
    ];
    return keys.any((k) => (params[k] ?? '').trim().isNotEmpty);
  }

  static String? _parseGaClientId(String? gaCookie) {
    if (gaCookie == null || gaCookie.isEmpty) return null;
    final parts = gaCookie.split('.');
    if (parts.length >= 4) {
      return '${parts[2]}.${parts[3]}';
    }
    return gaCookie;
  }

  static String? _opt(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static String _generateUuidV4() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-${hex(bytes[10])}${hex(bytes[11])}'
        '${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }
}
