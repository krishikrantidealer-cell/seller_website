import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/collection_api_service.dart';
import '../../data/services/merchandising_service.dart';
import '../../data/services/product_api_service.dart';
import '../widgets/app_product_image.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/product_card.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';
import '../product_detail/product_detail_view.dart';
import 'sub_collection_detail_view.dart';

/// Dedicated detail screen for a Collection (e.g. "Shop by Crop") displaying
/// all of its sub-collections.
class CollectionDetailView extends StatefulWidget {
  final StoreCollection collection;

  const CollectionDetailView({
    super.key,
    required this.collection,
  });

  @override
  State<CollectionDetailView> createState() => _CollectionDetailViewState();
}

class _CollectionDetailViewState extends State<CollectionDetailView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/collection/${Uri.encodeComponent(widget.collection.id)}');
    ProductController.instance.addListener(_onUpdated);
    CollectionController.instance.addListener(_onUpdated);
    if (ProductController.instance.products.isEmpty) {
      ProductController.instance.fetchProducts();
    }
    CollectionController.instance.fetchCollections(forceRefresh: true);
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/collection/${Uri.encodeComponent(widget.collection.id)}');
    ProductController.instance.removeListener(_onUpdated);
    CollectionController.instance.removeListener(_onUpdated);
    super.dispose();
  }

  void _onUpdated() {
    if (mounted) setState(() {});
  }

  StoreCollection? get _liveCollection {
    if (!CollectionController.instance.hasFetched) {
      return widget.collection;
    }
    return CollectionController.instance.collections
        .where((c) => c.id == widget.collection.id)
        .firstOrNull;
  }

  bool get _isCollectionUnavailable {
    if (!CollectionController.instance.hasFetched) return false;
    final live = _liveCollection;
    return live == null || !live.isActive;
  }

  StoreCollection get _collection => _liveCollection ?? widget.collection;

  @override
  Widget build(BuildContext context) {
    final col = _collection;
    final availableProducts = List<ProductItem>.from(ProductController.instance.products);
    final query = _searchQuery.trim().toLowerCase();
    final filteredSubs = query.isEmpty
        ? col.subCollections
        : col.subCollections
            .where((s) =>
                s.name.toLowerCase().contains(query) ||
                s.slug.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: MobileNavigationDrawer(
        selectedCategoryId: 'all',
        onCategorySelected: (_, _) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        onAllProductsSelected: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
      endDrawer: const QuickCartDrawer(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight <= 1.0 || constraints.maxWidth <= 1.0) {
            return const SizedBox.shrink();
          }
          final isMobile = constraints.maxWidth < 650;

          return Column(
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
                      onMenuTap: () =>
                          _scaffoldKey.currentState?.openDrawer(),
                      onCartTap: () =>
                          _scaffoldKey.currentState?.openEndDrawer(),
                      onSearch: (val) => setState(() => _searchQuery = val),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final directProducts = MerchandisingController.instance.applyMerchandising(
                      'collection:${col.id}',
                      availableProducts.where((p) {
                        if (!col.matchesProduct(p)) return false;
                        if (_searchQuery.isNotEmpty) {
                          final q = _searchQuery.toLowerCase();
                          return p.title.toLowerCase().contains(q) ||
                              p.category.toLowerCase().contains(q) ||
                              p.brandName.toLowerCase().contains(q);
                        }
                        return true;
                      }).toList()
                        ..sort((a, b) {
                          final ao = a.collectionSortOrders[col.id] ??
                              a.displayOrder;
                          final bo = b.collectionSortOrders[col.id] ??
                              b.displayOrder;
                          return ao.compareTo(bo);
                        }),
                      allCatalog: _searchQuery.isEmpty ? availableProducts : null,
                    );

                    final hPad = isMobile ? 8.0 : 20.0;
                    final maxSidePad = constraints.maxWidth > 1680 + (hPad * 2)
                        ? (constraints.maxWidth - 1680) / 2
                        : hPad;

                    int cols = 6;
                    double aspect = 0.66;
                    double spacing = 16;
                    if (constraints.maxWidth < 600) {
                      cols = 2;
                      aspect = 0.58;
                      spacing = 8;
                    } else if (constraints.maxWidth < 850) {
                      cols = 3;
                      aspect = 0.62;
                      spacing = 10;
                    } else if (constraints.maxWidth < 1180) {
                      cols = 4;
                      aspect = 0.64;
                      spacing = 12;
                    } else if (constraints.maxWidth < 1520) {
                      cols = 5;
                      aspect = 0.65;
                      spacing = 14;
                    }

                    if (_isCollectionUnavailable) {
                      return CustomScrollView(
                        physics: const ClampingScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: maxSidePad,
                              vertical: isMobile ? 12 : 24,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _buildCollectionUnavailableState(isMobile),
                            ),
                          ),
                          const SliverToBoxAdapter(child: WebFooter()),
                        ],
                      );
                    }

                    return CustomScrollView(
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            maxSidePad,
                            isMobile ? 12 : 24,
                            maxSidePad,
                            isMobile ? 14 : 18,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildBreadcrumbBar(col, isMobile),
                                SizedBox(height: isMobile ? 12 : 16),
                                if (col.subCollections.isNotEmpty) ...[
                                  _buildSubCollectionsToolbar(
                                      col, filteredSubs.length, isMobile),
                                  SizedBox(height: isMobile ? 12 : 16),
                                  if (filteredSubs.isEmpty)
                                    _buildNoMatchingSubCollections()
                                  else
                                    _buildSubCollectionsGrid(
                                      col,
                                      filteredSubs,
                                      availableProducts,
                                      constraints,
                                      isMobile,
                                    ),
                                ] else ...[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${col.name} (${directProducts.length})',
                                        style: GoogleFonts.mukta(
                                          fontSize: isMobile ? 17 : 21,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (col.subCollections.isEmpty) ...[
                          if (directProducts.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.symmetric(
                                horizontal: maxSidePad,
                                vertical: 32,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Center(
                                  child: TrText(
                                    'No products in ${col.name} yet.',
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
                                0,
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
                                    final prod = directProducts[index];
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
                                        onViewCart: () => _scaffoldKey
                                            .currentState
                                            ?.openEndDrawer(),
                                      ),
                                      onBuyNow: (p, v) => _scaffoldKey
                                          .currentState
                                          ?.openEndDrawer(),
                                    );
                                  },
                                  childCount: directProducts.length,
                                  addAutomaticKeepAlives: false,
                                ),
                              ),
                            ),
                        ],
                        const SliverToBoxAdapter(child: WebFooter()),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCollectionUnavailableState(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : 40,
        vertical: isMobile ? 36 : 56,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6F3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.visibility_off_outlined,
              size: 32,
              color: AppColors.primaryDarkCrimson,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Collection Unavailable',
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 18 : 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'This collection is no longer active on the storefront.',
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 13 : 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: Text(
              'Back to Store',
              style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDarkCrimson,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbBar(StoreCollection col, bool isMobile) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        InkWell(
          onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.home_outlined,
                    size: 15, color: AppColors.primaryDarkCrimson),
                const SizedBox(width: 4),
                Text(
                  'Home',
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 12 : 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDarkCrimson,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Icon(Icons.chevron_right_rounded,
            size: 16, color: AppColors.textMuted),
        Text(
          col.name,
          style: GoogleFonts.mukta(
            fontSize: isMobile ? 12 : 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSubCollectionsToolbar(
      StoreCollection col, int visibleCount, bool isMobile) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4,
              height: isMobile ? 18 : 22,
              decoration: BoxDecoration(
                color: AppColors.primaryCrimson,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'All ${col.name} ($visibleCount)',
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 16 : 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        SizedBox(
          width: isMobile ? double.infinity : 300,
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Filter ${col.name.toLowerCase()}...',
              hintStyle: GoogleFonts.mukta(
                  fontSize: 13, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 19, color: AppColors.textMuted),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primaryCrimson),
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildSubCollectionsGrid(
    StoreCollection col,
    List<StoreSubCollection> subs,
    List<ProductItem> availableProducts,
    BoxConstraints constraints,
    bool isMobile,
  ) {
    final int maxCols = constraints.maxWidth >= 1100
        ? 8
        : (constraints.maxWidth >= 750
            ? 6
            : (constraints.maxWidth >= 450 ? 4 : 3));
    final double circleSize = isMobile ? 68.0 : 84.0;

    Widget buildSubCircleTile(StoreSubCollection sub) {
      final baseMatches = availableProducts
          .where((p) => col.matchesSubCollection(p, sub))
          .toList();
      final subLiveCount = MerchandisingController.instance.applyMerchandising(
        'subcollection:${col.id}:${sub.id}',
        baseMatches,
        allCatalog: availableProducts,
      ).length;
      final subDisplayCount =
          subLiveCount > 0 ? subLiveCount : sub.productCount;

      return InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubCollectionDetailView(
                collection: col,
                subCollection: sub,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF8E8E8),
                      border: Border.all(
                        color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: (sub.image != null && sub.image!.isNotEmpty)
                          ? AppProductImage(
                              imageUrl: sub.image!,
                              fit: BoxFit.cover,
                            )
                          : const Icon(
                              Icons.eco_rounded,
                              color: AppColors.primaryCrimson,
                              size: 24,
                            ),
                    ),
                  ),
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: subDisplayCount > 0
                            ? const Color(0xFFF8E8E8)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: subDisplayCount > 0
                              ? AppColors.primaryCrimson.withValues(alpha: 0.35)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        '$subDisplayCount',
                        style: GoogleFonts.mukta(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: subDisplayCount > 0
                              ? AppColors.primaryDarkCrimson
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                sub.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 11 : 12,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (subs.length <= maxCols) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: subs
            .map(
              (sub) => Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 6),
                  child: buildSubCircleTile(sub),
                ),
              ),
            )
            .toList(),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: subs.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: maxCols,
        mainAxisExtent: isMobile ? 112 : 132,
        crossAxisSpacing: isMobile ? 8 : 12,
        mainAxisSpacing: isMobile ? 12 : 14,
      ),
      itemBuilder: (context, index) => buildSubCircleTile(subs[index]),
    );
  }

  Widget _buildNoMatchingSubCollections() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Text(
          'No sub-collections match "$_searchQuery"',
          style: GoogleFonts.mukta(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
