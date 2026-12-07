import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/order_models.dart';
import '../product_detail/product_detail_view.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';
import 'widgets/order_shared_widgets.dart';

/// Reactive Order Detail screen with 5-stage milestone stepper,
/// prominent live Shiprocket tracking link card, IST courier scan timeline,
/// real product thumbnails, full price/GST breakdown, and order cancellation.
class OrderDetailView extends StatefulWidget {
  final OrderModel order;

  const OrderDetailView({
    super.key,
    required this.order,
  });

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isRefreshing = false;
  bool _isCancelling = false;

  OrderModel get _liveOrder =>
      OrdersController.instance.getOrderById(widget.order.id) ??
      (widget.order.backendId.isNotEmpty
          ? OrdersController.instance.getOrderById(widget.order.backendId)
          : null) ??
      widget.order;

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/orders/${Uri.encodeComponent(widget.order.id)}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshOrder();
    });
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/orders/${Uri.encodeComponent(widget.order.id)}');
    super.dispose();
  }

  Future<void> _refreshOrder() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final lookup = _liveOrder.backendId.isNotEmpty ? _liveOrder.backendId : _liveOrder.id;
      await OrdersController.instance.fetchOrderById(lookup);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 17),
            const SizedBox(width: 8),
            TrText(message, style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: AppColors.primaryCrimson,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _repeatOrder(OrderModel order) {
    for (final item in order.items) {
      CartController.instance.addItem(item.product, item.variant, item.quantity);
    }
    _scaffoldKey.currentState?.openEndDrawer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TrText(
          'Added all items from #${order.id} to your cart',
          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.primaryCrimson,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _buySingleItemAgain(OrderItemRecord item) {
    CartController.instance.addItem(item.product, item.variant, item.quantity);
    _scaffoldKey.currentState?.openEndDrawer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TrText(
          'Added ${item.product.title} to your cart',
          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.primaryCrimson,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmCancelOrder(OrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: TrText(
          'Cancel Order #${order.id}?',
          style: GoogleFonts.mukta(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: TrText(
          'Are you sure you want to cancel this order? This action cannot be undone.',
          style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: TrText('Keep Order', style: GoogleFonts.mukta(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: TrText('Yes, Cancel', style: GoogleFonts.mukta(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isCancelling = true);
    final err = await OrdersController.instance.cancelOrder(order.backendId);
    if (!mounted) return;
    setState(() => _isCancelling = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'Order #${order.id} has been cancelled.',
          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        backgroundColor: err == null ? AppColors.primaryCrimson : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OrdersController.instance,
      builder: (context, _) {
        final order = _liveOrder;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          endDrawer: const QuickCartDrawer(),
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxHeight <= 1.0 || constraints.maxWidth <= 1.0) {
                return const SizedBox.shrink();
              }

              final isMobile = constraints.maxWidth < 900;
              final sidePadding = isMobile ? 12.0 : 28.0;

              return Column(
                children: [
                  if (isMobile)
                    _buildMobileAppBar(context, order)
                  else ...[
                    // Sticky Desktop Nav Header
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x10000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const TopInfoBar(),
                          MainNavHeader(
                            onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                          ),
                        ],
                      ),
                    ),
                    // Pinned Desktop Breadcrumb Bar
                    _buildPinnedBreadcrumb(context, order, sidePadding, false),
                  ],
                  if (_isRefreshing || _isCancelling)
                    const LinearProgressIndicator(
                      minHeight: 2.5,
                      color: AppColors.primaryCrimson,
                      backgroundColor: Color(0xFFE2E8F0),
                    ),

                  // Main Scrollable Body
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryCrimson,
                      onRefresh: _refreshOrder,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(sidePadding, isMobile ? 12 : 14, sidePadding, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Order Header Summary Card
                            _buildOrderHeaderCard(context, order, isMobile),
                            const SizedBox(height: 12),

                            if (isMobile) ...[
                              _buildLiveTrackingCard(context, order, true),
                              const SizedBox(height: 12),
                              _buildOrderedItemsCard(context, order, true),
                              const SizedBox(height: 12),
                              _buildDeliveryAddressCard(order, true),
                              const SizedBox(height: 12),
                              _buildPaymentBreakdownCard(order, true),
                              const SizedBox(height: 12),
                              _buildSupportCard(context, order, true),
                            ] else ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 68,
                                    child: Column(
                                      children: [
                                        _buildLiveTrackingCard(context, order, false),
                                        const SizedBox(height: 14),
                                        _buildOrderedItemsCard(context, order, false),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 32,
                                    child: Column(
                                      children: [
                                        _buildDeliveryAddressCard(order, false),
                                        const SizedBox(height: 12),
                                        _buildPaymentBreakdownCard(order, false),
                                        const SizedBox(height: 12),
                                        _buildSupportCard(context, order, false),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            SizedBox(height: isMobile ? 76 : 36),
                            if (!isMobile) const WebFooter(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMobileAppBar(BuildContext context, OrderModel order) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, size: 22, color: AppColors.textPrimary),
                  tooltip: 'Back to My Orders',
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TrText(
                        'Order #${order.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      TrText(
                        order.status.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: order.status.color,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isRefreshing ? null : _refreshOrder,
                  tooltip: 'Refresh live tracking',
                  icon: _isRefreshing
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCrimson),
                        )
                      : const Icon(Icons.refresh_rounded, size: 21, color: AppColors.primaryDarkGreen),
                ),
                IconButton(
                  onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                  tooltip: 'Cart',
                  icon: const Icon(Icons.shopping_bag_outlined, size: 21, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinnedBreadcrumb(
    BuildContext context,
    OrderModel order,
    double sidePadding,
    bool isMobile,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: sidePadding, vertical: isMobile ? 8 : 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 15, color: AppColors.primaryDarkGreen),
                  const SizedBox(width: 5),
                  TrText(
                    isMobile ? 'Orders' : 'Back to My Orders',
                    style: GoogleFonts.mukta(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TrText(
              'Order #${order.id}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: _isRefreshing ? null : _refreshOrder,
            tooltip: 'Refresh order status',
            icon: _isRefreshing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCrimson),
                  )
                : const Icon(Icons.refresh_rounded, size: 19, color: AppColors.primaryDarkGreen),
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderHeaderCard(BuildContext context, OrderModel order, bool isMobile) {
    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_rounded, size: 14, color: AppColors.textPrimary),
                      const SizedBox(width: 5),
                      Text(
                        order.id,
                        style: GoogleFonts.mukta(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () => _copyToClipboard(order.id, 'Order ID copied!'),
                        child: const Icon(Icons.copy_rounded, size: 13.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                OrderStatusBadge(status: order.status, compact: true),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TrText(
                    'Placed ${order.formattedPlacedDateTime} • ${order.totalItemCount} item${order.totalItemCount == 1 ? '' : 's'}',
                    style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(width: 6),
                OrderPaymentBadge(order: order),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 12),
            if (order.hasAwb) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => launchShiprocketTracking(context, order),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: TrText('Track Live on Shiprocket', style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _repeatOrder(order),
                    icon: const Icon(Icons.repeat_rounded, size: 15),
                    label: TrText('Buy Again', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryCrimson,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showOrderInvoiceDialog(context, order),
                    icon: const Icon(Icons.receipt_outlined, size: 15),
                    label: TrText('Tax Invoice', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
            if (order.canCancel) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isCancelling ? null : () => _confirmCancelOrder(order),
                  icon: _isCancelling
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFDC2626)),
                        )
                      : const Icon(Icons.cancel_outlined, size: 15),
                  label: TrText('Cancel Order', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.receipt_long_rounded, size: 14, color: AppColors.textPrimary),
                                const SizedBox(width: 5),
                                Text(
                                  order.id,
                                  style: GoogleFonts.mukta(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                InkWell(
                                  onTap: () => _copyToClipboard(order.id, 'Order ID copied!'),
                                  child: const Icon(Icons.copy_rounded, size: 13.5, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          OrderStatusBadge(status: order.status, compact: true),
                          OrderPaymentBadge(order: order),
                        ],
                      ),
                      const SizedBox(height: 4),
                      TrText(
                        'Placed on ${order.formattedPlacedDateTime}  •  ${order.totalItemCount} item${order.totalItemCount == 1 ? '' : 's'}  •  ₹${order.totalAmount.toStringAsFixed(0)}',
                        style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (order.hasAwb)
                      ElevatedButton.icon(
                        onPressed: () => launchShiprocketTracking(context, order),
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: TrText('Track Live', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: () => _repeatOrder(order),
                      icon: const Icon(Icons.repeat_rounded, size: 14),
                      label: TrText('Buy Again', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryCrimson,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showOrderInvoiceDialog(context, order),
                      icon: const Icon(Icons.receipt_outlined, size: 14),
                      label: TrText('Invoice', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    if (order.canCancel)
                      OutlinedButton.icon(
                        onPressed: _isCancelling ? null : () => _confirmCancelOrder(order),
                        icon: _isCancelling
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFDC2626)),
                              )
                            : const Icon(Icons.cancel_outlined, size: 14),
                        label: TrText('Cancel', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Hero Section: 5-stage visual stepper + prominent Shiprocket Tracking Link Card + live scan timeline.
  Widget _buildLiveTrackingCard(BuildContext context, OrderModel order, bool isMobile) {
    final isCancelled = order.status == OrderStatus.cancelled;
    final isRto = order.status == OrderStatus.rtoInitiated ||
        order.status == OrderStatus.rtoInTransit ||
        order.status == OrderStatus.rtoDelivered;

    // Prefer real Shiprocket scan events (latest on top), fallback to order statusHistory
    final List<TrackingCheckpoint> timelineItems = order.trackingHistory.isNotEmpty
        ? order.trackingHistory.reversed.toList()
        : order.statusHistory.reversed.toList();

    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.local_shipping_outlined, color: AppColors.primaryCrimson, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TrText(
                      'Shipment & Live Tracking',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 14.5 : 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      order.courierName,
                      style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 5-Stage Milestone Stepper (or Cancelled / RTO banner)
          if (isCancelled)
            _statusAlertBanner(
              icon: Icons.cancel_rounded,
              color: const Color(0xFFDC2626),
              bg: const Color(0xFFFEF2F2),
              title: 'Order Cancelled',
              subtitle: 'This order was cancelled and will not be shipped.',
            )
          else if (isRto)
            _statusAlertBanner(
              icon: Icons.assignment_return_rounded,
              color: const Color(0xFFEA580C),
              bg: const Color(0xFFFFF7ED),
              title: order.status.displayName,
              subtitle: 'Shipment is being returned to the seller warehouse.',
            )
          else
            _buildMilestoneStepper(order, isMobile),

          const SizedBox(height: 16),

          // Prominent Shiprocket Tracking Link Box
          if (!isCancelled) _buildTrackingLinkBox(context, order, isMobile),

          // Detailed Courier Scan Timeline
          if (timelineItems.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 14),
            TrText(
              order.trackingHistory.isNotEmpty ? 'Live Courier Updates' : 'Order Activity',
              style: GoogleFonts.mukta(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(timelineItems.length, (index) {
              final cp = timelineItems[index];
              final isLatest = index == 0;
              final isLast = index == timelineItems.length - 1;
              return _buildTimelineRow(cp, isLatest: isLatest, isLast: isLast, isMobile: isMobile);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildMilestoneStepper(OrderModel order, bool isMobile) {
    final activeStep = _milestoneIndex(order.status);
    const steps = [
      ('Placed', Icons.receipt_long_rounded),
      ('Confirmed', Icons.check_circle_outline_rounded),
      ('Packed', Icons.inventory_2_outlined),
      ('Shipped', Icons.local_shipping_outlined),
      ('Delivered', Icons.task_alt_rounded),
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final leftStep = i ~/ 2;
            final completed = activeStep > leftStep;
            return Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: completed ? AppColors.primaryCrimson : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }
          final idx = i ~/ 2;
          final isDone = activeStep >= idx;
          final isCurrent = activeStep == idx;
          final step = steps[idx];
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isMobile ? 28 : 34,
                height: isMobile ? 28 : 34,
                decoration: BoxDecoration(
                  color: isDone ? AppColors.primaryCrimson : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDone ? AppColors.primaryCrimson : const Color(0xFFCBD5E1),
                    width: isCurrent ? 2.5 : 1.5,
                  ),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  isDone && !isCurrent ? Icons.check_rounded : step.$2,
                  size: isMobile ? 14 : 16,
                  color: isDone ? Colors.white : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 5),
              TrText(
                step.$1,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 10 : 11.5,
                  fontWeight: isCurrent ? FontWeight.w800 : (isDone ? FontWeight.w700 : FontWeight.w500),
                  color: isDone ? AppColors.primaryDarkGreen : AppColors.textMuted,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  int _milestoneIndex(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.confirmed:
        return 1;
      case OrderStatus.packed:
      case OrderStatus.processing:
        return 2;
      case OrderStatus.shipped:
      case OrderStatus.inTransit:
      case OrderStatus.outForDelivery:
        return 3;
      case OrderStatus.delivered:
        return 4;
      case OrderStatus.rtoInitiated:
      case OrderStatus.rtoInTransit:
      case OrderStatus.rtoDelivered:
      case OrderStatus.cancelled:
        return 0;
    }
  }

  Widget _buildTrackingLinkBox(BuildContext context, OrderModel order, bool isMobile) {
    if (order.hasAwb) {
      return Container(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFEFF6FF), Color(0xFFF8FAFC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TrText(
                      'Shiprocket Live Tracking Link',
                      style: GoogleFonts.mukta(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'AWB: ',
                          style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textMuted),
                        ),
                        SelectableText(
                          order.awbNumber,
                          style: GoogleFonts.robotoMono(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _copyToClipboard(order.awbNumber, 'AWB number copied!'),
                          child: const Icon(Icons.copy_rounded, size: 14, color: Color(0xFF2563EB)),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => launchShiprocketTracking(context, order),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: TrText(
                    'Track Live on Shiprocket',
                    style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => launchShiprocketTracking(context, order),
              child: Text(
                order.effectiveTrackingUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.robotoMono(
                  fontSize: 11,
                  color: const Color(0xFF2563EB),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Pre-AWB state
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.hourglass_top_rounded, size: 18, color: Color(0xFFD97706)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  'Awaiting Courier Pickup & Tracking Link',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                TrText(
                  'Your order is registered with Shiprocket. Once packed and handed over to the courier, your AWB number and live Shiprocket tracking link will appear here automatically.',
                  style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineRow(TrackingCheckpoint cp, {required bool isLatest, required bool isLast, required bool isMobile}) {
    final timestamp = [cp.date, cp.time].where((s) => s.trim().isNotEmpty).join(' • ');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: isLatest ? 12 : 9,
                  height: isLatest ? 12 : 9,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: isLatest ? AppColors.primaryCrimson : const Color(0xFF94A3B8),
                    shape: BoxShape.circle,
                    boxShadow: isLatest
                        ? [
                            BoxShadow(
                              color: AppColors.primaryCrimson.withValues(alpha: 0.35),
                              blurRadius: 6,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isMobile) ...[
                    Text(
                      cp.title,
                      style: GoogleFonts.mukta(
                        fontSize: 13,
                        fontWeight: isLatest ? FontWeight.w800 : FontWeight.w700,
                        color: isLatest ? AppColors.primaryDarkGreen : AppColors.textPrimary,
                      ),
                    ),
                    if (timestamp.isNotEmpty)
                      Text(
                        timestamp,
                        style: GoogleFonts.mukta(fontSize: 11, color: AppColors.textMuted),
                      ),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            cp.title,
                            style: GoogleFonts.mukta(
                              fontSize: 13,
                              fontWeight: isLatest ? FontWeight.w800 : FontWeight.w700,
                              color: isLatest ? AppColors.primaryDarkGreen : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (timestamp.isNotEmpty)
                          Text(
                            timestamp,
                            style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  if (cp.location.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              cp.location,
                              style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (cp.description.trim().isNotEmpty && cp.description.trim() != cp.title.trim())
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        cp.description,
                        style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderedItemsCard(BuildContext context, OrderModel order, bool isMobile) {
    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TrText(
                'Ordered Items (${order.items.length})',
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 14.5 : 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              TrText(
                'Sold by ${order.sellerName}',
                style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 12),
          ...List.generate(order.items.length, (idx) {
            final item = order.items[idx];
            final isLast = idx == order.items.length - 1;
            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () {
                        if (item.product.id.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProductDetailView(product: item.product)),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: OrderProductThumbnail(
                        imageUrl: item.product.imageUrl,
                        size: isMobile ? 64 : 74,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: () {
                              if (item.product.id.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => ProductDetailView(product: item.product)),
                                );
                              }
                            },
                            child: TrText(
                              item.product.title,
                              style: GoogleFonts.mukta(
                                fontSize: isMobile ? 13.5 : 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.variant.label,
                                  style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                                ),
                              ),
                              Text(
                                'Qty: ${item.quantity} × ₹${item.unitPrice.toStringAsFixed(0)}',
                                style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '₹${item.totalPrice.toStringAsFixed(0)}',
                                style: GoogleFonts.mukta(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _buySingleItemAgain(item),
                                icon: const Icon(Icons.add_shopping_cart_rounded, size: 13),
                                label: TrText('Buy Again', style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryCrimson,
                                  side: const BorderSide(color: Color(0xFFBBF7D0)),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!isLast) ...[
                  const SizedBox(height: 12),
                  const Divider(color: Color(0xFFF1F5F9), height: 1),
                  const SizedBox(height: 12),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDeliveryAddressCard(OrderModel order, bool isMobile) {
    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18, color: AppColors.primaryCrimson),
              const SizedBox(width: 7),
              TrText(
                'Delivery Address',
                style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.recipientName,
            style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          if (order.recipientPhone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              order.recipientPhone,
              style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primaryDarkGreen),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            order.deliveryAddress,
            style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdownCard(OrderModel order, bool isMobile) {
    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_outlined, size: 18, color: AppColors.primaryCrimson),
                  const SizedBox(width: 7),
                  TrText(
                    'Payment Summary',
                    style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ],
              ),
              OrderPaymentBadge(order: order),
            ],
          ),
          const SizedBox(height: 12),
          _priceRow('Item Subtotal', '₹${order.subtotal.toStringAsFixed(0)}'),
          if (order.discount > 0) ...[
            const SizedBox(height: 5),
            _priceRow('Discount / Savings', '-₹${order.discount.toStringAsFixed(0)}', valueColor: AppColors.primaryCrimson),
          ],
          const SizedBox(height: 5),
          _priceRow(
            'Delivery Charges',
            order.shippingFee > 0 ? '₹${order.shippingFee.toStringAsFixed(0)}' : 'FREE',
            valueColor: order.shippingFee > 0 ? AppColors.textPrimary : AppColors.primaryCrimson,
          ),
          if (order.taxAmount > 0) ...[
            const SizedBox(height: 5),
            _priceRow('GST Included', '₹${order.taxAmount.toStringAsFixed(0)}'),
          ],
          const SizedBox(height: 10),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TrText('Grand Total', style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w800)),
              Text(
                '₹${order.totalAmount.toStringAsFixed(0)}',
                style: GoogleFonts.mukta(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryCrimson),
              ),
            ],
          ),
          if (order.codDue > 0 && order.onlineAmountCaptured > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _priceRow('Paid Online', '₹${order.onlineAmountCaptured.toStringAsFixed(0)}', valueColor: AppColors.primaryCrimson),
                  const SizedBox(height: 3),
                  _priceRow('Balance Due on Delivery', '₹${order.codDue.toStringAsFixed(0)}', valueColor: const Color(0xFFC2410C)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSupportCard(BuildContext context, OrderModel order, bool isMobile) {
    final cleanDigits = AppConstants.helplineNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final waText = Uri.encodeComponent(
      'Hello EBS Krishi Dukaan Support, I need help with Order #${order.id}'
      '${order.hasAwb ? ' (AWB: ${order.awbNumber})' : ''}.',
    );

    return _cardShell(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.support_agent_rounded, size: 18, color: AppColors.primaryCrimson),
              const SizedBox(width: 7),
              TrText(
                'Need Help with this Order?',
                style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TrText(
            'Get instant support for delivery updates, address changes, or crop dosage advice.',
            style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse('https://wa.me/$cleanDigits?text=$waText');
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.chat_rounded, size: 15),
                  label: TrText('WhatsApp', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showOrderHelpSheet(context, order),
                  icon: const Icon(Icons.call_rounded, size: 15),
                  label: TrText('Call Support', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TrText(label, style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textSecondary)),
        Text(
          value,
          style: GoogleFonts.mukta(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _statusAlertBanner({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(title, style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
                TrText(subtitle, style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardShell({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(18)}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
