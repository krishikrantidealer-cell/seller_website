import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/di/injection_container.dart';
import '../../core/network/websocket_service.dart';
import 'catalog_models.dart';

/// Status of an agricultural order (aligned with backend & Shiprocket lifecycle)
enum OrderStatus {
  pending,
  confirmed,
  packed,
  processing,
  shipped,
  inTransit,
  outForDelivery,
  delivered,
  rtoInitiated,
  rtoInTransit,
  rtoDelivered,
  cancelled,
}

extension OrderStatusExtension on OrderStatus {
  static OrderStatus fromBackend(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'PENDING':
      case 'PENDING_PAYMENT':
        return OrderStatus.pending;
      case 'CONFIRMED':
      case 'AWAITING_SELLER_RESPONSE':
      case 'ACCEPTED':
        return OrderStatus.confirmed;
      case 'PACKED':
        return OrderStatus.packed;
      case 'PROCESSING':
        return OrderStatus.processing;
      case 'SHIPPED':
      case 'DISPATCHED':
        return OrderStatus.shipped;
      case 'IN_TRANSIT':
      case 'IN TRANSIT':
        return OrderStatus.inTransit;
      case 'OUT_FOR_DELIVERY':
        return OrderStatus.outForDelivery;
      case 'DELIVERED':
        return OrderStatus.delivered;
      case 'RTO_INITIATED':
        return OrderStatus.rtoInitiated;
      case 'RTO_IN_TRANSIT':
        return OrderStatus.rtoInTransit;
      case 'RTO_DELIVERED':
      case 'RETURNED':
        return OrderStatus.rtoDelivered;
      case 'CANCELLED':
      case 'CANCELLED_BY_CUSTOMER':
      case 'CANCELLED_BY_SYSTEM':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending Confirmation';
      case OrderStatus.confirmed:
        return 'Order Confirmed';
      case OrderStatus.packed:
        return 'Packed & Label Ready';
      case OrderStatus.processing:
        return 'Packed & Quality Checked';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.inTransit:
        return 'In Transit';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.rtoInitiated:
        return 'RTO Initiated';
      case OrderStatus.rtoInTransit:
        return 'RTO In Transit';
      case OrderStatus.rtoDelivered:
        return 'Returned to Origin';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.pending:
        return const Color(0xFFD97706); // Amber
      case OrderStatus.confirmed:
        return const Color(0xFF2563EB); // Blue
      case OrderStatus.packed:
      case OrderStatus.processing:
        return const Color(0xFF0891B2); // Cyan
      case OrderStatus.shipped:
      case OrderStatus.inTransit:
        return const Color(0xFF7C3AED); // Purple
      case OrderStatus.outForDelivery:
        return const Color(0xFF0284C7); // Sky Blue
      case OrderStatus.delivered:
        return const Color(0xFF16A34A); // Green
      case OrderStatus.rtoInitiated:
      case OrderStatus.rtoInTransit:
      case OrderStatus.rtoDelivered:
        return const Color(0xFFEA580C); // Deep Orange
      case OrderStatus.cancelled:
        return const Color(0xFFDC2626); // Crimson
    }
  }

  Color get backgroundColor {
    switch (this) {
      case OrderStatus.pending:
        return const Color(0xFFFFFBEB);
      case OrderStatus.confirmed:
        return const Color(0xFFEFF6FF);
      case OrderStatus.packed:
      case OrderStatus.processing:
        return const Color(0xFFECFEFF);
      case OrderStatus.shipped:
      case OrderStatus.inTransit:
        return const Color(0xFFF5F3FF);
      case OrderStatus.outForDelivery:
        return const Color(0xFFF0F9FF);
      case OrderStatus.delivered:
        return const Color(0xFFF0FDF4);
      case OrderStatus.rtoInitiated:
      case OrderStatus.rtoInTransit:
      case OrderStatus.rtoDelivered:
        return const Color(0xFFFFF7ED);
      case OrderStatus.cancelled:
        return const Color(0xFFFEF2F2);
    }
  }

  IconData get icon {
    switch (this) {
      case OrderStatus.pending:
        return Icons.hourglass_top_rounded;
      case OrderStatus.confirmed:
        return Icons.check_circle_outline_rounded;
      case OrderStatus.packed:
      case OrderStatus.processing:
        return Icons.inventory_2_outlined;
      case OrderStatus.shipped:
      case OrderStatus.inTransit:
        return Icons.local_shipping_outlined;
      case OrderStatus.outForDelivery:
        return Icons.directions_bike_rounded;
      case OrderStatus.delivered:
        return Icons.task_alt_rounded;
      case OrderStatus.rtoInitiated:
      case OrderStatus.rtoInTransit:
      case OrderStatus.rtoDelivered:
        return Icons.assignment_return_outlined;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }
}

