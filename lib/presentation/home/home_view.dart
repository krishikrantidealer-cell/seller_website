import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/recently_viewed_state.dart';
import '../../data/services/category_api_service.dart';
import '../../data/services/collection_api_service.dart';
import '../../data/services/merchandising_service.dart';
import '../../data/services/product_api_service.dart';
import '../../logic/category/category_bloc.dart';
import '../../logic/category/category_event.dart';
import '../../logic/category/category_state.dart';
import '../../logic/product/product_bloc.dart';
import '../../logic/product/product_event.dart';
import '../../logic/product/product_state.dart';
import '../widgets/app_product_image.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../shell/main_shell_view.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/hero_banner_carousel.dart';
import '../widgets/product_card.dart';
import '../widgets/view_all_pill_button.dart';
import '../widgets/recently_viewed_section.dart';
import '../widgets/farmer_favourites_section.dart';
import '../widgets/shop_by_crop_section.dart';
import '../widgets/shop_by_disease_section.dart';
import '../widgets/shop_by_pest_section.dart';
import '../widgets/bulk_deals_section.dart';
import '../widgets/new_arrivals_section.dart';
import '../widgets/seasonal_offers_section.dart';
import '../widgets/why_shop_with_ebs_section.dart';
import '../widgets/buy_one_get_one_section.dart';
import '../widgets/partner_brands_section.dart';
import '../widgets/shop_products_by_category_section.dart';
import '../widgets/shimmer_skeleton.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/web_footer.dart';
import '../product_detail/product_detail_view.dart';
import '../search/search_results_view.dart';
import '../cart/cart_view.dart';
import '../collection/collection_detail_view.dart';
import '../collection/recently_viewed_view.dart';
import '../collection/sub_collection_detail_view.dart';
import '../category/category_detail_view.dart';
import '../orders/my_orders_view.dart';

class HomeView extends StatefulWidget {
  final bool embeddedInShell;

