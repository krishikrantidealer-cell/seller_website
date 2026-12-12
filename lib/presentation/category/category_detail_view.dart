import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/category_api_service.dart';
import '../../data/services/merchandising_service.dart';
import '../../data/services/product_api_service.dart';
import '../../logic/category/category_bloc.dart';
import '../../logic/category/category_event.dart';
import '../../logic/product/product_bloc.dart';
import '../../logic/product/product_event.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/product_card.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/web_footer.dart';
import '../product_detail/product_detail_view.dart';

class CategoryDetailView extends StatefulWidget {
  final String initialCategoryId;
  final String? initialSubcategory;
  final String? initialTechnicalName;
  final bool isBestSellersOnly;

  const CategoryDetailView({
    super.key,
    this.initialCategoryId = 'all',
    this.initialSubcategory,
    this.initialTechnicalName,
    this.isBestSellersOnly = false,
  });

  @override
  State<CategoryDetailView> createState() => _CategoryDetailViewState();
}

class _CategoryDetailViewState extends State<CategoryDetailView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late String _selectedCategory;
  late String? _selectedSubcategory;
  late String? _selectedTechnicalName;
  late bool _isBestSellersMode;
  String _searchFilter = '';
  String _sortBy = 'featured';

  List<ProductItem> get _allProducts => ProductController.instance.products;

  String _slugify(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('&', 'and')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  String get _routeName {
    if (_selectedTechnicalName != null &&
        _selectedTechnicalName!.trim().isNotEmpty) {
      return '/technical/${Uri.encodeComponent(_selectedTechnicalName!.trim())}';
    }
    if (_isBestSellersMode) {
      return '/best-sellers';
    }
    final activeCat = CategoryController.instance.findCategory(_selectedCategory);
    final isHexId = RegExp(r'^[a-f0-9]{24}$', caseSensitive: false)
        .hasMatch(_selectedCategory.trim());
    final catSegment = _selectedCategory == 'all'
        ? 'all'
        : (activeCat != null && isHexId)
            ? _slugify(activeCat.name)
            : Uri.encodeComponent(_selectedCategory.trim());
    if (_selectedSubcategory != null && _selectedSubcategory!.trim().isNotEmpty) {
      String subSegment = _slugify(_selectedSubcategory!);
      if (activeCat != null) {
        for (final g in activeCat.groups) {
          if (g.name.toLowerCase() == _selectedSubcategory!.trim().toLowerCase() ||
              (g.slug?.toLowerCase() == _selectedSubcategory!.trim().toLowerCase())) {
            subSegment = (g.slug != null && g.slug!.trim().isNotEmpty)
                ? g.slug!.trim()
                : _slugify(g.name);
            break;
          }
        }
      }
      if (subSegment.isNotEmpty) {
        return '/category/$catSegment/$subSegment';
      }
    }
    return '/category/$catSegment';
  }

  void _syncUrl() {
    WebUrlHelper.replaceCurrentRoute(_routeName);
  }

  void _resolveSubcategoryFromSlug() {
    final sub = _selectedSubcategory?.trim();
    if (sub == null || sub.isEmpty) return;
    final activeCat = CategoryController.instance.findCategory(_selectedCategory);
    if (activeCat == null) return;
    final subLower = sub.toLowerCase();
    for (final g in activeCat.groups) {
      if (g.name.toLowerCase() == subLower ||
          (g.slug?.toLowerCase() == subLower) ||
          _slugify(g.name) == subLower) {
        _selectedSubcategory = g.name;
        return;
      }
    }
    for (final s in activeCat.subcategories) {
      if (s.toLowerCase() == subLower || _slugify(s) == subLower) {
        _selectedSubcategory = s;
        return;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategoryId;
    _selectedSubcategory = widget.initialSubcategory;
    _selectedTechnicalName = widget.initialTechnicalName;
    _isBestSellersMode = widget.isBestSellersOnly;
    _resolveSubcategoryFromSlug();
    WebUrlHelper.pushRoute(_routeName);
    CategoryController.instance.addListener(_onCatalogUpdated);
    ProductController.instance.addListener(_onCatalogUpdated);

    final categoryBloc = context.read<CategoryBloc?>();
    if (categoryBloc != null) {
      categoryBloc.add(const InitializeCategories());
    } else {
      CategoryController.instance.fetchCategories();
    }

    final productBloc = context.read<ProductBloc?>();
    if (productBloc != null) {
      productBloc.add(const InitializeProducts());
    } else {
      ProductController.instance.fetchProducts();
    }
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute(_routeName);
    CategoryController.instance.removeListener(_onCatalogUpdated);
    ProductController.instance.removeListener(_onCatalogUpdated);
    super.dispose();
  }

  void _onCatalogUpdated() {
    if (mounted) {
      _resolveSubcategoryFromSlug();
      setState(() {});
    }
  }

  bool _matchesAnyBioProduct(ProductItem p) {
    bool isBioLabel(String s) {
      final n = s.trim().toLowerCase();
      return n.contains('bio pesticide') ||
          n.contains('bio fertilizer') ||
          n.contains('bio fertlizer') ||
          n.contains('bio fungicide') ||
          n.contains('bio insecticide') ||
          n.contains('bio product');
    }

    if (isBioLabel(p.category)) return true;
    final pCatIds = <String>{
      if (p.categoryId != null && p.categoryId!.trim().isNotEmpty)
        p.categoryId!.trim().toLowerCase(),
      ...p.subCategoryIds
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty),
    };
    for (final cat in CategoryController.instance.categories) {
      for (final g in cat.groups) {
        if (!isBioLabel(g.name)) continue;
        final gId = g.id?.trim().toLowerCase() ?? '';
        final gSlug = g.slug?.trim().toLowerCase() ?? '';
        if ((gId.isNotEmpty && pCatIds.contains(gId)) ||
            (gSlug.isNotEmpty && pCatIds.contains(gSlug))) {
          return true;
        }
      }
    }
    return false;
  }

  List<ProductItem> get _filteredProducts {
    final currentCategoryItem = CategoryController.instance.findCategory(_selectedCategory);
    final hasAnyBestSeller = _allProducts.any((p) => p.isBestSeller);

    final list = _allProducts.where((p) {
      final matchesBestSeller = !_isBestSellersMode || (hasAnyBestSeller ? p.isBestSeller : true);
      final matchesCategory = _selectedCategory == 'all' ||
          (currentCategoryItem != null && currentCategoryItem.matchesProduct(p)) ||
          p.category.toLowerCase().contains(_selectedCategory.toLowerCase());

      final subLower = _selectedSubcategory?.trim().toLowerCase() ?? '';
      final isBioProductsAll =
          subLower == 'bio products' || subLower == 'bio-products';
      final matchesSubcategory = _selectedSubcategory == null ||
          (isBioProductsAll
              ? _matchesAnyBioProduct(p)
              : (currentCategoryItem != null
                  ? currentCategoryItem.matchesSubcategory(p, _selectedSubcategory!)
                  : (p.category.toLowerCase().contains(subLower) ||
                      p.title.toLowerCase().contains(subLower) ||
                      p.technicalName.toLowerCase().contains(subLower))));

      final matchesTechnical = _selectedTechnicalName == null ||
          (p.technicalName.trim().isNotEmpty &&
              (p.technicalName.toLowerCase().contains(_selectedTechnicalName!.toLowerCase()) ||
                  _selectedTechnicalName!.toLowerCase().contains(p.technicalName.toLowerCase())));

      final matchesSearch = _searchFilter.isEmpty ||
          p.title.toLowerCase().contains(_searchFilter.toLowerCase()) ||
          p.technicalName.toLowerCase().contains(_searchFilter.toLowerCase()) ||
          p.category.toLowerCase().contains(_searchFilter.toLowerCase());

      return matchesBestSeller && matchesCategory && matchesSubcategory && matchesTechnical && matchesSearch;
    }).toList();

    switch (_sortBy) {
      case 'price_asc':
        list.sort((a, b) => a.displayRate.compareTo(b.displayRate));
        break;
      case 'price_desc':
        list.sort((a, b) => b.displayRate.compareTo(a.displayRate));
        break;
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'featured':
      default:
        final catKey = _selectedCategory;
        final backendKey = currentCategoryItem?.backendId ?? catKey;
        list.sort((a, b) {
          final ao = (catKey != 'all' ? (a.categorySortOrders[backendKey] ?? a.categorySortOrders[catKey]) : null) ?? a.displayOrder;
          final bo = (catKey != 'all' ? (b.categorySortOrders[backendKey] ?? b.categorySortOrders[catKey]) : null) ?? b.displayOrder;
          return ao.compareTo(bo);
        });
        String surfaceKey = catKey == 'all' ? 'global:default' : 'category:$backendKey';
        String? fallbackKey = catKey == 'all' ? null : 'global:default';
        if (_selectedSubcategory != null) {
          fallbackKey = null;
          final matchedGroup = currentCategoryItem?.groups.cast<CategoryGroup?>().firstWhere(
            (g) => g != null && g.name.toLowerCase() == _selectedSubcategory!.toLowerCase(),
            orElse: () => null,
          );
          if (matchedGroup?.id != null && matchedGroup!.id!.isNotEmpty) {
            surfaceKey = 'subcategory:${matchedGroup.id}';
          } else {
            return ProductItem.sortInStockFirst(list);
          }
        }
        return MerchandisingController.instance.applyMerchandising(
          surfaceKey,
          list,
          fallbackKey: fallbackKey,
          allCatalog: (_searchFilter.isEmpty && _selectedTechnicalName == null && !_isBestSellersMode)
              ? _allProducts
              : null,
        );
    }

    return ProductItem.sortInStockFirst(list);
  }

  List<String> _getCurrentSubcategories() {
    if (_selectedCategory == 'all') return [];
    final match = CategoryController.instance.findCategory(_selectedCategory) ??
        CategoryItem(id: _selectedCategory, name: '', icon: '');
    if (_selectedSubcategory != null) {
      final activeGroup = match.groups.cast<CategoryGroup?>().firstWhere(
        (g) => g?.name.toLowerCase() == _selectedSubcategory!.toLowerCase(),
        orElse: () => null,
      );
      if (activeGroup != null) {
        return activeGroup.subcategories;
      }
    }
    return match.subcategories;
  }

  void _onAddToCart(ProductItem product, ProductVariant variant) {
    // ProductCard already adds the selected variant to CartController before invoking this callback.
    CartToast.show(
      context,
      message: 'Added ${product.title} (${variant.label}) to cart',
      onViewCart: () => _scaffoldKey.currentState?.openEndDrawer(),
    );
  }

  void _onBuyNow(ProductItem product, ProductVariant variant) {
    // ProductCard already adds the selected variant to CartController before invoking this callback.
    _scaffoldKey.currentState?.openEndDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;
    final currentSubcategories = _getCurrentSubcategories();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 768;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: _buildMobileNavigationDrawer(context),
      endDrawer: const QuickCartDrawer(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight <= 1.0 || constraints.maxWidth <= 1.0) {
            return const SizedBox.shrink();
          }
          return Column(
            children: [
              // Sticky Top Navigation Header with Drop Shadow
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
                    // Top Bar
                    const TopInfoBar(),

                    // Main Header with search and cart tap
                    MainNavHeader(
                      onMenuTap: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      onCartTap: () {
                        _scaffoldKey.currentState?.openEndDrawer();
                      },
                      onSearch: (query) {
                        setState(() => _searchFilter = query);
                      },
                    ),

                    // Category Ribbon (Desktop only)
                    if (isDesktop)
                      CategoryRibbon(
                        selectedCategoryId: _selectedCategory,
                        selectedSubcategory: _selectedSubcategory,
                        onCategorySelected: (catId, subcategory) {
                          setState(() {
                            _selectedCategory = catId;
                            _selectedSubcategory = subcategory;
                            _selectedTechnicalName = null;
                          });
                          _syncUrl();
                        },
                      ),
                  ],
                ),
              ),

              // Scrollable Content (Lazy SliverGrid so large categories like Crop Protection open instantly)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 650;
                    final hPad = isMobile ? 8.0 : 24.0;
                    final maxSidePad = constraints.maxWidth > 1680 + (hPad * 2)
                        ? (constraints.maxWidth - 1680) / 2
                        : hPad;

                    int crossAxisCount = 6;
                    double childAspectRatio = 0.66;
                    double spacing = 16;
                    if (constraints.maxWidth < 600) {
                      crossAxisCount = 2;
                      childAspectRatio = 0.58;
                      spacing = 8;
                    } else if (constraints.maxWidth < 850) {
                      crossAxisCount = 3;
                      childAspectRatio = 0.62;
                      spacing = 10;
                    } else if (constraints.maxWidth < 1180) {
                      crossAxisCount = 4;
                      childAspectRatio = 0.64;
                      spacing = 12;
                    } else if (constraints.maxWidth < 1520) {
                      crossAxisCount = 5;
                      childAspectRatio = 0.65;
                      spacing = 14;
                    }

                    return CustomScrollView(
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            maxSidePad,
                            isMobile ? 8 : 20,
                            maxSidePad,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTopActionBar(isMobile),
                                const SizedBox(height: 8),
                                if (_selectedTechnicalName != null) ...[
                                  _buildTechnicalActivePill(),
                                  const SizedBox(height: 8),
                                ],
                                if (!_isBestSellersMode &&
                                    _selectedTechnicalName == null) ...[
                                  _buildCategoryPills(isMobile),
                                  if (!isMobile &&
                                      currentSubcategories.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    _buildSubcategoriesRow(
                                      currentSubcategories,
                                      isMobile: isMobile,
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (filtered.isEmpty)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              maxSidePad,
                              0,
                              maxSidePad,
                              48,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _isCatalogLoading
                                  ? ProductGridSkeleton(
                                      crossAxisCount: crossAxisCount,
                                      childAspectRatio: childAspectRatio,
                                      spacing: spacing,
                                      itemCount: crossAxisCount * 2,
                                    )
                                  : _buildEmptyState(isMobile),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              maxSidePad,
                              0,
                              maxSidePad,
                              48,
                            ),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: spacing,
                                mainAxisSpacing: spacing,
                                childAspectRatio: childAspectRatio,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final product = filtered[index];
                                  return ProductCard(
                                    product: product,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProductDetailView(product: product),
                                        ),
                                      );
                                    },
                                    onAddToCart: _onAddToCart,
                                    onBuyNow: _onBuyNow,
                                  );
                                },
                                childCount: filtered.length,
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
          );
        },
      ),
    );
  }

  Widget _buildTopActionBar(bool isMobile) {
    return Padding(
      padding: EdgeInsets.only(bottom: isMobile ? 6 : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back Button
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 8 : 14,
                vertical: isMobile ? 5 : 8,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_rounded, size: isMobile ? 14 : 18, color: AppColors.primaryCrimson),
                  const SizedBox(width: 4),
                  Text(
                    'Back to Home',
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 11 : 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryCrimson,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Filter Button
          _buildFilterSortButton(isMobile),
        ],
      ),
    );
  }

  Widget _buildFilterSortButton(bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 12, vertical: isMobile ? 2 : 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.tune_rounded, size: isMobile ? 14 : 18, color: AppColors.primaryCrimson),
          const SizedBox(width: 4),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _sortBy,
              isDense: true,
              icon: Icon(Icons.keyboard_arrow_down_rounded, size: isMobile ? 14 : 18, color: AppColors.textPrimary),
              items: [
                const DropdownMenuItem(value: 'featured', child: Text('Featured')),
                DropdownMenuItem(value: 'price_asc', child: Text(isMobile ? '₹ Low' : 'Price: Low to High')),
                DropdownMenuItem(value: 'price_desc', child: Text(isMobile ? '₹ High' : 'Price: High to Low')),
                DropdownMenuItem(value: 'rating', child: Text(isMobile ? 'Top' : 'Highest Rated')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _sortBy = val);
              },
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 10.5 : 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTechnicalActivePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softRose,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, size: 18, color: AppColors.primaryDarkCrimson),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.mukta(fontSize: 13, color: AppColors.primaryDarkCrimson),
                children: [
                  const TextSpan(text: 'Showing all brands formulated with: '),
                  TextSpan(
                    text: _selectedTechnicalName!,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: () {
              setState(() => _selectedTechnicalName = null);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Clear',
                    style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryDarkCrimson),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.close_rounded, size: 14, color: AppColors.primaryDarkCrimson),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }





  int _countForCategory(CategoryItem cat) {
    final baseList = _allProducts
        .where((p) =>
            cat.matchesProduct(p) ||
            p.category.toLowerCase().contains(cat.id.toLowerCase()))
        .toList();
    final ids = <String>{};
    final catOrdered = MerchandisingController.instance.applyMerchandising(
      'category:${cat.backendId}',
      baseList,
      fallbackKey: null,
      allCatalog: _allProducts,
    );
    for (final p in catOrdered) {
      ids.add(p.id);
    }
    for (final g in cat.groups) {
      if (g.id != null && g.id!.isNotEmpty) {
        final subOrdered = MerchandisingController.instance.applyMerchandising(
          'subcategory:${g.id}',
          const [],
          fallbackKey: null,
          allCatalog: _allProducts,
        );
        for (final p in subOrdered) {
          ids.add(p.id);
        }
      }
    }
    return ids.length;
  }

  int _countForSubcategory(CategoryItem activeCat, String sub, {String? groupId}) {
    final baseList = _allProducts
        .where((p) =>
            (activeCat.matchesProduct(p) ||
                p.category.toLowerCase().contains(activeCat.id.toLowerCase())) &&
            activeCat.matchesSubcategory(p, sub))
        .toList();
    if (groupId != null && groupId.isNotEmpty) {
      return MerchandisingController.instance
          .applyMerchandising(
            'subcategory:$groupId',
            baseList,
            fallbackKey: null,
            allCatalog: _allProducts,
          )
          .length;
    }
    return baseList.length;
  }

  bool get _isCatalogLoading =>
      !ProductController.instance.hasLoadedFromApi ||
      ProductController.instance.isLoading ||
      (CategoryController.instance.isLoading &&
          CategoryController.instance.categories.isEmpty);

  Widget _buildCategoryPills(bool isMobile) {
    final categories = CategoryController.instance.categories;
    final activeCat = CategoryController.instance.findCategory(_selectedCategory);

    if (categories.isEmpty && CategoryController.instance.isLoading) {
      return ShimmerScope(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            6,
            (i) => ShimmerBox(
              width: i == 0 ? 130 : 95 + (i % 3) * 18,
              height: isMobile ? 32 : 36,
              borderRadius: 999,
            ),
          ),
        ),
      );
    }

    // If a major category is selected, show its categories as the pill row
    if (activeCat != null) {
      final List<Widget> children = [
        _buildPill(
          label: isMobile ? 'All' : 'All in ${activeCat.name}',
          count: _countForCategory(activeCat),
          iconEmoji: activeCat.icon,
          iconUrl: activeCat.iconUrl,
          categoryImageUrl: activeCat.categoryImageUrl,
          isSelected: _selectedSubcategory == null,
          isMobile: isMobile,
          onTap: () {
            setState(() => _selectedSubcategory = null);
            _syncUrl();
          },
        ),
      ];

      if (activeCat.groups.isNotEmpty) {
        for (final group in activeCat.groups) {
          final isGroupSelected = _selectedSubcategory == group.name;
          children.add(
            _buildPill(
              label: group.name,
              count: _countForSubcategory(activeCat, group.name, groupId: group.id),
              iconEmoji: group.icon,
              iconUrl: group.iconUrl,
              categoryImageUrl: group.categoryImageUrl,
              isSelected: isGroupSelected,
              isMobile: isMobile,
              onTap: () {
                setState(() => _selectedSubcategory = group.name);
                _syncUrl();
              },
            ),
          );
        }
      } else if (activeCat.subcategories.isNotEmpty) {
        for (final sub in activeCat.subcategories) {
          final isSubSelected = _selectedSubcategory == sub;
          children.add(
            _buildPill(
              label: sub,
              count: _countForSubcategory(activeCat, sub),
              isSelected: isSubSelected,
              isMobile: isMobile,
              onTap: () {
                setState(() => _selectedSubcategory = sub);
                _syncUrl();
              },
            ),
          );
        }
      }

      if (children.length <= 1) {
        return const SizedBox.shrink();
      }

      if (isMobile) {
        return SingleChildScrollView(
          clipBehavior: Clip.none,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: children
                .map((p) => Padding(padding: const EdgeInsets.only(right: 6), child: p))
                .toList(),
          ),
        );
      }

      // On desktop / laptop, wrap pills into rows so no category chip is ever cut off
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      );
    }

    // When on 'All Products' in mobile view: do not show redundant major categories
    if (isMobile) {
      return const SizedBox.shrink();
    }

    // Default desktop: show major categories
    final defaultChildren = [
      _buildPill(
        label: 'All Products',
        count: _allProducts.length,
        isSelected: _selectedCategory == 'all',
        isMobile: isMobile,
        onTap: () {
          setState(() {
            _selectedCategory = 'all';
            _selectedSubcategory = null;
          });
          _syncUrl();
        },
      ),
      ...categories.map((cat) {
        return _buildPill(
          label: cat.name,
          count: _countForCategory(cat),
          iconEmoji: cat.icon,
          iconUrl: cat.iconUrl,
          categoryImageUrl: cat.categoryImageUrl,
          isSelected: _selectedCategory == cat.id,
          isMobile: isMobile,
          onTap: () {
            setState(() {
              _selectedCategory = cat.id;
              _selectedSubcategory = null;
            });
            _syncUrl();
          },
        );
      }),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: defaultChildren,
    );
  }

  Widget _buildPill({
    required String label,
    int? count,
    String? iconEmoji,
    String? iconUrl,
    String? categoryImageUrl,
    required bool isSelected,
    required VoidCallback onTap,
    bool isMobile = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 11 : 14,
          vertical: isMobile ? 6 : 7,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryCrimson : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryCrimson : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (CategoryIconBadge.hasAnyIcon(
              categoryImageUrl: categoryImageUrl,
              iconUrl: iconUrl,
              iconEmoji: iconEmoji,
            )) ...[
              CategoryIconBadge(
                categoryImageUrl: categoryImageUrl,
                iconUrl: iconUrl,
                iconEmoji: iconEmoji,
                size: isMobile ? 14 : 16,
                emojiSize: isMobile ? 12 : 13,
                borderRadius: 4,
              ),
              SizedBox(width: isMobile ? 4 : 6),
            ] else if (isSelected) ...[
              Icon(Icons.check_circle_rounded, size: isMobile ? 12 : 14, color: Colors.white),
              SizedBox(width: isMobile ? 4 : 6),
            ],
            Text(
              label,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 11.5 : 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.22)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 10 : 10.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubcategoriesRow(List<String> subcategories, {bool isMobile = false}) {
    final activeCat = CategoryController.instance.findCategory(_selectedCategory);
    final chips = subcategories.map((sub) {
      final isSelected = _selectedSubcategory == sub;
      final subCount = activeCat != null ? _countForSubcategory(activeCat, sub) : null;
      return InkWell(
        onTap: () {
          setState(() => _selectedSubcategory = isSelected ? null : sub);
          _syncUrl();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 8 : 9,
            vertical: isMobile ? 3.5 : 4,
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryDarkCrimson : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            subCount != null ? '$sub ($subCount)' : sub,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 10.5 : 11,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }).toList();

    if (isMobile) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: SingleChildScrollView(
          clipBehavior: Clip.none,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              Text(
                'Subcategories: ',
                style: GoogleFonts.mukta(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              ...chips.map((c) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: c,
              )),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Subcategories: ',
            style: GoogleFonts.mukta(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          ...chips,
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 24 : 48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            'No products found matching your filter criteria.',
            style: GoogleFonts.mukta(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                // Navigate to "All in that major category"
                if (_selectedCategory == 'all' && widget.initialCategoryId != 'all') {
                  _selectedCategory = widget.initialCategoryId;
                }
                _selectedSubcategory = null;
                _selectedTechnicalName = null;
                _searchFilter = '';
              });
              _syncUrl();
            },
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Reset All Filters'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryCrimson,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileNavigationDrawer(BuildContext context) {
    return MobileNavigationDrawer(
      selectedCategoryId: _selectedCategory,
      selectedSubcategory: _selectedSubcategory,
      onCategorySelected: (catId, sub) {
        setState(() {
          _selectedCategory = catId;
          _selectedSubcategory = sub;
          _selectedTechnicalName = null;
        });
        _syncUrl();
      },
      onAllProductsSelected: () {
        setState(() {
          _selectedCategory = 'all';
          _selectedSubcategory = null;
          _selectedTechnicalName = null;
        });
        _syncUrl();
      },
    );
  }
}