/// A specific checkpoint along the shipment path
class TrackingCheckpoint {
  final String title;
  final String description;
  final String date;
  final String time;
  final String location;
  final bool isCompleted;
  final bool isCurrent;

  const TrackingCheckpoint({
    required this.title,
    required this.description,
    required this.date,
    required this.time,
    required this.location,
    this.isCompleted = false,
    this.isCurrent = false,
  });
}

/// Item inside a placed order
class OrderItemRecord {
  final ProductItem product;
  final ProductVariant variant;
  final int quantity;
  final double unitPrice;

  const OrderItemRecord({
    required this.product,
    required this.variant,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => unitPrice * quantity;
}

/// Complete representation of an order placed by the farmer
class OrderModel {
  final String id;
  final String backendId;
  final DateTime orderDate;
  final OrderStatus status;
  final List<OrderItemRecord> items;
  final double subtotal;
  final double shippingFee;
  final double discount;
  final double taxAmount;
  final double totalAmount;
  final double codDue;
  final double onlineAmountCaptured;
  final String paymentMethod;
  final bool isPaid;
  final String deliveryAddress;
  final String recipientName;
  final String recipientPhone;
  final String sellerName;
  final String courierName;
  final String awbNumber;
  final String trackingUrl;
  final String shipmentStatus;
  final String estimatedDelivery;
  final String? deliveryAgentName;
  final String? deliveryAgentPhone;
  final List<TrackingCheckpoint> trackingHistory;
  final List<TrackingCheckpoint> statusHistory;

  const OrderModel({
    required this.id,
    this.backendId = '',
    required this.orderDate,
    required this.status,
    required this.items,
    required this.subtotal,
    this.shippingFee = 0.0,
    this.discount = 0.0,
    this.taxAmount = 0.0,
    required this.totalAmount,
    this.codDue = 0.0,
    this.onlineAmountCaptured = 0.0,
    required this.paymentMethod,
    this.isPaid = false,
    required this.deliveryAddress,
    required this.recipientName,
    required this.recipientPhone,
    this.sellerName = 'EBS BioCrop Science',
    required this.courierName,
    required this.awbNumber,
    this.trackingUrl = '',
    this.shipmentStatus = '',
    required this.estimatedDelivery,
    this.deliveryAgentName,
    this.deliveryAgentPhone,
    required this.trackingHistory,
    this.statusHistory = const [],
  });

  int get totalItemCount => items.fold(0, (sum, i) => sum + i.quantity);
  bool get hasAwb => awbNumber.trim().isNotEmpty;
  String get effectiveTrackingUrl => trackingUrl.trim().isNotEmpty
      ? trackingUrl.trim()
      : (hasAwb ? 'https://shiprocket.co/tracking/${awbNumber.trim()}' : '');
  bool get canCancel => status == OrderStatus.pending && backendId.trim().isNotEmpty;
  bool get isCod =>
      paymentMethod.toUpperCase().contains('COD') ||
      paymentMethod.toUpperCase().contains('CASH');
  bool get isInTransit =>
      status == OrderStatus.shipped ||
      status == OrderStatus.inTransit ||
      status == OrderStatus.outForDelivery;
  bool get isActive =>
      status == OrderStatus.pending ||
      status == OrderStatus.confirmed ||
      status == OrderStatus.packed ||
      status == OrderStatus.processing ||
      isInTransit;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String formatDate(DateTime dt) {
    final m = (dt.month >= 1 && dt.month <= 12) ? _months[dt.month - 1] : 'Jan';
    return '${dt.day} $m ${dt.year}';
  }

  static String formatTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $period';
  }

  String get formattedPlacedDateTime => '${formatDate(orderDate)}, ${formatTime(orderDate)}';

  static DateTime? _parseDateTime(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    if (raw is List && raw.length >= 3) {
      return DateTime(
        (raw[0] as num).toInt(),
        (raw[1] as num).toInt(),
        (raw[2] as num).toInt(),
        raw.length > 3 ? (raw[3] as num).toInt() : 0,
        raw.length > 4 ? (raw[4] as num).toInt() : 0,
        raw.length > 5 ? (raw[5] as num).toInt() : 0,
      );
    }
    return null;
  }

  static String _resolveImageUrl(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    const gcsBucketBase = 'https://storage.googleapis.com/sellerhub-prod-media-us';
    final clean = s.startsWith('/') ? s.substring(1) : s;
    return '$gcsBucketBase/$clean';
  }

  factory OrderModel.fromBackendJson(Map<String, dynamic> json) {
    final backendId = (json['id'] ?? '').toString().trim();
    final orderNumber = (json['orderNumber'] ?? json['id'] ?? '').toString().trim();
    final orderDate = _parseDateTime(json['placedAt'] ?? json['createdAt']) ?? DateTime.now();

    final status = OrderStatusExtension.fromBackend(json['overallStatus']?.toString());
    final rawItems = (json['items'] is List) ? (json['items'] as List) : const [];
    final items = <OrderItemRecord>[];
    String resolvedSellerName = '';
    for (final raw in rawItems) {
      if (raw is! Map) continue;
      final snap = raw['productSnapshot'] is Map ? Map<String, dynamic>.from(raw['productSnapshot'] as Map) : const <String, dynamic>{};
      final varSnap = raw['variantSnapshot'] is Map ? Map<String, dynamic>.from(raw['variantSnapshot'] as Map) : const <String, dynamic>{};
      final title = (snap['title'] ?? raw['title'] ?? 'Agricultural Product').toString();
      final variantLabel = (snap['variantLabel'] ?? varSnap['label'] ?? raw['variantLabel'] ?? 'Standard').toString();
      final qty = (raw['quantity'] is num) ? (raw['quantity'] as num).toInt() : 1;
      final unitPrice = (raw['unitPrice'] is num) ? (raw['unitPrice'] as num).toDouble() : 0.0;
      final listPrice = (raw['listPrice'] is num && (raw['listPrice'] as num) > 0)
          ? (raw['listPrice'] as num).toDouble()
          : unitPrice;
      final imageUrl = _resolveImageUrl(
        (snap['imageUrl']?.toString().trim().isNotEmpty == true)
            ? snap['imageUrl']
            : (snap['imageObjectName'] ?? raw['imageUrl']),
      );
      final itemSeller = (raw['sellerName'] ?? snap['sellerName'] ?? '').toString().trim();
      if (resolvedSellerName.isEmpty && itemSeller.isNotEmpty) {
        resolvedSellerName = itemSeller;
      }
      final prod = ProductItem(
        id: (raw['productId'] ?? '').toString(),
        title: title,
        technicalName: (snap['technicalName'] ?? '').toString(),
        vendor: itemSeller.isNotEmpty ? itemSeller : 'EBS BioCrop Science',
        imageUrl: imageUrl,
        displayRate: unitPrice,
        printedMrp: listPrice,
        category: (snap['categoryName'] ?? snap['category'] ?? '').toString(),
        packSize: variantLabel,
      );
      final variant = ProductVariant(
        id: (raw['variantId'] ?? '').toString(),
        label: variantLabel,
        displayRate: unitPrice,
        printedMrp: listPrice,
      );
      items.add(OrderItemRecord(product: prod, variant: variant, quantity: qty, unitPrice: unitPrice));
    }

    final financial = json['financialSummary'] is Map ? Map<String, dynamic>.from(json['financialSummary'] as Map) : const <String, dynamic>{};
    final payment = json['payment'] is Map ? Map<String, dynamic>.from(json['payment'] as Map) : const <String, dynamic>{};
    final addr = json['shippingAddress'] is Map ? Map<String, dynamic>.from(json['shippingAddress'] as Map) : const <String, dynamic>{};
    final fuls = json['sellerFulfillments'] is List ? json['sellerFulfillments'] as List : const [];
    Map<String, dynamic> shipment = const {};
    if (fuls.isNotEmpty && fuls.first is Map) {
      final firstFul = fuls.first as Map;
      if (resolvedSellerName.isEmpty && firstFul['sellerSnapshot'] is Map) {
        final trade = ((firstFul['sellerSnapshot'] as Map)['tradeName'] ?? '').toString().trim();
        if (trade.isNotEmpty) resolvedSellerName = trade;
      }
      final ships = firstFul['shipments'];
      if (ships is List && ships.isNotEmpty && ships.first is Map) {
        shipment = Map<String, dynamic>.from(ships.first as Map);
      }
    }

    final totalAmount = (financial['currentOrderTotal'] is num)
        ? (financial['currentOrderTotal'] as num).toDouble()
        : items.fold(0.0, (s, i) => s + i.totalPrice);
    final shippingFee = (financial['deliveryCharges'] is num)
        ? (financial['deliveryCharges'] as num).toDouble()
        : ((financial['shippingCharge'] is num) ? (financial['shippingCharge'] as num).toDouble() : 0.0);
    final discountTotal = (financial['discountTotal'] is num) ? (financial['discountTotal'] as num).toDouble() : 0.0;
    final taxTotal = (financial['taxTotal'] is num) ? (financial['taxTotal'] as num).toDouble() : 0.0;
    final codDue = (financial['codDue'] is num) ? (financial['codDue'] as num).toDouble() : 0.0;
    final onlineCaptured = (financial['onlineAmountCaptured'] is num) ? (financial['onlineAmountCaptured'] as num).toDouble() : 0.0;
    final gmv = (financial['grossMerchandiseValue'] is num && (financial['grossMerchandiseValue'] as num) > 0)
        ? (financial['grossMerchandiseValue'] as num).toDouble()
        : (totalAmount - shippingFee + discountTotal).clamp(0.0, double.infinity);

    final payStatus = (payment['status'] ?? '').toString().toUpperCase();
    final addrParts = [
      addr['addressLine1'],
      addr['villageArea'],
      addr['landmark'],
      addr['cityTehsil'],
      addr['state'],
      addr['pincode'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).map((e) => e.toString().trim()).toSet().join(', ');

    final rawScans = shipment['trackingEvents'] is List ? shipment['trackingEvents'] as List : const [];
    final checkpoints = <TrackingCheckpoint>[];
    for (int i = 0; i < rawScans.length; i++) {
      final s = rawScans[i];
      if (s is! Map) continue;
      final scanDt = _parseDateTime(s['scannedAt']);
      checkpoints.add(TrackingCheckpoint(
        title: (s['status'] ?? 'Shipment Update').toString(),
        description: (s['instructions'] ?? s['status'] ?? '').toString(),
        date: scanDt != null ? formatDate(scanDt) : '',
        time: scanDt != null ? formatTime(scanDt) : '',
        location: (s['location'] ?? '').toString(),
        isCompleted: true,
        isCurrent: i == rawScans.length - 1,
      ));
    }

    final rawHistory = json['statusHistory'] is List ? json['statusHistory'] as List : const [];
    final historyEvents = <TrackingCheckpoint>[];
    for (int i = 0; i < rawHistory.length; i++) {
      final h = rawHistory[i];
      if (h is! Map) continue;
      final dt = _parseDateTime(h['occurredAt']);
      final st = OrderStatusExtension.fromBackend(h['status']?.toString());
      historyEvents.add(TrackingCheckpoint(
        title: st.displayName,
        description: (h['note'] ?? '').toString().trim(),
        date: dt != null ? formatDate(dt) : '',
        time: dt != null ? formatTime(dt) : '',
        location: '',
        isCompleted: true,
        isCurrent: i == rawHistory.length - 1,
      ));
    }

    final awb = (shipment['trackingNumber'] ?? '').toString().trim();
    final rawTrackUrl = (shipment['trackingUrl'] ?? '').toString().trim();
    final trackUrl = rawTrackUrl.isNotEmpty
        ? rawTrackUrl
        : (awb.isNotEmpty ? 'https://shiprocket.co/tracking/$awb' : '');
    final rawEtd = (shipment['estimatedDeliveryDate'] ?? '').toString().trim();
    String formatEtd(String raw) {
      final parsed = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
      if (parsed != null) return formatDate(parsed);
      return raw;
    }
    String fallbackDateWindow(DateTime placed) {
      final start = placed.add(const Duration(days: 4));
      final end = placed.add(const Duration(days: 6));
      if (start.month == end.month && start.year == end.year) {
        final m = (start.month >= 1 && start.month <= 12) ? _months[start.month - 1] : 'Jan';
        return '${start.day}–${end.day} $m ${start.year}';
      }
      return '${formatDate(start)} – ${formatDate(end)}';
    }
    final estDelivery = rawEtd.isNotEmpty
        ? formatEtd(rawEtd)
        : (status == OrderStatus.delivered
            ? 'Delivered'
            : (status == OrderStatus.rtoDelivered
                ? 'Returned to Origin'
                : (status == OrderStatus.cancelled
                    ? 'Cancelled'
                    : fallbackDateWindow(orderDate))));

    return OrderModel(
      id: orderNumber,
      backendId: backendId,
      orderDate: orderDate,
      status: status,
      items: items,
      subtotal: gmv,
      shippingFee: shippingFee,
      discount: discountTotal,
      taxAmount: taxTotal,
      totalAmount: totalAmount,
      codDue: codDue,
      onlineAmountCaptured: onlineCaptured,
      paymentMethod: (payment['paymentType'] ?? 'PREPAID').toString(),
      isPaid: payStatus == 'CAPTURED' || payStatus == 'PAID',
      deliveryAddress: addrParts.isEmpty ? 'Registered Farm Address' : addrParts,
      recipientName: (addr['name'] ?? 'Customer').toString(),
      recipientPhone: (addr['phoneNumber'] ?? '').toString(),
      sellerName: resolvedSellerName.isNotEmpty ? resolvedSellerName : 'EBS BioCrop Science',
      courierName: (shipment['carrier'] ?? 'Shiprocket').toString(),
      awbNumber: awb,
      trackingUrl: trackUrl,
      shipmentStatus: (shipment['status'] ?? '').toString().trim(),
      estimatedDelivery: estDelivery,
      trackingHistory: checkpoints,
      statusHistory: historyEvents,
    );
  }

  static List<OrderModel> get sampleOrders {
    final prods = ProductItem.sampleProducts;
    return [
      OrderModel(
        id: 'EBS-2026-89412',
        orderDate: DateTime(2026, 10, 18, 9, 45),
        status: OrderStatus.inTransit,
        items: [
          OrderItemRecord(
            product: prods[0],
            variant: prods[0].variants.isNotEmpty ? prods[0].variants[1] : prods[0].defaultVariant,
            quantity: 2,
            unitPrice: 850,
          ),
          OrderItemRecord(
            product: prods[1],
            variant: prods[1].variants.isNotEmpty ? prods[1].variants[1] : prods[1].defaultVariant,
            quantity: 1,
            unitPrice: 420,
          ),
        ],
        subtotal: 2120,
        shippingFee: 0,
        discount: 100,
        totalAmount: 2020,
        paymentMethod: 'Cash on Farm Delivery (COD)',
        isPaid: false,
        deliveryAddress: 'Farm Depot 14, Near Village Canal Gate, Karnal Tehsil, Karnal, Haryana - 132001',
        recipientName: 'Sardar Gurpreet Singh',
        recipientPhone: '+91 98765 43210',
        courierName: 'EBS AgriLogistics Express (BlueDart Agro)',
        awbNumber: 'EBSAWB89201481',
        estimatedDelivery: 'Tomorrow, Oct 20 by 3:00 PM',
        deliveryAgentName: 'Baljit Singh (Karnal Depot)',
        deliveryAgentPhone: '+91 98123 45678',
        trackingHistory: const [
          TrackingCheckpoint(
            title: 'Order Confirmed & Batch Reserved',
            description: 'Order confirmed with genuine BioCrop lab batch verification.',
            date: '18 Oct 2026',
            time: '09:45 AM',
            location: 'EBS Central Krishi Portal',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'Packed & Barcoded',
            description: 'Sealed in tamper-evident agricultural packaging with batch QR code.',
            date: '18 Oct 2026',
            time: '02:15 PM',
            location: 'BioCrop Mega Depot, Sonipat Hub',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'Dispatched in Express Transit',
            description: 'Departed from central warehouse. In transit to Regional Rural Depot.',
            date: '19 Oct 2026',
            time: '06:30 AM',
            location: 'GT Road Freight Corridor, Panipat',
            isCompleted: true,
            isCurrent: true,
          ),
          TrackingCheckpoint(
            title: 'Out for Farm Depot Delivery',
            description: 'Assigned to rural dispatch rider with agro-transit vehicle.',
            date: '20 Oct 2026',
            time: 'Expected 10:00 AM',
            location: 'Karnal Agri Delivery Center',
            isCompleted: false,
          ),
          TrackingCheckpoint(
            title: 'Delivered to Khet / Farm Depot',
            description: 'Recipient signature and OTP delivery confirmation at farm gate.',
            date: '20 Oct 2026',
            time: 'Expected 03:00 PM',
            location: 'Karnal Tehsil, Haryana',
            isCompleted: false,
          ),
        ],
      ),
      OrderModel(
        id: 'EBS-2026-76120',
        orderDate: DateTime(2026, 10, 12, 14, 20),
        status: OrderStatus.delivered,
        items: [
          OrderItemRecord(
            product: prods.length > 2 ? prods[2] : prods[0],
            variant: (prods.length > 2 && prods[2].variants.isNotEmpty) ? prods[2].variants[0] : prods[0].defaultVariant,
            quantity: 4,
            unitPrice: 620,
          ),
        ],
        subtotal: 2480,
        shippingFee: 0,
        discount: 150,
        totalAmount: 2330,
        paymentMethod: 'UPI / Kisan Digital Pay',
        isPaid: true,
        deliveryAddress: 'Main Farm Tube-well Station, Village Nilokheri, Karnal, Haryana - 132117',
        recipientName: 'Sardar Gurpreet Singh',
        recipientPhone: '+91 98765 43210',
        courierName: 'Shiprocket',
        awbNumber: 'DEL994821035',
        estimatedDelivery: 'Delivered on Oct 14, 2026',
        deliveryAgentName: 'Harpreet Verma',
        deliveryAgentPhone: '+91 98987 11223',
        trackingHistory: const [
          TrackingCheckpoint(
            title: 'Order Placed',
            description: 'Payment verified via UPI.',
            date: '12 Oct 2026',
            time: '02:20 PM',
            location: 'EBS Krishi Portal',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'Quality Checked & Packed',
            description: 'Fresh manufacturing lot checked for seal and potency.',
            date: '12 Oct 2026',
            time: '05:40 PM',
            location: 'Central Depot, Sonipat',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'In Transit',
            description: 'Arrived at Karnal Hub.',
            date: '13 Oct 2026',
            time: '09:10 AM',
            location: 'Karnal Freight Yard',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'Out for Delivery',
            description: 'Rider Harpreet Verma dispatched for Nilokheri delivery.',
            date: '14 Oct 2026',
            time: '10:15 AM',
            location: 'Nilokheri Sub-center',
            isCompleted: true,
          ),
          TrackingCheckpoint(
            title: 'Successfully Delivered',
            description: 'Handed over directly to farmer at farm tube-well.',
            date: '14 Oct 2026',
            time: '01:45 PM',
            location: 'Village Nilokheri, Karnal',
            isCompleted: true,
            isCurrent: true,
          ),
        ],
      ),
      OrderModel(
        id: 'EBS-2026-64019',
        orderDate: DateTime(2026, 9, 28, 16, 10),
        status: OrderStatus.delivered,
        items: [
          OrderItemRecord(
            product: prods[1],
            variant: prods[1].defaultVariant,
            quantity: 3,
            unitPrice: 420,
          ),
          OrderItemRecord(
            product: prods[0],
            variant: prods[0].defaultVariant,
            quantity: 1,
            unitPrice: 850,
          ),
        ],
        subtotal: 2110,
        shippingFee: 0,
        discount: 0,
        totalAmount: 2110,
        paymentMethod: 'Cash on Delivery (COD)',
        isPaid: true,
        deliveryAddress: 'Farm Depot 14, Near Village Canal Gate, Karnal, Haryana - 132001',
        recipientName: 'Sardar Gurpreet Singh',
        recipientPhone: '+91 98765 43210',
        courierName: 'EBS Express',
        awbNumber: 'EBSAWB640192',
        estimatedDelivery: 'Delivered on Oct 01, 2026',
        trackingHistory: const [
          TrackingCheckpoint(
            title: 'Delivered',
            description: 'Delivery confirmed with farmer.',
            date: '01 Oct 2026',
            time: '04:15 PM',
            location: 'Karnal, Haryana',
            isCompleted: true,
            isCurrent: true,
          ),
        ],
      ),
    ];
  }
}

/// Global order state management
class OrdersController extends ChangeNotifier {
  static final OrdersController instance = OrdersController._internal();
  OrdersController._internal() {
    _orders = [];
    _wsSub = WebSocketService().orderUpdates.listen((_) {
      fetchOrders();
    });
  }

  late List<OrderModel> _orders;
  String _selectedFilter = 'all'; // 'all', 'active', 'delivered', 'rto', 'cancelled'
  String _searchQuery = '';
  bool _isLoading = false;
  bool _pendingRefresh = false;
  String? _errorMessage;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchOrders() async {
    if (_isLoading) {
      _pendingRefresh = true;
      return;
    }
    _isLoading = true;
    _pendingRefresh = false;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await InjectionContainer.instance.apiClient.get(
        ApiEndpoints.orders,
        queryParameters: {'page': 0, 'size': 50},
        requiresAuth: true,
      );
      final data = res['data'];
      final rawList = (data is Map && data['content'] is List)
          ? data['content'] as List
          : (data is List ? data : const []);
      _orders = rawList
          .whereType<Map>()
          .map((m) => OrderModel.fromBackendJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
      if (_pendingRefresh) {
        _pendingRefresh = false;
        fetchOrders();
      }
    }
  }

  void clear() {
    _orders = [];
    _errorMessage = null;
    notifyListeners();
  }

  void resetForTest() {
    _orders = OrderModel.sampleOrders;
    _selectedFilter = 'all';
    _searchQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }

  List<OrderModel> get allOrders => _orders;
  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;

  int get totalOrderCount => _orders.length;
  int get activeOrderCount => _orders.where((o) => o.isActive).length;
  int get awaitingDispatchCount => _orders.where((o) =>
      o.status == OrderStatus.pending ||
      o.status == OrderStatus.confirmed ||
      o.status == OrderStatus.packed ||
      o.status == OrderStatus.processing).length;
  int get inTransitOrderCount => _orders.where((o) => o.isInTransit).length;
  int get deliveredOrderCount => _orders.where((o) => o.status == OrderStatus.delivered).length;
  int get rtoOrderCount => _orders.where((o) =>
      o.status == OrderStatus.rtoInitiated ||
      o.status == OrderStatus.rtoInTransit ||
      o.status == OrderStatus.rtoDelivered).length;
  int get cancelledOrderCount => _orders.where((o) => o.status == OrderStatus.cancelled).length;

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    _searchQuery = q.trim();
    notifyListeners();
  }

  List<OrderModel> get filteredOrders {
    return _orders.where((order) {
      if (_selectedFilter == 'active') {
        if (!order.isActive) return false;
      } else if (_selectedFilter == 'in_transit') {
        if (!order.isInTransit) return false;
      } else if (_selectedFilter == 'delivered') {
        if (order.status != OrderStatus.delivered) return false;
      } else if (_selectedFilter == 'rto') {
        if (order.status != OrderStatus.rtoInitiated &&
            order.status != OrderStatus.rtoInTransit &&
            order.status != OrderStatus.rtoDelivered) {
          return false;
        }
      } else if (_selectedFilter == 'cancelled') {
        if (order.status != OrderStatus.cancelled) return false;
      }

      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesId = order.id.toLowerCase().contains(query);
        final matchesAwb = order.awbNumber.toLowerCase().contains(query);
        final matchesProduct = order.items.any((item) =>
            item.product.title.toLowerCase().contains(query) ||
            item.product.technicalName.toLowerCase().contains(query));
        if (!matchesId && !matchesAwb && !matchesProduct) return false;
      }

      return true;
    }).toList();
  }

