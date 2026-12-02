import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/recently_viewed_state.dart';
import '../../data/services/product_api_service.dart';
import '../../logic/product/product_bloc.dart';
import '../category/category_detail_view.dart';
import '../product_detail/product_detail_view.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/product_card.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';

/// Full list screen for all Recently Viewed products.
class RecentlyViewedView extends StatefulWidget {
  const RecentlyViewedView({super.key});

  @override
  State<RecentlyViewedView> createState() => _RecentlyViewedViewState();
}

class _RecentlyViewedViewState extends State<RecentlyViewedView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final productBloc = context.watch<ProductBloc?>();
    final allProducts = (productBloc != null && productBloc.state.products.isNotEmpty)
        ? productBloc.state.products
        : ProductController.instance.products;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: MobileNavigationDrawer(
        onCategorySelected: (catId, subcat) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CategoryDetailView(
                initialCategoryId: catId,
                initialSubcategory: subcat,
              ),
            ),
          );
        },
      ),
      endDrawer: const QuickCartDrawer(),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TopInfoBar(),
                MainNavHeader(
                  onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                  onSearch: (val) => setState(() => _searchQuery = val.trim()),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: RecentlyViewedController.instance,
              builder: (context, _) {
                var items = RecentlyViewedController.instance
                    .resolveProducts(allProducts, limit: 50);
                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  items = items
                      .where((p) =>
                          p.title.toLowerCase().contains(q) ||
                          p.category.toLowerCase().contains(q) ||
                          p.brandName.toLowerCase().contains(q))
                      .toList();
                }

                int cols = 6;
                double aspect = 0.66;
                double spacing = 16;
                if (screenWidth < 600) {
                  cols = 2;
                  aspect = 0.58;
                  spacing = 8;
                } else if (screenWidth < 850) {
                  cols = 3;
                  aspect = 0.62;
                  spacing = 10;
                } else if (screenWidth < 1180) {
                  cols = 4;
                  aspect = 0.64;
                  spacing = 12;
                } else if (screenWidth < 1520) {
                  cols = 5;
                  aspect = 0.65;
                  spacing = 14;
                }

                final hPad = isMobile ? 8.0 : 24.0;
                final maxSidePad = screenWidth > 1680 + (hPad * 2)
                    ? (screenWidth - 1680) / 2
                    : hPad;

                return CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        maxSidePad,
                        isMobile ? 12 : 20,
                        maxSidePad,
                        12,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                InkWell(
                                  onTap: () => Navigator.of(context).pop(),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.arrow_back_rounded,
                                          size: 16,
                                          color: AppColors.textPrimary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Back',
                                          style: GoogleFonts.mukta(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Recently Viewed (${items.length})',
                                  style: GoogleFonts.mukta(
                                    fontSize: isMobile ? 17 : 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            if (items.isNotEmpty)
                              TextButton.icon(
                                onPressed: () =>
                                    RecentlyViewedController.instance.clear(),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 16),
                                label: Text(
                                  'Clear History',
                                  style: GoogleFonts.mukta(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (items.isEmpty)
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: maxSidePad,
                          vertical: 48,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Center(
                            child: Text(
                              'No recently viewed products yet.',
                              style: GoogleFonts.mukta(
                                fontSize: 15,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          maxSidePad,
                          4,
                          maxSidePad,
                          28,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                            childAspectRatio: aspect,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final prod = items[index];
                              return ProductCard(
                                product: prod,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProductDetailView(product: prod),
                                  ),
                                ),
                                onAddToCart: (p, v) => CartToast.show(
                                  context,
                                  message:
                                      'Added ${p.title} (${v.label}) to cart',
                                  onViewCart: () =>
                                      _scaffoldKey.currentState?.openEndDrawer(),
                                ),
                                onBuyNow: (p, v) =>
                                    _scaffoldKey.currentState?.openEndDrawer(),
                              );
                            },
                            childCount: items.length,
                            addAutomaticKeepAlives: false,
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: WebFooter()),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