  const HomeView({super.key, this.embeddedInShell = false});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _selectedCategory = 'all';
  String? _selectedSubcategory;
  String? _selectedCollectionId;
  String? _selectedSubCollectionId;
  static bool _handledFastrrReturn = false;
  String _searchFilter = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _handledFastrrReturn) return;
      final ost = Uri.base.queryParameters['ost']?.toUpperCase() ?? '';
      final oid = Uri.base.queryParameters['oid'] ?? '';
      if (ost == 'SUCCESS' || (oid.isNotEmpty && ost != 'FAILED' && ost != 'CANCELLED')) {
        _handledFastrrReturn = true;
        CartController.instance.clear();
        if (AuthController.instance.isLoggedIn) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MyOrdersView()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order placed successfully! Log in with your phone number to view it in My Orders.'),
              backgroundColor: AppColors.primaryCrimson,
            ),
          );
        }
      }
    });
    CategoryController.instance.addListener(_onCatalogUpdated);
    CollectionController.instance.addListener(_onCatalogUpdated);
    ProductController.instance.addListener(_onCatalogUpdated);
    MerchandisingController.instance.addListener(_onCatalogUpdated);
    MainNavHeader.globalSearchNotifier.addListener(_onGlobalSearchChanged);

    CollectionController.instance.fetchCollections();

    // CategoryBloc & ProductBloc already dispatch Initialize* on creation in main.dart.
    // Only fall back to legacy controllers if BLoCs are absent in the widget tree.
    if (context.read<CategoryBloc?>() == null) {
      CategoryController.instance.fetchCategories();
    }
    if (context.read<ProductBloc?>() == null) {
      ProductController.instance.fetchProducts();
    }
  }

  @override
  void dispose() {
    CategoryController.instance.removeListener(_onCatalogUpdated);
    CollectionController.instance.removeListener(_onCatalogUpdated);
    ProductController.instance.removeListener(_onCatalogUpdated);
    MerchandisingController.instance.removeListener(_onCatalogUpdated);
    MainNavHeader.globalSearchNotifier.removeListener(_onGlobalSearchChanged);
    super.dispose();
  }

  void _onGlobalSearchChanged() {
    if (!mounted) return;
    final next = MainNavHeader.globalSearchNotifier.value.trim();
    if (next.isEmpty) {
      if (_searchFilter.isNotEmpty) {
        setState(() => _searchFilter = '');
      }
      return;
    }
    MainNavHeader.globalSearchNotifier.value = '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsView(initialQuery: next),
      ),
    );
  }

  void _onCatalogUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  List<ProductItem> _getFilteredProducts(List<ProductItem> allProducts, List<CategoryItem> categories) {
    final trimmedQuery = _searchFilter.trim().toLowerCase();
    final list = allProducts.where((p) {
      final currentCategoryItem = categories.cast<CategoryItem?>().firstWhere(
        (c) => c?.id == _selectedCategory || c?.backendId == _selectedCategory,
        orElse: () => null,
      );
      final matchesCategory = _selectedCategory == 'all' ||
          (currentCategoryItem != null && currentCategoryItem.matchesProduct(p)) ||
          p.category.toLowerCase().contains(_selectedCategory.toLowerCase());
      final matchesSubcategory = _selectedSubcategory == null ||
          (currentCategoryItem != null
              ? currentCategoryItem.matchesSubcategory(p, _selectedSubcategory!)
              : (p.title.toLowerCase().contains(_selectedSubcategory!.toLowerCase()) ||
                  p.technicalName.toLowerCase().contains(_selectedSubcategory!.toLowerCase()) ||
                  p.category.toLowerCase().contains(_selectedSubcategory!.toLowerCase())));
      final matchesSearch = _matchesProductSearch(p, trimmedQuery);
      return matchesCategory && matchesSubcategory && matchesSearch;
    }).toList();
    if (_selectedCategory != 'all') {
      final currentCat = categories.cast<CategoryItem?>().firstWhere(
        (c) => c?.id == _selectedCategory || c?.backendId == _selectedCategory,
        orElse: () => null,
      );
      final backendKey = currentCat?.backendId ?? _selectedCategory;
      list.sort((a, b) {
        final ao = a.categorySortOrders[backendKey] ?? a.categorySortOrders[_selectedCategory] ?? a.displayOrder;
        final bo = b.categorySortOrders[backendKey] ?? b.categorySortOrders[_selectedCategory] ?? b.displayOrder;
        return ao.compareTo(bo);
      });
    } else {
      list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    }
    return ProductItem.sortInStockFirst(list);
  }

  bool _matchesProductSearch(ProductItem p, String trimmedLowerQuery) {
    if (trimmedLowerQuery.isEmpty) return true;
    final searchable = <String>[
      p.title,
      p.technicalName,
      p.category,
      p.vendor,
      p.sku ?? '',
      p.description ?? '',
      ...p.assignedCollections,
    ].join(' ').toLowerCase();
    final tokens = trimmedLowerQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.every(searchable.contains);
  }

  String _getCategoryTitle(String catId) {
    if (catId == 'all') return 'All Categories';
    final match = CategoryController.instance.findCategory(catId) ??
        CategoryItem(id: catId, name: catId, icon: '');
    return match.name;
  }

  void _openCategoryDetail(String categoryId, String? subcategory) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailView(
          initialCategoryId: categoryId,
          initialSubcategory: subcategory,
        ),
      ),
    );
  }

  void _openCart() {
    final isDesktop = MediaQuery.sizeOf(context).width >= 768;
    if (!isDesktop) {
      if (widget.embeddedInShell) {
        MainShellController.instance.selectTab(1);
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartView()),
        );
      }
    } else {
      _scaffoldKey.currentState?.openEndDrawer();
    }
  }

  void _onAddToCart(ProductItem product, ProductVariant variant) {
    CartToast.show(
      context,
      message: 'Added ${product.title} (${variant.label}) to cart',
      onViewCart: _openCart,
    );
  }

  void _onBuyNow(ProductItem product, ProductVariant variant) {
    _openCart();
  }

  @override
  Widget build(BuildContext context) {
    final categoryBloc = context.watch<CategoryBloc?>();
    final productBloc = context.watch<ProductBloc?>();

    final categories = categoryBloc?.state.effectiveCategories.isNotEmpty == true
        ? categoryBloc!.state.effectiveCategories
        : CategoryController.instance.categories;

    final allProducts = productBloc?.state.products.isNotEmpty == true
        ? productBloc!.state.products
        : ProductController.instance.products;

    final isCatalogError = (categoryBloc?.state.status == CategoryStatus.error ||
            productBloc?.state.status == ProductStatus.error) &&
        categories.isEmpty &&
        allProducts.isEmpty;

    final isCatalogLoading = (categories.isEmpty ||
            (allProducts.isEmpty &&
                (productBloc?.state.status == ProductStatus.loading ||
                    ProductController.instance.isLoading))) &&
        !isCatalogError;

    if (!CollectionController.instance.hasFetched &&
        !CollectionController.instance.isLoading &&
        CollectionController.instance.errorMessage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          CollectionController.instance.fetchCollections();
        }
      });
    }

    final filtered = (_selectedCategory != 'all' || _searchFilter.isNotEmpty)
        ? _getFilteredProducts(allProducts, categories)
        : const <ProductItem>[];
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 768;

    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) {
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

                // Main Header with interactive cart tap and mobile menu tap
                MainNavHeader(
                  onMenuTap: () {
                    _scaffoldKey.currentState?.openDrawer();
                  },
                  onCartTap: _openCart,
                ),

                // Category Ribbon with Dropdowns (Desktop only - on mobile, single clean header with hamburger drawer is used)
                if (isDesktop)
                  CategoryRibbon(
                    selectedCategoryId: _selectedCategory,
                    selectedSubcategory: _selectedSubcategory,
                    onCategorySelected: (catId, subcategory) {
                      _openCategoryDetail(catId, subcategory);
                    },
                  ),
              ],
            ),
          ),

          // Scrollable Page Content
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is UserScrollNotification) {
                  CategoryRibbon.dismissActiveOverlay?.call();
                }
                return false;
              },
              child: RefreshIndicator(
                color: AppColors.primaryCrimson,
                onRefresh: () => _refreshCatalog(context),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  slivers: [
                    SliverList(
                      delegate: SliverChildListDelegate(
                        addAutomaticKeepAlives: false,
                        [
                  // Hero Promotion Carousel
                  const HeroBannerCarousel(),

            // Main Product Catalog Section
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;

                return Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 8 : 20,
                    vertical: isMobile ? 12 : 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Loading State (Industry-level Shimmer Skeletons)
                          if (isCatalogLoading)
                            Padding(
                              padding: EdgeInsets.only(
                                top: isMobile ? 12 : 20,
                                bottom: isMobile ? 20 : 32,
                              ),
                              child: HomeLoadingSkeleton(isMobile: isMobile),
                            )
                          // Error State (e.g. backend offline)
                          else if (isCatalogError)
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(isMobile ? 24 : 36),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFFECACA)),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.cloud_off_rounded,
                                      size: 36,
                                      color: AppColors.primaryCrimson,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Backend Server Offline or Unreachable',
                                    style: GoogleFonts.mukta(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF991B1B),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'The website is attempting to load live categories and products from:\n${AppConstants.apiBaseUrl}\n\nPlease check network connectivity or retry in a few moments.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.mukta(
                                      fontSize: 12.5,
                                      color: const Color(0xFF7F1D1D),
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton.icon(
                                    onPressed: () => _refreshCatalog(context),
                                    icon: const Icon(Icons.refresh_rounded, size: 18),
                                    label: Text(
                                      'Retry Connection',
                                      style: GoogleFonts.mukta(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryCrimson,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          // Active Collection Filter View
                          else if (_selectedCollectionId != null) ...[
                            ..._buildSelectedCollectionSection(
                              CollectionController.instance.collections,
                              allProducts,
                              isMobile,
                              constraints,
                            ),
                          ]
                          // Active Search or Category Filter View
                          else if (_selectedCategory != 'all' || _searchFilter.isNotEmpty) ...[
                            _buildBestSellersHeader(filtered, isMobile),
                            SizedBox(height: isMobile ? 10 : 14),
                            if (filtered.isEmpty)
                              Container(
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
                                      allProducts.isEmpty
                                          ? 'No products available in the database yet.'
                                          : 'No agricultural products found matching your search.',
                                      style: GoogleFonts.mukta(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    if (allProducts.isNotEmpty)
                                      OutlinedButton(
                                        onPressed: () {
                                          setState(() {
                                            _selectedCategory = 'all';
                                            _selectedSubcategory = null;
                                            _searchFilter = '';
                                          });
                                        },
                                        child: const Text('Reset Filters'),
                                      ),
                                  ],
                                ),
                              )
                            else
                              _buildProductGrid(filtered, constraints, maxItems: filtered.length),
                          ]
                          // Default Home Screen: Ordered sections per storefront layout
                          else ...[
                            // 2. Recently Viewed
                            ListenableBuilder(
                              listenable: RecentlyViewedController.instance,
                              builder: (context, _) {
                                final recentProducts = RecentlyViewedController.instance
                                    .resolveProducts(allProducts, limit: 12);
                                if (recentProducts.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: EdgeInsets.only(bottom: isMobile ? 18 : 28),
                                  child: RecentlyViewedSection(
                                    products: recentProducts,
                                    isMobile: isMobile,
                                    onClearHistory: () =>
                                        RecentlyViewedController.instance.clear(),
                                    onViewAll: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RecentlyViewedView(),
                                        ),
                                      );
                                    },
                                    onProductTap: (product) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProductDetailView(product: product),
                                        ),
                                      );
                                    },
                                    onAddToCart: (p, v) => _onAddToCart(p, v),
                                    onBuyNow: (p, v) => _onBuyNow(p, v),
                                  ),
                                );
                              },
                            ),
                            // 3. Best Sellers
                            ListenableBuilder(
                              listenable: CollectionController.instance,
                              builder: (context, _) {
                                final collections =
                                    CollectionController.instance.collections;
                                if (collections.isEmpty) {
                                  return const SizedBox.shrink();
                                }

                                StoreCollection? bestSellerCol;
                                for (final c in collections) {
                                  if (_isBestSellerCollection(c)) {
                                    bestSellerCol = c;
                                    break;
                                  }
                                }

                                final bestSellerProducts = bestSellerCol == null ||
                                        !MerchandisingController.instance.isSectionEnabled('collection:${bestSellerCol.id}')
                                    ? const <ProductItem>[]
                                    : MerchandisingController.instance.applyMerchandising(
                                        'collection:${bestSellerCol.id}',
                                        allProducts
                                            .where((p) =>
                                                bestSellerCol!.matchesProduct(p))
                                            .toList()
                                          ..sort((a, b) {
                                            final ao = a.collectionSortOrders[
                                                    bestSellerCol!.id] ??
                                                a.displayOrder;
                                            final bo = b.collectionSortOrders[
                                                    bestSellerCol.id] ??
                                                b.displayOrder;
                                            return ao.compareTo(bo);
                                          }),
                                        allCatalog: allProducts,
                                      );

                                if (bestSellerCol == null ||
                                    bestSellerProducts.isEmpty) {
                                  return const SizedBox.shrink();
                                }

                                return Padding(
                                  padding: EdgeInsets.only(
                                      bottom: isMobile ? 10 : 16),
                                  child: FarmerFavouritesSection(
                                    allProducts: bestSellerProducts,
                                    categories: categories,
                                    isMobile: isMobile,
                                    onViewAll: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              CollectionDetailView(
                                            collection: bestSellerCol!,
                                          ),
                                        ),
                                      );
                                    },
                                    onProductTap: (product) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProductDetailView(
                                                  product: product),
                                        ),
                                      );
                                    },
                                    onAddToCart: (p, v) =>
                                        _onAddToCart(p, v),
                                    onBuyNow: (p, v) => _onBuyNow(p, v),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // 4. Full-Bleed Explore Our Partner Brands Section (Shop by Brands)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty &&
                allProducts.isNotEmpty &&
                MerchandisingController.instance.isSectionEnabled('home:brands'))
              Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).size.width < 600 ? 18 : 28,
                ),
                child: PartnerBrandsSection(
                  allProducts: allProducts,
                  isMobile: MediaQuery.of(context).size.width < 600,
                  onSelectBrand: (brandQuery) {
                    MainNavHeader.globalSearchNotifier.value = brandQuery;
                  },
                ),
              ),

            // 4b. Shop Products by Category Bento Section
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty &&
                categories.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).size.width < 600 ? 18 : 28,
                ),
                child: ShopProductsByCategorySection(
                  categories: categories,
                  allProducts: allProducts,
                  isMobile: MediaQuery.of(context).size.width < 600,
                  onSelectCategory: _openCategoryDetail,
                  onViewAllCategories: () => _openCategoryDetail('all', null),
                ),
              ),

            // 5. Featured Root Categories (Crop Protection & Crop Nutrition) + Featured Sub-Categories
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 600;
                  return Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 8 : 20,
                      0,
                      isMobile ? 8 : 20,
                      isMobile ? 8 : 14,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1680),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ..._buildFeaturedRootCategorySections(
                              categories,
                              allProducts,
                              isMobile,
                              constraints,
                            ),
                            ..._buildFeaturedSubcategorySections(
                              categories,
                              allProducts,
                              isMobile,
                              constraints,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

            // Full-Bleed Exclusive B1G1 Offers Section (dynamic from `buy-1-get-1` collection)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final b1g1Col =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('buy-1-get-1') ||
                            c.slug.toLowerCase().contains('b1g1') ||
                            c.name.toLowerCase().contains('buy 1')),
                    orElse: () => null,
                  );
                  if (b1g1Col == null ||
                      !MerchandisingController.instance.isSectionEnabled('collection:${b1g1Col.id}')) {
                    return const SizedBox.shrink();
                  }
                  final b1g1Products = MerchandisingController.instance.applyMerchandising(
                    'collection:${b1g1Col.id}',
                    allProducts
                        .where(
                            (p) => b1g1Col.matchesProduct(p))
                        .toList()
                      ..sort((a, b) {
                        final ao = a.collectionSortOrders[b1g1Col.id] ??
                            a.displayOrder;
                        final bo = b.collectionSortOrders[b1g1Col.id] ??
                            b.displayOrder;
                        return ao.compareTo(bo);
                      }),
                    allCatalog: allProducts,
                  );
                  if (b1g1Products.isEmpty) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: BuyOneGetOneSection(
                      collection: b1g1Col,
                      products: b1g1Products,
                      isMobile: isMob,
                      onSelectProduct: (product) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailView(
                              product: product,
                            ),
                          ),
                        );
                      },
                      onViewAllOffers: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: b1g1Col,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 6. Full-Bleed Shop by Crop Section (edge-to-edge across entire screen)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final cropCol = collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('crop') ||
                            c.name.toLowerCase().contains('crop')) &&
                        c.subCollections.isNotEmpty,
                    orElse: () => null,
                  );
                  if (cropCol == null) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: ShopByCropSection(
                      collection: cropCol,
                      isMobile: isMob,
                      onSelectCrop: (sub) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SubCollectionDetailView(
                              collection: cropCol,
                              subCollection: sub,
                            ),
                          ),
                        );
                      },
                      onViewAllCrops: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: cropCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 7. Full-Bleed Shop by Disease Section
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final diseaseCol =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('disease') ||
                            c.name.toLowerCase().contains('disease')) &&
                        c.subCollections.isNotEmpty,
                    orElse: () => null,
                  );
                  if (diseaseCol == null) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: ShopByDiseaseSection(
                      collection: diseaseCol,
                      isMobile: isMob,
                      onSelectProblem: (sub) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SubCollectionDetailView(
                              collection: diseaseCol,
                              subCollection: sub,
                            ),
                          ),
                        );
                      },
                      onViewAllProblems: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: diseaseCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 8. Full-Bleed Shop by Pests Section (dynamic from `shop-by-pests` collection)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final pestCol =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('pest') ||
                            c.name.toLowerCase().contains('pest')) &&
                        c.subCollections.isNotEmpty,
                    orElse: () => null,
                  );
                  if (pestCol == null) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: ShopByPestSection(
                      collection: pestCol,
                      isMobile: isMob,
                      onSelectPest: (sub) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SubCollectionDetailView(
                              collection: pestCol,
                              subCollection: sub,
                            ),
                          ),
                        );
                      },
                      onViewAllPests: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: pestCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 9. Full-Bleed New Arrivals Section (dynamic from `new-arrivals` collection)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final newArrivalsCol =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('new-arrival') ||
                            c.name.toLowerCase().contains('new arrival')),
                    orElse: () => null,
                  );
                  if (newArrivalsCol == null ||
                      !MerchandisingController.instance.isSectionEnabled('collection:${newArrivalsCol.id}')) {
                    return const SizedBox.shrink();
                  }
                  final newArrivalProducts = MerchandisingController.instance.applyMerchandising(
                    'collection:${newArrivalsCol.id}',
                    allProducts
                        .where((p) => newArrivalsCol.matchesProduct(p))
                        .toList()
                      ..sort((a, b) {
                        final ao = a.collectionSortOrders[newArrivalsCol.id] ??
                            a.displayOrder;
                        final bo = b.collectionSortOrders[newArrivalsCol.id] ??
                            b.displayOrder;
                        return ao.compareTo(bo);
                      }),
                    allCatalog: allProducts,
                  );
                  if (newArrivalProducts.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: NewArrivalsSection(
                      collection: newArrivalsCol,
                      products: newArrivalProducts,
                      isMobile: isMob,
                      onSelectProduct: (product) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailView(
                              product: product,
                            ),
                          ),
                        );
                      },
                      onAddToCart: (p, v) => _onAddToCart(p, v),
                      onBuyNow: (p, v) => _onBuyNow(p, v),
                      onViewAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: newArrivalsCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 10. Full-Bleed Seasonal Offers Section (dynamic from `seasonal-offers` collection)
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final seasonalCol =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('seasonal') ||
                            c.name.toLowerCase().contains('seasonal')),
                    orElse: () => null,
                  );
                  if (seasonalCol == null) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: SeasonalOffersSection(
                      collection: seasonalCol,
                      isMobile: isMob,
                      onExploreDeals: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: seasonalCol,
                            ),
                          ),
                        );
                      },
                      onViewAllOffers: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: seasonalCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            // 12. Why Shop With EBS section
            const WhyShopWithEbsSection(),

            // 13. The Rest: Bulk Deals & Any Remaining Collections
            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              ListenableBuilder(
                listenable: CollectionController.instance,
                builder: (context, _) {
                  final collections = CollectionController.instance.collections;
                  final bulkCol =
                      collections.cast<StoreCollection?>().firstWhere(
                    (c) =>
                        c != null &&
                        (c.slug.toLowerCase().contains('bulk') ||
                            c.name.toLowerCase().contains('bulk')),
                    orElse: () => null,
                  );
                  if (bulkCol == null ||
                      !MerchandisingController.instance.isSectionEnabled('collection:${bulkCol.id}')) {
                    return const SizedBox.shrink();
                  }
                  final bulkProducts = MerchandisingController.instance.applyMerchandising(
                    'collection:${bulkCol.id}',
                    allProducts
                        .where((p) => bulkCol.matchesProduct(p))
                        .toList()
                      ..sort((a, b) {
                        final ao = a.collectionSortOrders[bulkCol.id] ??
                            a.displayOrder;
                        final bo = b.collectionSortOrders[bulkCol.id] ??
                            b.displayOrder;
                        return ao.compareTo(bo);
                      }),
                    allCatalog: allProducts,
                  );
                  if (bulkProducts.isEmpty) return const SizedBox.shrink();
                  final isMob = MediaQuery.of(context).size.width < 600;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isMob ? 18 : 28),
                    child: BulkDealsSection(
                      collection: bulkCol,
                      products: bulkProducts,
                      isMobile: isMob,
                      onSelectProduct: (product) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailView(
                              product: product,
                            ),
                          ),
                        );
                      },
                      onAddToCart: (p, v) => _onAddToCart(p, v),
                      onBuyNow: (p, v) => _onBuyNow(p, v),
                      onExploreBulkDeals: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailView(
                              collection: bulkCol,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),

            if (!isCatalogLoading &&
                !isCatalogError &&
                _selectedCategory == 'all' &&
                _selectedCollectionId == null &&
                _searchFilter.isEmpty)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 600;
                  return ListenableBuilder(
                    listenable: CollectionController.instance,
                    builder: (context, _) {
                      final collections =
                          CollectionController.instance.collections;
                      if (collections.isEmpty) return const SizedBox.shrink();
                      StoreCollection? bestSellerCol;
                      for (final c in collections) {
                        if (_isBestSellerCollection(c)) {
                          bestSellerCol = c;
                          break;
                        }
                      }
                      final remainingCollections = collections
                          .where((c) => c.id != bestSellerCol?.id)
                          .toList();
                      final sectionWidgets = _buildCollectionsSections(
                        remainingCollections,
                        allProducts,
                        isMobile,
                        constraints,
                      );
                      if (sectionWidgets.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 8 : 20,
                          0,
                          isMobile ? 8 : 20,
                          isMobile ? 24 : 44,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1680),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: sectionWidgets,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

            // Integrated Footer with Trust Badges
            const WebFooter(),
                        ],
                      ),
                    ),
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

  Widget _buildProductGrid(
    List<ProductItem> products,
    BoxConstraints constraints, {
    int maxItems = 6,
  }) {
    int crossAxisCount = 5;
    double childAspectRatio = 0.65;
    double crossAxisSpacing = 14;
    double mainAxisSpacing = 14;

    if (constraints.maxWidth < 600) {
      crossAxisCount = 2;
      childAspectRatio = 0.58;
      crossAxisSpacing = 8;
      mainAxisSpacing = 8;
    } else if (constraints.maxWidth < 850) {
      crossAxisCount = 3;
      childAspectRatio = 0.62;
      crossAxisSpacing = 10;
      mainAxisSpacing = 10;
    } else if (constraints.maxWidth < 1180) {
      crossAxisCount = 4;
      childAspectRatio = 0.64;
      crossAxisSpacing = 12;
      mainAxisSpacing = 12;
    } else if (constraints.maxWidth < 1520) {
      crossAxisCount = 5;
      childAspectRatio = 0.68;
      crossAxisSpacing = 14;
      mainAxisSpacing = 14;
    } else {
      crossAxisCount = 6;
      childAspectRatio = 0.70;
      crossAxisSpacing = 16;
      mainAxisSpacing = 16;
    }

    final displayedProducts = products.take(maxItems).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: displayedProducts.length,
      itemBuilder: (context, index) {
        final product = displayedProducts[index];
        return ProductCard(
          product: product,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProductDetailView(product: product),
              ),
            );
          },
          onAddToCart: (p, v) => _onAddToCart(p, v),
          onBuyNow: (p, v) => _onBuyNow(p, v),
        );
      },
    );
  }

  List<Widget> _buildFeaturedRootCategorySections(
    List<CategoryItem> categories,
    List<ProductItem> allProducts,
    bool isMobile,
    BoxConstraints constraints,
  ) {
    final List<Widget> sections = [];
    final specs = <({
      String displayTitle,
      bool Function(CategoryItem c) match,
    })>[
      (
        displayTitle: 'Crop Protection',
        match: (c) => c.name.trim().toLowerCase().contains('crop protection'),
      ),
      (
        displayTitle: 'Crop Nutrition',
        match: (c) {
          final n = c.name.trim().toLowerCase();
          return n.contains('crop nutrition') || n.contains('crop nutrient');
        },
      ),
    ];

    final available = ProductItem.sortInStockFirst(allProducts);

    for (final spec in specs) {
      final matchedCats = categories.where(spec.match).toList();
      if (matchedCats.isEmpty) continue;
      final primaryCat = matchedCats.first;
      final catKey = 'category:${primaryCat.backendId ?? primaryCat.id}';
      if (!MerchandisingController.instance.isSectionEnabled(catKey)) {
        continue;
      }

      final validIds = <String>{};
      final validNames = <String>{};
      for (final c in matchedCats) {
        if ((c.backendId ?? '').trim().isNotEmpty) {
          validIds.add(c.backendId!.trim().toLowerCase());
        }
        if (c.id.trim().isNotEmpty) {
          validIds.add(c.id.trim().toLowerCase());
        }
        validNames.add(c.name.trim().toLowerCase());
        for (final g in c.groups) {
          if ((g.id ?? '').trim().isNotEmpty) {
            validIds.add(g.id!.trim().toLowerCase());
          }
          validNames.add(g.name.trim().toLowerCase());
        }
      }

      final matchedProducts = available.where((p) {
        final cid = p.categoryId?.trim().toLowerCase() ?? '';
        if (cid.isNotEmpty && validIds.contains(cid)) return true;
        if (p.subCategoryIds.any((id) => validIds.contains(id.trim().toLowerCase()))) {
          return true;
        }
        return validNames.contains(p.category.trim().toLowerCase());
      }).toList();

      if (matchedProducts.isEmpty) continue;

      final sortKey = primaryCat.backendId ?? primaryCat.id;
      matchedProducts.sort((a, b) {
        final ao = a.categorySortOrders[sortKey] ?? a.displayOrder;
        final bo = b.categorySortOrders[sortKey] ?? b.displayOrder;
        return ao.compareTo(bo);
      });
      final orderedProducts = MerchandisingController.instance.applyMerchandising(
        catKey,
        matchedProducts,
        allCatalog: allProducts,
      );

      sections.add(
        Padding(
          padding: EdgeInsets.only(top: isMobile ? 16 : 24),
          child: Column(
            key: ValueKey('home_root_cat_section_${spec.displayTitle}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTwoToneSectionHeading(
                eyebrow: 'CATEGORY • ${orderedProducts.length} PRODUCTS',
                title: primaryCat.name.isNotEmpty ? primaryCat.name : spec.displayTitle,
                isMobile: isMobile,
                onViewAll: () => _openCategoryDetail(primaryCat.id, null),
              ),
              SizedBox(height: isMobile ? 10 : 14),
              _buildProductGrid(orderedProducts, constraints, maxItems: 6),
              if (isMobile) ...[
                const SizedBox(height: 14),
                Center(
                  child: ViewAllPillButton(
                    label: 'View All',
                    isMobile: true,
                    onTap: () => _openCategoryDetail(primaryCat.id, null),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return sections;
  }

  List<Widget> _buildFeaturedSubcategorySections(
    List<CategoryItem> categories,
    List<ProductItem> allProducts,
    bool isMobile,
    BoxConstraints constraints,
  ) {
    final List<Widget> sections = [];
    final specs = <({
      String displayTitle,
      String eyebrow,
      bool Function(CategoryGroup g) match,
    })>[
      (
        displayTitle: 'Insecticides',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return n.contains('insecticid') && !n.contains('bio');
        },
      ),
      (
        displayTitle: 'Fertilizers',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return (n == 'fertilizer' || n == 'fertilizers') &&
              !n.contains('bio') &&
              !n.contains('npk') &&
              !n.contains('water soluble');
        },
      ),
      (
        displayTitle: 'Plant Growth Regulators (PGR)',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return n.contains('growth regulator') || n.contains('pgr');
        },
      ),
      (
        displayTitle: 'Fungicides',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return n.contains('fungicid') && !n.contains('bio');
        },
      ),
      (
        displayTitle: 'Bio Products',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return n.contains('bio pesticide') ||
              n.contains('bio fertilizer') ||
              n.contains('bio fertlizer') ||
              n.contains('bio fungicide') ||
              n.contains('bio insecticide') ||
              n.contains('bio product');
        },
      ),
      (
        displayTitle: 'NPK & Water Soluble Fertilizers',
        eyebrow: 'SUB-CATEGORY',
        match: (g) {
          final n = g.name.trim().toLowerCase();
          return n.contains('water soluble') || n.contains('npk');
        },
      ),
    ];

    final available = ProductItem.sortInStockFirst(allProducts);

    for (final spec in specs) {
      CategoryItem? primaryParent;
      CategoryGroup? primaryGroup;
      final matchedIds = <String>{};
      final matchedProducts = <ProductItem>[];

      for (final cat in categories) {
        for (final g in cat.groups) {
          if (!spec.match(g)) continue;
          primaryParent ??= cat;
          primaryGroup ??= g;
          final gId = g.id?.trim().toLowerCase() ?? '';
          final gName = g.name.trim().toLowerCase();
          for (final p in available) {
            if (matchedIds.contains(p.id)) continue;
            final byId = gId.isNotEmpty &&
                (p.categoryId?.trim().toLowerCase() == gId ||
                    p.subCategoryIds.any((id) => id.trim().toLowerCase() == gId));
            final byName = p.category.trim().toLowerCase() == gName;
            if (byId || byName) {
              matchedIds.add(p.id);
              matchedProducts.add(p);
            }
          }
        }
      }

      if (primaryParent == null ||
          primaryGroup == null ||
          matchedProducts.isEmpty) {
        continue;
      }

      final subKey = primaryGroup.id != null && primaryGroup.id!.isNotEmpty
          ? 'subcategory:${primaryGroup.id}'
          : 'category:${primaryParent.backendId ?? primaryParent.id}';
      if (!MerchandisingController.instance.isSectionEnabled(subKey)) {
        continue;
      }
      final gSortKey = primaryGroup.id ?? '';
      matchedProducts.sort((a, b) {
        final ao = (gSortKey.isNotEmpty ? a.categorySortOrders[gSortKey] : null) ??
            a.categorySortOrders[primaryParent!.backendId ?? primaryParent.id] ??
            a.displayOrder;
        final bo = (gSortKey.isNotEmpty ? b.categorySortOrders[gSortKey] : null) ??
            b.categorySortOrders[primaryParent!.backendId ?? primaryParent.id] ??
            b.displayOrder;
        return ao.compareTo(bo);
      });
      final orderedSubProducts = MerchandisingController.instance.applyMerchandising(
        subKey,
        matchedProducts,
        fallbackKey: 'category:${primaryParent.backendId ?? primaryParent.id}',
        allCatalog: allProducts,
      );

      final parentId = spec.displayTitle == 'Bio Products'
          ? 'all'
          : primaryParent.id;
      final subName = spec.displayTitle == 'Bio Products'
          ? 'Bio Products'
          : primaryGroup.name;

      sections.add(
        Padding(
          padding: EdgeInsets.only(top: isMobile ? 20 : 30),
          child: Column(
            key: ValueKey('home_subcat_section_${spec.displayTitle}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTwoToneSectionHeading(
                eyebrow: '${spec.eyebrow} • ${orderedSubProducts.length} PRODUCTS',
                title: spec.displayTitle,
                isMobile: isMobile,
                onViewAll: () => _openCategoryDetail(parentId, subName),
              ),
              SizedBox(height: isMobile ? 10 : 14),
              _buildProductGrid(orderedSubProducts, constraints, maxItems: 6),
              if (isMobile) ...[
                const SizedBox(height: 14),
                Center(
                  child: ViewAllPillButton(
                    label: 'View All',
                    isMobile: true,
                    onTap: () => _openCategoryDetail(parentId, subName),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return sections;
  }

  Widget _buildTwoToneSectionHeading({
    required String eyebrow,
    required String title,
    required bool isMobile,
    Widget? leadingIcon,
    required VoidCallback onViewAll,
  }) {
    const brandRed = Color(0xFFC81E1E);
    return AnimatedBuilder(
      animation: DynamicTranslationService.instance,
      builder: (context, _) {
        final displayTitle = DynamicTranslationService.instance.translateSync(title);
        final words = displayTitle.trim().split(RegExp(r'\s+'));
        final firstPart =
            words.length > 1 ? '${words.sublist(0, words.length - 1).join(' ')} ' : '';
        final lastWord = words.isNotEmpty ? words.last : displayTitle;

        return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 16, height: 2, color: brandRed),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      eyebrow.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        color: brandRed,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (leadingIcon != null) ...[
                    leadingIcon,
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          if (firstPart.isNotEmpty)
                            TextSpan(
                              text: firstPart,
                              style: GoogleFonts.mukta(
                                fontSize: isMobile ? 21 : 27,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                                height: 1.15,
                              ),
                            ),
                          TextSpan(
                            text: lastWord,
                            style: GoogleFonts.mukta(
                              fontSize: isMobile ? 21 : 27,
                              fontWeight: FontWeight.w800,
                              color: words.length > 1
                                  ? brandRed
                                  : const Color(0xFF111827),
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!isMobile) ...[
          const SizedBox(width: 12),
          ViewAllPillButton(
            label: LanguageController.instance.tr('view_all'),
            compact: true,
            onTap: onViewAll,
          ),
        ],
      ],
    );
      },
    );
  }

  Widget _buildBestSellersHeader(List<ProductItem> filtered, bool isMobile) {
    final bool isFiltered = _selectedCategory != 'all' || _selectedSubcategory != null || _searchFilter.isNotEmpty;
    final String title;
    if (_searchFilter.isNotEmpty) {
      title = 'Search Results';
    } else if (_selectedCategory != 'all') {
      title = _getCategoryTitle(_selectedCategory);
    } else {
      title = LanguageController.instance.tr('best_sellers');
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 18,
        vertical: isMobile ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 3.5,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.primaryCrimson,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              title,
                              style: GoogleFonts.mukta(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8E8E8),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.25)),
                            ),
                            child: Text(
                              '${filtered.length}',
                              style: GoogleFonts.mukta(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDarkCrimson,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildViewAllButton(isMobile: true),
                  ],
                ),
                if (isFiltered) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filtered by: ${_getCategoryTitle(_selectedCategory)}${_selectedSubcategory != null ? ' > $_selectedSubcategory' : ''}',
                          style: GoogleFonts.mukta(fontSize: 11, color: AppColors.primaryCrimson, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _selectedCategory = 'all';
                            _selectedSubcategory = null;
                            _searchFilter = '';
                          });
                        },
                        child: Text(
                          'Reset',
                          style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryCrimson),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left: Accent Bar + Best Sellers + Count + Tagline
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.primaryCrimson,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: GoogleFonts.mukta(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8E8E8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryCrimson,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${filtered.length} Products',
                        style: GoogleFonts.mukta(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDarkCrimson,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isFiltered
                        ? '• Showing ${_getCategoryTitle(_selectedCategory)}${_selectedSubcategory != null ? ' > $_selectedSubcategory' : ''}'
                        : '• 100% Genuine Lab Tested EBS Bio-Inputs with Nationwide Delivery',
                    style: GoogleFonts.mukta(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 16),
                // Right: Clear (if filtered) + View All Button
                if (isFiltered) ...[
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCategory = 'all';
                        _selectedSubcategory = null;
                        _searchFilter = '';
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.softRose,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.close_rounded, size: 13, color: AppColors.primaryCrimson),
                          const SizedBox(width: 4),
                          Text(
                            'Clear Filter',
                            style: GoogleFonts.mukta(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryCrimson,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                _buildViewAllButton(isMobile: false),
              ],
            ),
    );
  }

  void _navigateToCategoryDetail(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailView(
          initialCategoryId: _selectedCategory,
          initialSubcategory: _selectedSubcategory,
          isBestSellersOnly: _selectedCategory == 'all',
        ),
      ),
    );
  }

  Widget _buildViewAllButton({required bool isMobile}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _navigateToCategoryDetail(context),
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryCrimson, AppColors.primaryDarkCrimson],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 16,
            vertical: isMobile ? 6 : 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                LanguageController.instance.tr('view_all'),
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 11.5 : 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: isMobile ? 11 : 13,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isBestSellerCollection(StoreCollection col) {
    final key = '${col.name} ${col.slug}'.toLowerCase();
    return key.contains('best seller') ||
        key.contains('bestseller') ||
        key.contains('farmer favourite') ||
        key.contains('farmer favorite');
  }

  List<Widget> _buildCollectionsSections(
    List<StoreCollection> collections,
    List<ProductItem> allProducts,
    bool isMobile,
    BoxConstraints constraints,
  ) {
    final availableProducts = ProductItem.sortInStockFirst(allProducts);
    final List<Widget> widgets = [];

    for (final col in collections) {
      final slugLower = col.slug.toLowerCase();
      final nameLower = col.name.toLowerCase();
      final isCropCollection =
          slugLower.contains('crop') || nameLower.contains('crop');
      final isDiseaseCollection =
          slugLower.contains('disease') || nameLower.contains('disease');
      final isPestCollection =
          slugLower.contains('pest') || nameLower.contains('pest');
      final isB1g1Collection = slugLower.contains('buy-1-get-1') ||
          slugLower.contains('b1g1') ||
          nameLower.contains('buy 1');
      final isSeasonalCollection =
          slugLower.contains('seasonal') || nameLower.contains('seasonal');
      final isNewArrivalsCollection = slugLower.contains('new-arrival') ||
          nameLower.contains('new arrival');
      final isBulkDealsCollection =
          slugLower.contains('bulk') || nameLower.contains('bulk');
      if (isCropCollection ||
          isDiseaseCollection ||
          isPestCollection ||
          isB1g1Collection ||
          isSeasonalCollection ||
          isNewArrivalsCollection ||
          isBulkDealsCollection) {
        continue;
      }

      final colProducts = availableProducts.where(col.matchesProduct).toList();
      final totalCount = colProducts.isNotEmpty ? colProducts.length : col.productCount;
      final visibleSubs = col.subCollections.take(6).toList();

      widgets.add(
        Padding(
          padding: EdgeInsets.only(bottom: isMobile ? 18 : 28),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(isMobile ? 12 : 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTwoToneSectionHeading(
                  eyebrow: col.subCollections.isNotEmpty
                      ? 'COLLECTION • ${col.subCollections.length} SUB-COLLECTIONS • $totalCount PRODUCTS'
                      : 'COLLECTION • $totalCount PRODUCTS',
                  title: col.name,
                  isMobile: isMobile,
                  leadingIcon: (col.image != null && col.image!.trim().isNotEmpty)
                      ? AppProductImage(
                          imageUrl: col.image!,
                          width: isMobile ? 24 : 28,
                          height: isMobile ? 24 : 28,
                          fit: BoxFit.cover,
                          borderRadius: 6,
                        )
                      : null,
                  onViewAll: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CollectionDetailView(collection: col),
                      ),
                    );
                  },
                ),
                if (visibleSubs.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: isMobile ? 10 : 14),
                    child: const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  ),
                  Builder(
                    builder: (context) {
                      final int maxCols = constraints.maxWidth >= 1100
                          ? 8
                          : (constraints.maxWidth >= 750
                              ? 6
                              : (constraints.maxWidth >= 450 ? 4 : 3));
                      final double circleSize = isMobile ? 68.0 : 88.0;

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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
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
                                          color: AppColors.primaryCrimson
                                              .withValues(alpha: 0.25),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.04),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipOval(
                                        child: (sub.image != null &&
                                                sub.image!.isNotEmpty)
                                            ? AppProductImage(
                                                imageUrl: sub.image!,
                                                fit: BoxFit.cover,
                                              )
                                            : const Icon(
                                                Icons.eco_rounded,
                                                color: AppColors.primaryCrimson,
                                                size: 22,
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
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: subDisplayCount > 0
                                                ? AppColors.primaryCrimson
                                                    .withValues(alpha: 0.35)
                                                : const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Text(
                                          '$subDisplayCount',
                                          style: GoogleFonts.mukta(
                                            fontSize: 9.5,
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
                                TrText(
                                  sub.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.mukta(
                                    fontSize: isMobile ? 10.5 : 12.5,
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

                      if (isMobile) {
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: visibleSubs
                                .map(
                                  (sub) => Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: SizedBox(
                                      width: 84,
                                      child: buildSubCircleTile(sub),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        );
                      }

                      if (visibleSubs.length <= maxCols) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: visibleSubs
                              .map(
                                (sub) => Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 4 : 6,
                                    ),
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
                        itemCount: visibleSubs.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: maxCols,
                          mainAxisExtent: isMobile ? 88 : 134,
                          crossAxisSpacing: isMobile ? 8 : 12,
                          mainAxisSpacing: isMobile ? 10 : 14,
                        ),
                        itemBuilder: (context, index) =>
                            buildSubCircleTile(visibleSubs[index]),
                      );
                    },
                  ),
                ],
                if (isMobile) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: ViewAllPillButton(
                      label: LanguageController.instance.tr('view_all'),
                      isMobile: true,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CollectionDetailView(collection: col),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  List<Widget> _buildSelectedCollectionSection(
    List<StoreCollection> collections,
    List<ProductItem> allProducts,
    bool isMobile,
    BoxConstraints constraints,
  ) {
    final col = collections.where((c) => c.id == _selectedCollectionId).firstOrNull;
    if (col == null) {
      return [
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _selectedCollectionId = null;
            _selectedSubCollectionId = null;
          }),
          icon: const Icon(Icons.arrow_back_rounded, size: 16),
          label: const Text('Back to Home'),
        ),
      ];
    }

    final availableProducts = ProductItem.sortInStockFirst(allProducts);
    final activeSub = _selectedSubCollectionId == null
        ? null
        : col.subCollections.where((s) => s.id == _selectedSubCollectionId).firstOrNull;

    final rawFiltered = availableProducts.where((p) {
      if (activeSub != null) return col.matchesSubCollection(p, activeSub);
      return col.matchesProduct(p);
    }).toList();
    final filtered = MerchandisingController.instance.applyMerchandising(
      activeSub != null ? 'subcollection:${col.id}:${activeSub.id}' : 'collection:${col.id}',
      rawFiltered,
      allCatalog: availableProducts,
    );

    return [
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(isMobile ? 14 : 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _selectedCollectionId = null;
                    _selectedSubCollectionId = null;
                  }),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('All Collections'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    col.name,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 17 : 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8E8E8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${filtered.length} Products',
                    style: GoogleFonts.mukta(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDarkCrimson,
                    ),
                  ),
                ),
              ],
            ),
            if (col.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                col.description,
                style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
            if (col.subCollections.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedSubCollectionId == null,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedSubCollectionId = null),
                  ),
                  ...col.subCollections.map(
                    (sub) => ChoiceChip(
                      label: Text(sub.name),
                      selected: _selectedSubCollectionId == sub.id,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selectedSubCollectionId = sub.id),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      SizedBox(height: isMobile ? 12 : 18),
      if (filtered.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: Text(
              'No products assigned to this collection yet.',
              style: GoogleFonts.mukta(fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
        )
      else
        _buildProductGrid(filtered, constraints, maxItems: filtered.length),
    ];
  }

  Future<void> _refreshCatalog(BuildContext context) async {
    final catB = context.read<CategoryBloc?>();
    final prodB = context.read<ProductBloc?>();

    final futures = <Future<dynamic>>[
      CollectionController.instance.fetchCollections(forceRefresh: true),
    ];
    if (catB != null) {
      catB.add(const FetchCategories(isRefresh: true));
      futures.add(
        catB.stream
            .firstWhere((s) => s.status != CategoryStatus.loading)
            .timeout(const Duration(seconds: 8), onTimeout: () => catB.state),
      );
    } else {
      futures.add(CategoryController.instance.fetchCategories(forceRefresh: true));
    }

    if (prodB != null) {
      prodB.add(const FetchProducts(isRefresh: true));
      futures.add(
        prodB.stream
            .firstWhere((s) => s.status != ProductStatus.loading)
            .timeout(const Duration(seconds: 8), onTimeout: () => prodB.state),
      );
    } else {
      futures.add(ProductController.instance.fetchProducts(forceRefresh: true));
    }

    await Future.wait(futures);
  }

  Widget _buildMobileNavigationDrawer(BuildContext context) {
    return MobileNavigationDrawer(
      selectedCategoryId: _selectedCategory,
      selectedSubcategory: _selectedSubcategory,
      onCategorySelected: (catId, sub) {
        _openCategoryDetail(catId, sub);
      },
      onAllProductsSelected: () {
        _openCategoryDetail('all', null);
      },
    );
  }


}