  OrderModel? getOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id || (o.backendId.isNotEmpty && o.backendId == id));
    } catch (_) {
      return null;
    }
  }

  Future<OrderModel?> fetchOrderById(String idOrBackendId) async {
    final existing = getOrderById(idOrBackendId);
    final lookupId = (existing != null && existing.backendId.isNotEmpty)
        ? existing.backendId
        : idOrBackendId;
    if (lookupId.isEmpty) return existing;
    try {
      final res = await InjectionContainer.instance.apiClient.get(
        ApiEndpoints.orderById(lookupId),
        requiresAuth: true,
      );
      final data = res['data'];
      if (data is Map) {
        final updated = OrderModel.fromBackendJson(Map<String, dynamic>.from(data));
        final idx = _orders.indexWhere(
          (o) => o.id == updated.id || (o.backendId.isNotEmpty && o.backendId == updated.backendId),
        );
        if (idx >= 0) {
          _orders[idx] = updated;
        } else {
          _orders.insert(0, updated);
        }
        notifyListeners();
        return updated;
      }
    } catch (_) {
      // Fall back to existing snapshot on transient error
    }
    return existing;
  }

  Future<String?> cancelOrder(String backendId) async {
    if (backendId.trim().isEmpty) return 'Order cannot be cancelled right now.';
    try {
      final res = await InjectionContainer.instance.apiClient.post(
        ApiEndpoints.cancelOrder(backendId.trim()),
        body: const <String, dynamic>{},
        requiresAuth: true,
      );
      final data = res['data'];
      if (data is Map) {
        final updated = OrderModel.fromBackendJson(Map<String, dynamic>.from(data));
        final idx = _orders.indexWhere(
          (o) => o.id == updated.id || (o.backendId.isNotEmpty && o.backendId == updated.backendId),
        );
        if (idx >= 0) {
          _orders[idx] = updated;
        }
        notifyListeners();
      } else {
        await fetchOrders();
      }
      return null; // null = success
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void addOrder(OrderModel order) {
    _orders.insert(0, order);
    notifyListeners();
  }
}
