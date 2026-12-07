import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/order_models.dart';
import 'order_detail_view.dart';
import 'widgets/order_shared_widgets.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';

/// Redesigned My Orders screen with real product thumbnails, accurate KPI pills,
/// pinned filter/search bar, shimmer loading, and direct Shiprocket tracking links.
class MyOrdersView extends StatefulWidget {
  final String? initialOrderId;

  const MyOrdersView({
    super.key,
    this.initialOrderId,
  });

  @override
  State<MyOrdersView> createState() => _MyOrdersViewState();
}

class _MyOrdersViewState extends State<MyOrdersView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/orders');
    _searchController = TextEditingController(text: OrdersController.instance.searchQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await OrdersController.instance.fetchOrders();
      if (widget.initialOrderId != null && mounted) {
        final ord = OrdersController.instance.getOrderById(widget.initialOrderId!);
        if (ord != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => OrderDetailView(order: ord)),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/orders');
    _searchController.dispose();
    super.dispose();
  }

  void _openDetail(OrderModel order) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderDetailView(order: order)),
    );
  }

  void _repeatOrder(OrderModel order) {
    for (final item in order.items) {
      CartController.instance.addItem(item.product, item.variant, item.quantity);
    }
    _scaffoldKey.currentState?.openEndDrawer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: TrText(
                'Added ${order.items.length} item(s) from #${order.id} to your cart',
                style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryCrimson,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([OrdersController.instance, LanguageController.instance]),
      builder: (context, _) {
        final ctrl = OrdersController.instance;
        final orders = ctrl.filteredOrders;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          endDrawer: const QuickCartDrawer(),
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxHeight <= 1.0 || constraints.maxWidth <= 1.0) {
                return const SizedBox.shrink();
              }

              final isMobile = constraints.maxWidth < 860;
              final sidePadding = isMobile ? 12.0 : 28.0;
              final filterBarHeight = isMobile ? 96.0 : 54.0;

              return Column(
                children: [
                  if (isMobile)
                    _buildMobileAppBar(context, ctrl)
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
                    _buildPinnedBreadcrumb(context, ctrl, sidePadding, false),
                  ],

                  // Scrollable Orders Content
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primaryCrimson,
                      onRefresh: () => ctrl.fetchOrders(),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          // Pinned Filter & Search Bar
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _OrdersFilterHeaderDelegate(
                              height: filterBarHeight,
                              sidePadding: sidePadding,
                              child: _buildFilterAndSearchBar(ctrl, isMobile),
                            ),
                          ),

                          // Loading / Error / Empty / List
                          if (ctrl.isLoading && ctrl.allOrders.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(sidePadding, 14, sidePadding, 36),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (_, _) => _buildSkeletonCard(isMobile),
                                  childCount: 3,
                                ),
                              ),
                            )
                          else if (ctrl.errorMessage != null && ctrl.allOrders.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(sidePadding, 20, sidePadding, 40),
                              sliver: SliverToBoxAdapter(
                                child: _buildErrorState(ctrl, isMobile),
                              ),
                            )
                          else if (orders.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(sidePadding, 20, sidePadding, 40),
                              sliver: SliverToBoxAdapter(
                                child: _buildEmptyState(ctrl, isMobile),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(sidePadding, 12, sidePadding, isMobile ? 84 : 40),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildOrderCard(orders[index], isMobile),
                                  ),
                                  childCount: orders.length,
                                ),
                              ),
                            ),

                          if (!isMobile) const SliverToBoxAdapter(child: WebFooter()),
                        ],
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

  Widget _buildMobileAppBar(BuildContext context, OrdersController ctrl) {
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
                  tooltip: 'Back',
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Row(
                    children: [
                      TrText(
                        'My Orders',
                        style: GoogleFonts.mukta(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (ctrl.totalOrderCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.softRose,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${ctrl.totalOrderCount}',
                            style: GoogleFonts.mukta(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryCrimson,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: ctrl.isLoading ? null : () => ctrl.fetchOrders(),
                  tooltip: 'Refresh orders',
                  icon: ctrl.isLoading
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
    OrdersController ctrl,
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
                    'Back',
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
            child: Row(
              children: [
                TrText(
                  'Home',
                  style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
                ),
                Flexible(
                  child: TrText(
                    'My Orders & Tracking',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: ctrl.isLoading ? null : () => ctrl.fetchOrders(),
            tooltip: 'Refresh orders',
            icon: ctrl.isLoading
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

  Widget _buildFilterAndSearchBar(OrdersController ctrl, bool isMobile) {
    final filters = [
      ('all', 'All (${ctrl.totalOrderCount})'),
      ('active', 'Active (${ctrl.activeOrderCount})'),
      ('in_transit', 'In Transit (${ctrl.inTransitOrderCount})'),
      ('delivered', 'Delivered (${ctrl.deliveredOrderCount})'),
      ('rto', 'Returns (${ctrl.rtoOrderCount})'),
      ('cancelled', 'Cancelled (${ctrl.cancelledOrderCount})'),
    ];

    final pillsWidget = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = ctrl.selectedFilter == f.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => ctrl.setFilter(f.$1),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryCrimson : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryCrimson : const Color(0xFFCBD5E1),
                  ),
                ),
                child: TrText(
                  f.$2,
                  style: GoogleFonts.mukta(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    final searchBox = SizedBox(
      height: 38,
      child: TextField(
        controller: _searchController,
        onChanged: ctrl.setSearchQuery,
        style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: LanguageController.instance.current.code == 'en'
              ? 'Search Order ID, AWB, or product...'
              : 'ऑर्डर आईडी, AWB या उत्पाद खोजें...',
          hintStyle: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted),
          prefixIcon: const Icon(Icons.search_rounded, size: 17, color: AppColors.textMuted),
          suffixIcon: ctrl.searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    ctrl.setSearchQuery('');
                  },
                  icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.4),
          ),
        ),
      ),
    );

    if (isMobile) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          pillsWidget,
          const SizedBox(height: 8),
          searchBox,
        ],
      );
    }

    return Row(
      children: [
        Expanded(flex: 6, child: pillsWidget),
        const SizedBox(width: 14),
        Expanded(flex: 4, child: searchBox),
      ],
    );
  }

  Widget _buildOrderCard(OrderModel order, bool isMobile) {
    final items = order.items;

    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Metadata Strip (Compact)
          Container(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16, vertical: isMobile ? 8 : 7),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_long_rounded, size: 14, color: AppColors.textPrimary),
                        const SizedBox(width: 5),
                        Text(
                          order.id,
                          style: GoogleFonts.mukta(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '• ${order.formattedPlacedDateTime}',
                      style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
                OrderStatusBadge(status: order.status, compact: true),
              ],
            ),
          ),

          // Clickable Order Body (Compact on Desktop: actions inline on the right)
          InkWell(
            onTap: () => _openDetail(order),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16, vertical: isMobile ? 10 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (items.isEmpty)
                              TrText(
                                'Agricultural Order',
                                style: GoogleFonts.mukta(
                                  fontSize: isMobile ? 13.5 : 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              )
                            else
                              for (int i = 0; i < items.length; i++) ...[
                                if (i > 0)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                                  ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    OrderProductThumbnail(
                                      imageUrl: items[i].product.imageUrl,
                                      size: isMobile ? 50 : 54,
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          TrText(
                                            items[i].product.title,
                                            maxLines: isMobile ? 2 : 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.mukta(
                                              fontSize: isMobile ? 13 : 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Wrap(
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            spacing: 8,
                                            runSpacing: 2,
                                            children: [
                                              TrText(
                                                '${items[i].variant.label.isNotEmpty ? items[i].variant.label : 'Standard'} × ${items[i].quantity}',
                                                style: GoogleFonts.mukta(
                                                  fontSize: 11.5,
                                                  color: AppColors.textMuted,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              Text(
                                                '₹${items[i].totalPrice.toStringAsFixed(0)}',
                                                style: GoogleFonts.mukta(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  TrText(
                                    'Order Total (${order.totalItemCount} ${order.totalItemCount == 1 ? 'item' : 'items'})',
                                    style: GoogleFonts.mukta(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    '₹${order.totalAmount.toStringAsFixed(0)}',
                                    style: GoogleFonts.mukta(
                                      fontSize: isMobile ? 14.5 : 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  OrderPaymentBadge(order: order),
                                ],
                              ),
                            ),
                            if (!isMobile) ...[
                              const SizedBox(height: 8),
                              _buildShipmentStrip(order, false),
                            ],
                          ],
                        ),
                      ),
                      if (!isMobile) ...[
                        const SizedBox(width: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (order.hasAwb)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ElevatedButton.icon(
                                  onPressed: () => launchShiprocketTracking(context, order),
                                  icon: const Icon(Icons.open_in_new_rounded, size: 13.5),
                                  label: TrText('Track Live', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ),
                            ElevatedButton.icon(
                              onPressed: () => _openDetail(order),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 13.5),
                              label: TrText('Details', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryCrimson,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _repeatOrder(order),
                              icon: const Icon(Icons.repeat_rounded, size: 13.5),
                              label: TrText('Buy Again', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              onPressed: () => showOrderInvoiceDialog(context, order),
                              tooltip: 'Tax Invoice',
                              icon: const Icon(Icons.receipt_outlined, size: 18, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  if (isMobile) ...[
                    const SizedBox(height: 8),
                    _buildShipmentStrip(order, true),
                  ],
                ],
              ),
            ),
          ),

          // Mobile-Only Action Footer (Desktop actions are inline above for compact height)
          if (isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => (order.hasAwb && order.isInTransit)
                          ? launchShiprocketTracking(context, order)
                          : _openDetail(order),
                      icon: Icon(
                        (order.hasAwb && order.isInTransit)
                            ? Icons.open_in_new_rounded
                            : Icons.arrow_forward_rounded,
                        size: 14,
                      ),
                      label: TrText(
                        (order.hasAwb && order.isInTransit) ? 'Track Live' : 'View Details',
                        style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (order.hasAwb && order.isInTransit)
                            ? const Color(0xFF2563EB)
                            : AppColors.primaryCrimson,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _repeatOrder(order),
                      icon: const Icon(Icons.repeat_rounded, size: 14),
                      label: TrText('Buy Again', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => showOrderInvoiceDialog(context, order),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Icon(Icons.receipt_outlined, size: 17, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShipmentStrip(OrderModel order, bool isMobile) {
    if (order.status == OrderStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, size: 15, color: Color(0xFFDC2626)),
            const SizedBox(width: 7),
            Expanded(
              child: TrText(
                'This order was cancelled.',
                style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF991B1B)),
              ),
            ),
          ],
        ),
      );
    }

    if (order.hasAwb) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_shipping_outlined, size: 16, color: Color(0xFF2563EB)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${order.courierName} • AWB: ${order.awbNumber}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF1E3A8A)),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => launchShiprocketTracking(context, order),
              child: TrText(
                'Track ↗',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF2563EB),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (order.status == OrderStatus.delivered) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.task_alt_rounded, size: 15, color: Color(0xFF16A34A)),
            const SizedBox(width: 7),
            Expanded(
              child: TrText(
                'Delivered',
                style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF166534)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 7),
          Expanded(
            child: TrText(
              'Preparing shipment via Shiprocket',
              style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonCard(bool isMobile) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _skeletonBar(140, 14),
              _skeletonBar(96, 22, radius: 12),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _skeletonBar(68, 68, radius: 10),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _skeletonBar(double.infinity, 14),
                    const SizedBox(height: 8),
                    _skeletonBar(150, 12),
                    const SizedBox(height: 8),
                    _skeletonBar(90, 16),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _skeletonBar(double width, double height, {double radius = 6}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _buildErrorState(OrdersController ctrl, bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 24 : 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 44, color: AppColors.textMuted),
          const SizedBox(height: 12),
          TrText(
            'Could not load your orders',
            style: GoogleFonts.mukta(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          TrText(
            'Please check your connection and try again.',
            style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => ctrl.fetchOrders(),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: TrText('Retry', style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryCrimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(OrdersController ctrl, bool isMobile) {
    final isFiltered = ctrl.selectedFilter != 'all' || ctrl.searchQuery.isNotEmpty;
    return Container(
      padding: EdgeInsets.all(isMobile ? 28 : 44),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFF0FDF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_bag_outlined, size: 36, color: AppColors.primaryCrimson),
          ),
          const SizedBox(height: 14),
          TrText(
            isFiltered ? 'No matching orders found' : 'No orders placed yet',
            style: GoogleFonts.mukta(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          TrText(
            isFiltered
                ? 'Try clearing your search or switching the status filter.'
                : 'Your placed orders and live Shiprocket tracking links will appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () {
              if (isFiltered) {
                _searchController.clear();
                ctrl.setSearchQuery('');
                ctrl.setFilter('all');
              } else {
                Navigator.maybePop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryCrimson,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: TrText(
              isFiltered ? 'Show All Orders' : 'Browse Products',
              style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final double sidePadding;
  final Widget child;

  _OrdersFilterHeaderDelegate({
    required this.height,
    required this.sidePadding,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: sidePadding, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent ? const Color(0xFFE2E8F0) : Colors.transparent,
          ),
        ),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _OrdersFilterHeaderDelegate oldDelegate) =>
      height != oldDelegate.height || sidePadding != oldDelegate.sidePadding || child != oldDelegate.child;
}
