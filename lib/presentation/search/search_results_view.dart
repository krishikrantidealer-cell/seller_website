import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/tracking/attribution_service.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/merchandising_service.dart';
import '../../data/services/search_service.dart';
import '../../logic/product/product_bloc.dart';
import '../../logic/product/product_state.dart';
import '../category/category_detail_view.dart';
import '../product_detail/product_detail_view.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/product_card.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';

enum _SearchSortMode {
  relevance,
  priceLowToHigh,
  priceHighToLow,
  highestDiscount,
}

class SearchResultsView extends StatefulWidget {
  final String initialQuery;

  const SearchResultsView({
    super.key,
    required this.initialQuery,
  });

  @override
  State<SearchResultsView> createState() => _SearchResultsViewState();
}

class _SearchResultsViewState extends State<SearchResultsView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late String _query;
  String _selectedCategory = 'All';
  _SearchSortMode _sortMode = _SearchSortMode.relevance;
  List<ProductItem>? _remoteMatches;
  bool _remoteLoading = false;
  int _remoteSeq = 0;

  bool get _isBrandFilter => _query.toLowerCase().startsWith('brand:');
  String get _displayQuery => _isBrandFilter ? _query.substring(6).trim() : _query;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    WebUrlHelper.pushRoute('/search/${Uri.encodeComponent(_query)}');
    if (_query.isNotEmpty && !_isBrandFilter) {
      ProductSearchService.addRecentSearch(_query);
      AttributionService.instance.trackSearch(searchString: _query);
      _fetchRemoteSearch(_query);
    }
  }

  Future<void> _fetchRemoteSearch(String q) async {
    final trimmed = q.trim();
    if (trimmed.length < 2 || trimmed.toLowerCase().startsWith('brand:')) return;
    final seq = ++_remoteSeq;
    setState(() {
      _remoteLoading = true;
      _remoteMatches = null;
    });
    final res = await ProductSearchService.searchRemote(trimmed, size: 60);
    if (!mounted || seq != _remoteSeq) return;
    setState(() {
      _remoteLoading = false;
      _remoteMatches = res;
    });
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/search/${Uri.encodeComponent(_query)}');
    super.dispose();
  }

  void _applyQuery(String next) {
    final trimmed = next.trim();
    if (trimmed.isEmpty) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    WebUrlHelper.popRoute('/search/${Uri.encodeComponent(_query)}');
    WebUrlHelper.pushRoute('/search/${Uri.encodeComponent(trimmed)}');
    if (!trimmed.toLowerCase().startsWith('brand:')) {
      ProductSearchService.addRecentSearch(trimmed);
      AttributionService.instance.trackSearch(searchString: trimmed);
    }
    setState(() {
      _query = trimmed;
      _selectedCategory = 'All';
      _remoteMatches = null;
    });
    if (!trimmed.toLowerCase().startsWith('brand:')) {
      _fetchRemoteSearch(trimmed);
    }
  }

  void _openCategoryDetail(String catId, String? sub) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailView(
          initialCategoryId: catId,
          initialSubcategory: sub,
        ),
      ),
    );
  }

  List<ProductItem> _sortResults(List<ProductItem> list) {
    final out = List<ProductItem>.from(list);
    switch (_sortMode) {
      case _SearchSortMode.relevance:
        final brandSlug = MerchandisingController.normalizeBrandSlug(_displayQuery);
        final brandKey = brandSlug == 'ebs'
            ? 'brand:ebs-essential-bio-crop-science'
            : 'brand:$brandSlug';
        final surfaceKey = MerchandisingController.instance.surfaces.containsKey(brandKey)
            ? brandKey
            : 'search:boost';
        return MerchandisingController.instance.applyMerchandising(
          surfaceKey,
          out,
          fallbackKey: 'search:boost',
          sortInStockFirst: false,
        );
      case _SearchSortMode.priceLowToHigh:
        out.sort((a, b) => a.defaultVariant.displayRate
            .compareTo(b.defaultVariant.displayRate));
        return out;
      case _SearchSortMode.priceHighToLow:
        out.sort((a, b) => b.defaultVariant.displayRate
            .compareTo(a.defaultVariant.displayRate));
        return out;
      case _SearchSortMode.highestDiscount:
        out.sort((a, b) {
          final da = a.defaultVariant.printedMrp > a.defaultVariant.displayRate
              ? (a.defaultVariant.printedMrp - a.defaultVariant.displayRate) /
                  a.defaultVariant.printedMrp
              : 0.0;
          final db = b.defaultVariant.printedMrp > b.defaultVariant.displayRate
              ? (b.defaultVariant.printedMrp - b.defaultVariant.displayRate) /
                  b.defaultVariant.printedMrp
              : 0.0;
          return db.compareTo(da);
        });
        return out;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 1100;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFFDFBF7),
      drawer: MobileNavigationDrawer(
        selectedCategoryId: 'all',
        onCategorySelected: _openCategoryDetail,
        onAllProductsSelected: () => _openCategoryDetail('all', null),
      ),
      endDrawer: const QuickCartDrawer(),
      body: BlocBuilder<ProductBloc, ProductState>(
        builder: (context, prodState) {
          final allProducts = prodState.products;
          final isLoading =
              (prodState.status == ProductStatus.loading && allProducts.isEmpty) ||
                  (_remoteLoading && allProducts.isEmpty);
          final List<ProductItem> rawMatches;
          if (_isBrandFilter) {
            final targetSlug = MerchandisingController.normalizeBrandSlug(_displayQuery);
            rawMatches = allProducts.where((p) {
              final rawBrand = p.brandName.trim().isNotEmpty
                  ? p.brandName.trim()
                  : p.vendor.trim();
              if (rawBrand.isEmpty) return false;
              return MerchandisingController.normalizeBrandSlug(rawBrand) == targetSlug;
            }).toList();
          } else {
            final localMatches = ProductSearchService.search(allProducts, _query);
            rawMatches = ProductSearchService.mergeResults(_remoteMatches, localMatches);
          }

          final categorySet = <String>{'All'};
          for (final p in rawMatches) {
            if (p.category.trim().isNotEmpty) {
              categorySet.add(p.category.trim());
            }
          }
          final categories = categorySet.toList();
          if (!categories.contains(_selectedCategory)) {
            _selectedCategory = 'All';
          }

          final filtered = _selectedCategory == 'All'
              ? rawMatches
              : rawMatches
                  .where((p) => p.category.trim() == _selectedCategory)
                  .toList();
          final results = _sortResults(filtered);

          return Column(
            children: [
              const TopInfoBar(),
              MainNavHeader(
                searchQuery: _isBrandFilter ? '' : _query,
                onSearch: _applyQuery,
                onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              if (isDesktop)
                CategoryRibbon(
                  selectedCategoryId: 'all',
                  onCategorySelected: _openCategoryDetail,
                ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isMobile = constraints.maxWidth < 600;
                          final cols = constraints.maxWidth >= 1400
                              ? 6
                              : constraints.maxWidth >= 1120
                                  ? 5
                                  : constraints.maxWidth >= 860
                                      ? 4
                                      : constraints.maxWidth >= 600
                                          ? 3
                                          : 2;

                          return Center(
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 1680),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  isMobile ? 12 : 24,
                                  isMobile ? 14 : 22,
                                  isMobile ? 12 : 24,
                                  isMobile ? 28 : 48,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Breadcrumb: Home >> Search >> query
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 6,
                                      children: [
                                        InkWell(
                                          onTap: () => Navigator.of(context)
                                              .popUntil((r) => r.isFirst),
                                          child: Text(
                                            'Home',
                                            style: GoogleFonts.mukta(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        Text(
                                          _isBrandFilter ? 'Brands' : 'Search',
                                          style: GoogleFonts.mukta(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        Text(
                                          _displayQuery,
                                          style: GoogleFonts.mukta(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFFC81E1E),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Title + Count + Sort Row
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 10,
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _isBrandFilter
                                                  ? _displayQuery
                                                  : '${LanguageController.instance.tr('search_results_for')} "$_query"',
                                              style: GoogleFonts.mukta(
                                                fontSize: isMobile ? 20 : 26,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF111827),
                                                height: 1.15,
                                              ),
                                            ),
                                            Text(
                                              '${results.length} ${LanguageController.instance.tr('products_found')}',
                                              style: GoogleFonts.mukta(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (rawMatches.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFE2E8F0)),
                                            ),
                                            child: DropdownButtonHideUnderline(
                                              child: DropdownButton<
                                                  _SearchSortMode>(
                                                value: _sortMode,
                                                isDense: true,
                                                style: GoogleFonts.mukta(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      const Color(0xFF111827),
                                                ),
                                                items: [
                                                  DropdownMenuItem(
                                                    value: _SearchSortMode
                                                        .relevance,
                                                    child: Text(LanguageController.instance.tr('sort_relevance')),
                                                  ),
                                                  const DropdownMenuItem(
                                                    value: _SearchSortMode
                                                        .priceLowToHigh,
                                                    child: Text(
                                                        'Price: Low to High'),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: _SearchSortMode
                                                        .priceHighToLow,
                                                    child: Text(
                                                        'Price: High to Low'),
                                                  ),
                                                  DropdownMenuItem(
                                                    value: _SearchSortMode
                                                        .highestDiscount,
                                                    child: Text(
                                                        'Highest Discount'),
                                                  ),
                                                ],
                                                onChanged: (val) {
                                                  if (val != null) {
                                                    setState(
                                                        () => _sortMode = val);
                                                  }
                                                },
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),

                                    // Category Filter Chips
                                    if (categories.length > 2) ...[
                                      const SizedBox(height: 12),
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: categories.map((cat) {
                                            final selected =
                                                cat == _selectedCategory;
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  right: 8),
                                              child: ChoiceChip(
                                                label: Text(cat),
                                                selected: selected,
                                                showCheckmark: false,
                                                onSelected: (_) => setState(
                                                    () => _selectedCategory =
                                                        cat),
                                                selectedColor:
                                                    const Color(0xFFC81E1E),
                                                backgroundColor: Colors.white,
                                                labelStyle: GoogleFonts.mukta(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: selected
                                                      ? Colors.white
                                                      : const Color(0xFF334155),
                                                ),
                                                side: BorderSide(
                                                  color: selected
                                                      ? const Color(0xFFC81E1E)
                                                      : const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ],

                                    SizedBox(height: isMobile ? 14 : 20),

                                    // Results Grid or Empty State
                                    if (isLoading)
                                      ProductGridSkeleton(
                                        crossAxisCount: cols,
                                        mainAxisExtent: isMobile ? 320 : 375,
                                        itemCount: isMobile ? 4 : 8,
                                        spacing: isMobile ? 10 : 16,
                                      )
                                    else if (results.isEmpty)
                                      _buildEmptyState(isMobile)
                                    else
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: cols,
                                          crossAxisSpacing: isMobile ? 10 : 16,
                                          mainAxisSpacing: isMobile ? 12 : 18,
                                          mainAxisExtent: isMobile ? 320 : 375,
                                        ),
                                        itemCount: results.length,
                                        itemBuilder: (context, index) {
                                          final p = results[index];
                                          return ProductCard(
                                            product: p,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      ProductDetailView(
                                                          product: p),
                                                ),
                                              );
                                            },
                                            onAddToCart: (prod, v) {
                                              CartToast.show(
                                                context,
                                                message:
                                                    'Added ${prod.title} (${v.label}) to cart',
                                                onViewCart: () => _scaffoldKey
                                                    .currentState
                                                    ?.openEndDrawer(),
                                              );
                                            },
                                            onBuyNow: (prod, v) => _scaffoldKey
                                                .currentState
                                                ?.openEndDrawer(),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const WebFooter(),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 24 : 44),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE7DE)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 52,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            'No products found for "$_query"',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try searching by product name, brand, active ingredient, or browse popular searches below.',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: 13.5,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: ProductSearchService.popularSearches
                .map(
                  (term) => ActionChip(
                    label: Text(term),
                    backgroundColor: const Color(0xFFFDFBF7),
                    side: const BorderSide(color: Color(0xFFE2D9CC)),
                    labelStyle: GoogleFonts.mukta(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1F2937),
                    ),
                    onPressed: () => _applyQuery(term),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () =>
                Navigator.of(context).popUntil((r) => r.isFirst),
            icon: const Icon(Icons.home_rounded, size: 17),
            label: Text(
              'Back to Storefront',
              style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC81E1E),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
