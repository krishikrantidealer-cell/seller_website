import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/recently_viewed_state.dart';
import '../../data/models/wishlist_state.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/merchandising_service.dart';
import '../../data/services/product_api_service.dart';
import '../../logic/product/product_bloc.dart';
import '../../core/payment/fastrr_checkout_gateway.dart';
import '../widgets/app_product_image.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/cart_toast.dart';
import '../widgets/mobile_navigation_drawer.dart';
import '../widgets/product_card.dart';
import '../widgets/web_footer.dart';
import '../technical/technical_search_view.dart';
import '../search/search_results_view.dart';
import '../orders/my_orders_view.dart';

class ProductDetailView extends StatefulWidget {
  final ProductItem product;

  const ProductDetailView({
    super.key,
    required this.product,
  });

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _tabsScrollController = ScrollController();
  late ProductItem _liveProduct;
  ProductItem get _product => _liveProduct;
  late ProductVariant _selectedVariant;
  int _activeTabIndex = 0;
  int _selectedImageIndex = 0;
  final Set<int> _expandedMobileSections = {0};
  bool _isDescriptionExpanded = false;
  int _desktopDetailTabIndex = 0;

  // Farmer Reviews State
  late List<FarmerReviewItem> _reviews;
  bool _isWritingReview = false;
  int _newReviewRating = 5;
  String _newReviewCrop = 'Cotton';
  String _selectedReviewFilter = 'all'; // 'all', 'media', '5star'
  String? _formValidationError;

  final TextEditingController _reviewAuthorController = TextEditingController();
  final TextEditingController _reviewRoleController = TextEditingController();
  final TextEditingController _reviewTitleController = TextEditingController();
  final TextEditingController _reviewCommentController = TextEditingController();
  final List<String> _newReviewImages = [];
  Map<String, String>? _newReviewVideo;

  double get _averageRating {
    if (_reviews.isNotEmpty) {
      final total = _reviews.fold<int>(0, (sum, item) => sum + item.rating);
      return total / _reviews.length;
    }
    return _product.rating;
  }

  int get _totalReviewsCount =>
      _reviews.isNotEmpty ? _reviews.length : _product.reviewsCount;

  @override
  void initState() {
    super.initState();
    _liveProduct = widget.product;
    _selectedVariant = widget.product.defaultVariant;
    _initReviews();
    ProductController.instance.addListener(_onCatalogUpdated);
    if (widget.product.id.trim().isNotEmpty) {
      WebUrlHelper.pushRoute('/product/${Uri.encodeComponent(widget.product.id)}');
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      RecentlyViewedController.instance.recordView(widget.product);
    });
  }

  void _onCatalogUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant ProductDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      if (oldWidget.product.id.trim().isNotEmpty) {
        WebUrlHelper.popRoute('/product/${Uri.encodeComponent(oldWidget.product.id)}');
      }
      if (widget.product.id.trim().isNotEmpty) {
        WebUrlHelper.pushRoute('/product/${Uri.encodeComponent(widget.product.id)}');
      }
      setState(() {
        _selectedVariant = widget.product.defaultVariant;
        _selectedImageIndex = 0;
        _isDescriptionExpanded = false;
        _initReviews();
      });
    } else if (oldWidget.product.defaultVariant.id != widget.product.defaultVariant.id &&
        _selectedVariant.id == oldWidget.product.defaultVariant.id) {
      setState(() {
        _selectedVariant = widget.product.defaultVariant;
      });
    }
  }

  void _initReviews() {
    _reviews = [];
  }

  @override
  void dispose() {
    if (widget.product.id.trim().isNotEmpty) {
      WebUrlHelper.popRoute('/product/${Uri.encodeComponent(widget.product.id)}');
    }
    ProductController.instance.removeListener(_onCatalogUpdated);
    _tabsScrollController.dispose();
    _reviewAuthorController.dispose();
    _reviewRoleController.dispose();
    _reviewTitleController.dispose();
    _reviewCommentController.dispose();
    super.dispose();
  }

  void _onVariantSelected(ProductVariant variant) {
    setState(() {
      _selectedVariant = variant;
    });
  }

  bool _isProductCurrentlyAvailable([ProductBloc? productBloc]) {
    final bloc = productBloc ?? context.read<ProductBloc?>();
    final hasLiveCatalog = ProductController.instance.hasLoadedFromApi ||
        (bloc != null && bloc.state.products.isNotEmpty);
    if (!hasLiveCatalog) return _product.isAvailable;

    final liveProducts = (bloc != null &&
            (bloc.state.products.isNotEmpty || ProductController.instance.hasLoadedFromApi))
        ? bloc.state.products
        : ProductController.instance.products;

    for (final p in liveProducts) {
      if (p.id == _product.id) {
        return p.isAvailable;
      }
    }
    return _product.isAvailable;
  }

  bool _isSelectedVariantAvailable() {
    if (!_isProductCurrentlyAvailable()) return false;
    return _selectedVariant.inStock &&
        (_selectedVariant.stock == null || _selectedVariant.stock! > 0);
  }

  void _onAddToCart() {
    if (!_isSelectedVariantAvailable()) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This product or selected pack size is currently out of stock.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }
    CartController.instance.addItem(_product, _selectedVariant, 1);
    CartToast.show(
      context,
      message: 'Added 1 x ${_product.title} (${_selectedVariant.label}) to cart!',
      onViewCart: () => _scaffoldKey.currentState?.openEndDrawer(),
    );
  }

  void _onBuyNow() async {
    if (!_isSelectedVariantAvailable()) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This product or selected pack size is currently out of stock.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }
    final qty = CartController.instance.getQuantity(_product.id, _selectedVariant.id);
    final buyQty = qty > 0 ? qty : 1;

    final items = [
      {
        'id': _product.id,
        'variantId': _selectedVariant.id,
        'name': _product.title,
        'variant': _selectedVariant.label,
        'price': _selectedVariant.displayRate,
        'quantity': buyQty,
      }
    ];

    final result = await FastrrCheckoutGateway.instance.openCheckout(
      storeKey: '12910235',
      items: items,
      totalAmount: _selectedVariant.displayRate * buyQty,
    );

    if (result.success) {
      CartController.instance.clear();
      if (mounted) {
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
    } else if (result.errorMessage != null && !result.errorMessage!.contains('dismissed')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.errorMessage!),
            backgroundColor: AppColors.primaryDarkCrimson,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileScreen = screenWidth < 700;

    final productBloc = context.watch<ProductBloc?>();
    final allProducts = productBloc?.state.products.isNotEmpty == true
        ? productBloc!.state.products
        : ProductController.instance.products;
    final matchedLive = allProducts
        .where((p) => p.id == _product.id)
        .firstOrNull;
    _liveProduct = matchedLive ?? widget.product;
    if (_liveProduct.variants.isNotEmpty) {
      final matchingVariant = _liveProduct.variants
          .where((v) => v.id == _selectedVariant.id)
          .firstOrNull;
      _selectedVariant = matchingVariant ?? _liveProduct.defaultVariant;
    } else {
      _selectedVariant = _liveProduct.defaultVariant;
    }
    final isProductAvailable = _isProductCurrentlyAvailable(productBloc);
    final categoryMatches = allProducts
        .where((p) => p.id != _product.id && p.category.toLowerCase() == _product.category.toLowerCase())
        .toList();
    final otherProducts = allProducts
        .where((p) => p.id != _product.id && !categoryMatches.contains(p))
        .toList();
    final catKey = (_product.categoryId != null && _product.categoryId!.isNotEmpty)
        ? 'category:${_product.categoryId}'
        : 'pdp:recommended';
    final orderedCategoryMatches = MerchandisingController.instance.applyMerchandising(
      catKey,
      categoryMatches,
      fallbackKey: 'pdp:recommended',
    );
    final similarProducts = ProductItem.sortInStockFirst([...orderedCategoryMatches, ...otherProducts]).take(6).toList();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: MobileNavigationDrawer(
        selectedCategoryId: _product.categoryId ?? 'all',
        onCategorySelected: (_, _) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        onAllProductsSelected: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
      endDrawer: const QuickCartDrawer(),
      bottomNavigationBar: (isMobileScreen && isProductAvailable) ? _buildMobileStickyBottomBar() : null,
      body: Column(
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
                // Top utilities bar
                const TopInfoBar(),

                // Main navigation header
                AnimatedBuilder(
                  animation: CartController.instance,
                  builder: (context, _) {
                    return MainNavHeader(
                      onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                      cartItemCount: CartController.instance.totalCount,
                      onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                      showCartOnMobile: true,
                    );
                  },
                ),

                // Sticky Back & Breadcrumbs bar (never scrolls)
                _buildBreadcrumbBar(context, isMobileScreen),
              ],
            ),
          ),

          // Scrollable Product Detail Content
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: [
            // Main Product Details Section
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobileScreen ? 10 : 24,
                    vertical: isMobileScreen ? 8 : 14,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 960;
                      final isMobile = constraints.maxWidth < 650;

                      if (isDesktop) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left: Image Viewport & Trust Strip
                            Expanded(
                              flex: 5,
                              child: _buildGallerySection(context, isMobile: false),
                            ),
                            const SizedBox(width: 24),
                            // Right: Product Specs, Pack Size Selector, Price, Buy Actions
                            Expanded(
                              flex: 6,
                              child: _buildPurchaseSection(context, isMobile: false),
                            ),
                          ],
                        );
                      }

                      // Mobile / Tablet stacked layout
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildGallerySection(context, isMobile: isMobile),
                          const SizedBox(height: 12),
                          _buildPurchaseSection(context, isMobile: isMobile),
                          const SizedBox(height: 12),
                          _buildDesktopAssurancesCard(isMobile: true),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),

            SizedBox(height: isMobileScreen ? 16 : 22),

            // Tabs: Description & Specifications (Side-by-Side on desktop), Farmer Reviews
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isMobileScreen ? 10 : 24),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return _buildTabsSection(isMobile: constraints.maxWidth < 650);
                    },
                  ),
                ),
              ),
            ),

            // Similar Products Section (only shown when similar products actually exist)
            if (similarProducts.isNotEmpty) ...[
              SizedBox(height: isMobileScreen ? 24 : 32),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1360),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isMobileScreen ? 10 : 24),
                    child: _buildSimilarProductsSection(similarProducts, isMobileScreen),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 48),

            // Integrated Footer with Trust Badges
            const WebFooter(),
          ],
        ),
      ),
    ),
  ],
),
);
}

  /// Sticky Bottom Bar for Mobile Viewports
  Widget _buildMobileStickyBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
        border: const Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 104),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₹${_selectedVariant.displayRate.toInt()}',
                    style: GoogleFonts.mukta(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    _selectedVariant.label,
                    style: GoogleFonts.mukta(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildCartActionButton(isMobile: true, height: 42),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: _onBuyNow,
                  icon: const Icon(Icons.bolt_rounded, size: 16),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: EdgeInsets.zero,
                  ),
                  label: Text(
                    LanguageController.instance.tr('buy_now'),
                    style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumbBar(BuildContext context, bool isMobile) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 24, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: SizedBox(
            width: double.infinity,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.softRose,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.arrow_back_rounded, size: 15, color: AppColors.primaryCrimson),
                            const SizedBox(width: 5),
                            Text(
                              LanguageController.instance.tr('back'),
                              style: GoogleFonts.mukta(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryCrimson,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: Text(
                        LanguageController.instance.tr('nav_home'),
                        style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    TrText(
                      _product.category,
                      style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    TrText(
                      _product.title,
                      style: GoogleFonts.mukta(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGallerySection(BuildContext context, {required bool isMobile}) {
    final discount = _selectedVariant.discountPercent;
    final imageHeight = isMobile ? 250.0 : 370.0;

    // Deduplicate images so that identical URLs / sizes don't create duplicate thumbnails
    final List<String> distinctImages = [];
    final Set<String> seenImageKeys = {};
    for (final raw in _product.imageUrls) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.contains('?') ? trimmed.split('?').first : trimmed;
      if (!seenImageKeys.contains(key)) {
        seenImageKeys.add(key);
        distinctImages.add(trimmed);
      }
    }
    if (distinctImages.isEmpty && _product.imageUrl.trim().isNotEmpty) {
      distinctImages.add(_product.imageUrl.trim());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Display Container with subtle warm spotlight backdrop
        Container(
          width: double.infinity,
          height: imageHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white,
                AppColors.warmBackground.withValues(alpha: 0.45),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 14.0 : 24.0),
                  child: AppProductImage(
                    imageUrl: distinctImages.isNotEmpty &&
                            _selectedImageIndex < distinctImages.length
                        ? distinctImages[_selectedImageIndex]
                        : _product.imageUrl,
                    fallbackUrls: distinctImages,
                    fit: BoxFit.contain,
                    fallbackIcon: Icons.agriculture_rounded,
                    fallbackIconSize: 80,
                  ),
                ),
              ),
              // Discount pill
              if (discount > 0)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryCrimson, AppColors.primaryDarkCrimson],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '$discount% OFF',
                      style: GoogleFonts.mukta(
                        color: Colors.white,
                        fontSize: isMobile ? 10.5 : 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              // Authentic EBS Quality Badge
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified_rounded, size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        'EBS Certified',
                        style: GoogleFonts.mukta(
                          color: Colors.white,
                          fontSize: isMobile ? 10 : 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Wishlist Heart Button
              Positioned(
                bottom: 12,
                right: 12,
                child: AnimatedBuilder(
                  animation: WishlistController.instance,
                  builder: (context, _) {
                    final isLiked = WishlistController.instance.isLiked(_product.id);
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          final added = WishlistController.instance.toggleWishlist(_product);
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.primaryDarkCrimson,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                              content: Row(
                                children: [
                                  Icon(
                                    added ? Icons.favorite_rounded : Icons.heart_broken_rounded,
                                    color: added ? AppColors.primaryCrimson : Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      added ? 'Added to wishlist!' : 'Removed from wishlist',
                                      style: GoogleFonts.mukta(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isLiked
                                  ? AppColors.primaryCrimson.withValues(alpha: 0.3)
                                  : AppColors.border,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 22,
                              color: isLiked ? AppColors.primaryCrimson : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Thumbnail selectors (only show if the product has more than 1 image)
        if (distinctImages.length > 1) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < distinctImages.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedImageIndex = i;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: isMobile ? 60 : 70,
                      height: isMobile ? 60 : 70,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _selectedImageIndex == i ? AppColors.primaryCrimson : AppColors.border,
                          width: _selectedImageIndex == i ? 2.0 : 1.0,
                        ),
                      ),
                      padding: const EdgeInsets.all(5),
                      child: AppProductImage(
                        imageUrl: distinctImages[i],
                        fallbackUrls: distinctImages,
                        fit: BoxFit.contain,
                        fallbackIcon: Icons.image,
                        fallbackIconSize: 24,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // Compact 3-Column Trust Strip (balances desktop gallery with purchase card)
        if (!isMobile) ...[
          const SizedBox(height: 12),
          _buildDesktopAssurancesCard(isMobile: false),
        ],
      ],
    );
  }

  Widget _buildDesktopAssurancesCard({bool isMobile = false}) {
    final items = [
      (
        icon: Icons.biotech_outlined,
        title: 'Lab Tested Potency',
        subtitle: 'Certified pure formulation',
      ),
      (
        icon: Icons.local_shipping_outlined,
        title: 'Safe Agri-Transit',
        subtitle: 'Tamper-evident dispatch',
      ),
      (
        icon: Icons.published_with_changes_rounded,
        title: '7-Day Replacement',
        subtitle: 'Transit damage covered',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 14,
        vertical: isMobile ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 36,
                margin: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 10),
                color: AppColors.border,
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppColors.softRose,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      items[i].icon,
                      size: isMobile ? 15 : 16,
                      color: AppColors.primaryDarkCrimson,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    items[i].title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 10.5 : 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    items[i].subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 9.5 : 10.5,
                      color: AppColors.textSecondary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPurchaseSection(BuildContext context, {required bool isMobile}) {
    final discount = _selectedVariant.discountPercent;
    final savings = _selectedVariant.discountAmount;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Pill & Vendor Tag (Responsive Wrap)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: TrText(
                  _product.category.toUpperCase(),
                  style: GoogleFonts.mukta(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Builder(
                builder: (context) {
                  final rawBrand = (_product.brandName.isNotEmpty
                          ? _product.brandName
                          : _product.vendor)
                      .trim();
                  final lowerBrand = rawBrand.toLowerCase();
                  final brandQuery = (lowerBrand.contains('ebs') ||
                          lowerBrand.contains('essential bio'))
                      ? 'EBS'
                      : (lowerBrand == 'syngenta india ltd'
                          ? 'Syngenta'
                          : rawBrand);
                  return InkWell(
                    onTap: brandQuery.isEmpty
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SearchResultsView(
                                  initialQuery: brandQuery,
                                ),
                              ),
                            );
                          },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmBackground,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.storefront_rounded,
                            size: 13,
                            color: brandQuery.isEmpty
                                ? AppColors.textSecondary
                                : AppColors.primaryDarkCrimson,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: TrText(
                              '${LanguageController.instance.tr('brand')}: $rawBrand',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: brandQuery.isEmpty
                                    ? AppColors.textSecondary
                                    : AppColors.primaryDarkCrimson,
                                decoration: brandQuery.isEmpty
                                    ? TextDecoration.none
                                    : TextDecoration.underline,
                                decorationColor: AppColors.primaryDarkCrimson,
                              ),
                            ),
                          ),
                          if (brandQuery.isNotEmpty) ...[
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 9.5,
                              color: AppColors.primaryDarkCrimson,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Main Product Title
          TrText(
            _product.title,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 16.5 : 19.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 7),

          // Technical Name / Active Formula + Rating Strip (Compact)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              InkWell(
                onTap: _product.technicalName.trim().isEmpty
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TechnicalSearchView(
                              initialQuery: _product.technicalName.trim(),
                            ),
                          ),
                        );
                      },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.softRose,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primaryCrimson.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: TrText(
                          '${LanguageController.instance.tr('active_composition')}: ${_product.technicalName}',
                          style: GoogleFonts.mukta(
                            fontSize: isMobile ? 10.5 : 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryCrimson,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.search_rounded,
                        size: isMobile ? 12.5 : 13.5,
                        color: AppColors.primaryCrimson,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.ratingAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 13.5, color: AppColors.ratingAmber),
                    const SizedBox(width: 3),
                    Text(
                      _averageRating.toStringAsFixed(1),
                      style: GoogleFonts.mukta(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  if (isMobile) {
                    setState(() {
                      _expandedMobileSections.add(1);
                    });
                  } else {
                    setState(() {
                      _activeTabIndex = 1;
                    });
                  }
                },
                borderRadius: BorderRadius.circular(4),
                child: Text(
                  '$_totalReviewsCount Reviews',
                  style: GoogleFonts.mukta(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkCrimson,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Compact Price Hero Strip (Theme-aligned)
          Builder(
            builder: (context) {
              final perUnitText = _formatPerUnitPrice(_selectedVariant);
              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 10 : 14,
                  vertical: isMobile ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text(
                      '₹${_selectedVariant.displayRate.toStringAsFixed(0)}',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 25 : 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.05,
                      ),
                    ),
                    if (_selectedVariant.printedMrp > _selectedVariant.displayRate)
                      Text(
                        '₹${_selectedVariant.printedMrp.toStringAsFixed(0)}',
                        style: GoogleFonts.mukta(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                          height: 1.1,
                        ),
                      ),
                    if (discount > 0 || savings >= 1)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.softRose,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.primaryCrimson.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          discount > 0
                              ? 'Save ₹${savings.toStringAsFixed(0)} ($discount% OFF)'
                              : 'Save ₹${savings.toStringAsFixed(0)}',
                          style: GoogleFonts.mukta(
                            fontSize: isMobile ? 11 : 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryCrimson,
                          ),
                        ),
                      ),
                    if (perUnitText != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          perUnitText,
                          style: GoogleFonts.mukta(
                            fontSize: isMobile ? 11 : 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          // PROMINENT PACK SIZE / VARIANT SELECTOR
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Select Variant',
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 14 : 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${_product.variants.length} pack${_product.variants.length == 1 ? '' : 's'} available',
                style: GoogleFonts.mukta(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Variant Cards Grid (Compact & Theme-Aligned)
          LayoutBuilder(
            builder: (context, constraints) {
              final spacing = isMobile ? 8.0 : 9.0;
              final columns = constraints.maxWidth >= 500 ? 3 : 2;
              final cardWidth = (constraints.maxWidth - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: _product.variants.map((v) {
                  final isSelected = v.id == _selectedVariant.id;
                  final vDiscount = v.discountPercent;

                  return SizedBox(
                    width: cardWidth,
                    child: InkWell(
                      onTap: () => _onVariantSelected(v),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 9 : 11,
                          vertical: isMobile ? 7 : 9,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.softRose.withValues(alpha: 0.45)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? AppColors.primaryCrimson : AppColors.border,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primaryCrimson.withValues(alpha: 0.12),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: isMobile ? 14 : 15,
                                  color: isSelected
                                      ? AppColors.primaryCrimson
                                      : AppColors.borderHover,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    v.label,
                                    maxLines: isMobile ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.mukta(
                                      fontSize: isMobile ? 11.5 : 13,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? AppColors.primaryDarkCrimson
                                          : AppColors.textPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 5,
                              runSpacing: 2,
                              children: [
                                Text(
                                  '₹${v.displayRate.toStringAsFixed(0)}',
                                  style: GoogleFonts.mukta(
                                    fontSize: isMobile ? 13 : 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? AppColors.primaryDarkCrimson
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                if (v.printedMrp > v.displayRate)
                                  Text(
                                    '₹${v.printedMrp.toStringAsFixed(0)}',
                                    style: GoogleFonts.mukta(
                                      fontSize: isMobile ? 10 : 11,
                                      color: AppColors.textMuted,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                if (vDiscount > 0)
                                  Text(
                                    '$vDiscount% off',
                                    style: GoogleFonts.mukta(
                                      fontSize: isMobile ? 9.5 : 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryCrimson,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 12),

          // Stock Status (only shown when Out of Stock) & Purchase Actions
          Builder(
            builder: (context) {
              final isInStock = _isProductCurrentlyAvailable() &&
                  _selectedVariant.inStock &&
                  (_selectedVariant.stock == null || _selectedVariant.stock! > 0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isInStock)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          LanguageController.instance.tr('out_of_stock'),
                          style: GoogleFonts.mukta(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFB91C1C),
                          ),
                        ),
                        const Text('•', style: TextStyle(color: AppColors.textMuted)),
                        Text(
                          'Currently unavailable for orders',
                          style: GoogleFonts.mukta(
                            fontSize: isMobile ? 11.5 : 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  if (!isMobile) ...[
                    if (!isInStock) const SizedBox(height: 16),
                    if (isInStock)
                      Row(
                        children: [
                          Expanded(
                            child: _buildCartActionButton(isMobile: false),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: _onBuyNow,
                                icon: const Icon(Icons.bolt_rounded, size: 20),
                                label: Text(
                                  LanguageController.instance.tr('buy_now'),
                                  style: GoogleFonts.mukta(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.textPrimary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            disabledForegroundColor: const Color(0xFFB91C1C),
                            backgroundColor: const Color(0xFFFEF2F2),
                            side: const BorderSide(color: Color(0xFFFECACA)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            LanguageController.instance.tr('out_of_stock'),
                            style: GoogleFonts.mukta(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),

          const SizedBox(height: 12),

          // Compact Agronomist consultation helpline
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 12,
              vertical: isMobile ? 8 : 9,
            ),
            decoration: BoxDecoration(
              color: AppColors.softRose.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primaryCrimson.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryCrimson,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.support_agent_rounded, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need Agronomy Advisory or Dosage Guidance?',
                        style: GoogleFonts.mukta(
                          fontSize: isMobile ? 11.5 : 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkCrimson,
                        ),
                      ),
                      Text(
                        'Speak with an EBS certified agronomist: ${AppConstants.orderCallNumber}',
                        style: GoogleFonts.mukta(
                          fontSize: isMobile ? 10.5 : 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryCrimson,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartActionButton({required bool isMobile, double? height}) {
    final btnHeight = height ?? (isMobile ? 46.0 : 48.0);

    return AnimatedBuilder(
      animation: CartController.instance,
      builder: (context, _) {
        final cartKey = '${_product.id}_${_selectedVariant.id}';
        final qty = CartController.instance.getQuantity(_product.id, _selectedVariant.id);

        if (qty <= 0) {
          // State 1: "Add to Cart" Button
          return SizedBox(
            height: btnHeight,
            child: OutlinedButton(
              onPressed: _onAddToCart,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryCrimson,
                side: const BorderSide(color: AppColors.primaryCrimson, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isMobile) ...[
                    const Icon(Icons.shopping_cart_outlined, size: 18),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      LanguageController.instance.tr('add_to_cart'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 12 : 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // State 2: Converted into Quantity Stepper [- qty +]
        return Container(
          height: btnHeight,
          decoration: BoxDecoration(
            color: AppColors.primaryCrimson,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryCrimson.withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Decrement / Delete
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                  onTap: () {
                    CartController.instance.decrement(cartKey);
                  },
                  child: SizedBox(
                    width: isMobile ? 32 : 44,
                    height: double.infinity,
                    child: Center(
                      child: Icon(
                        qty == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
                        size: isMobile ? 16 : 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              // Quantity counter
              Expanded(
                child: Center(
                  child: Text(
                    isMobile ? '$qty in cart' : '$qty in cart',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 11.5 : 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              // Increment
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                  onTap: () {
                    CartController.instance.increment(cartKey);
                  },
                  child: SizedBox(
                    width: isMobile ? 32 : 44,
                    height: double.infinity,
                    child: Center(
                      child: Icon(
                        Icons.add_rounded,
                        size: isMobile ? 18 : 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabsSection({required bool isMobile}) {
    if (isMobile) {
      return _buildMobileAccordionSection();
    }
    return _buildDesktopTabsSection();
  }

  /// Mobile Experience: Clean, Native Expandable Accordion Panels
  Widget _buildMobileAccordionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Row(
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
              Expanded(
                child: Text(
                  'Product Information & Guidance',
                  style: GoogleFonts.mukta(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 1. Product Description Accordion Card (Open by default)
        _buildAccordionCard(
          index: 0,
          icon: Icons.description_outlined,
          iconColor: AppColors.primaryCrimson,
          title: 'Product Description',
          content: _buildProductDescriptionAndSpecs(isMobile: true),
        ),

        // 2. FAQs Accordion Card (shown when product description includes FAQs)
        if (_splitDescriptionAndFaq(_product.description?.trim() ?? '').faq.isNotEmpty)
          _buildAccordionCard(
            index: 2,
            icon: Icons.quiz_outlined,
            iconColor: AppColors.primaryCrimson,
            title: 'FAQs',
            subtitle: 'Common grower questions & answers',
            content: _buildFaqSection(
              _splitDescriptionAndFaq(_product.description?.trim() ?? '').faq,
              isMobile: true,
            ),
          ),

        // 3. Farmer Reviews Accordion Card
        _buildAccordionCard(
          index: 1,
          icon: Icons.star_rounded,
          iconColor: AppColors.ratingAmber,
          title: 'Farmer Reviews ($_totalReviewsCount)',
          subtitle: '${_averageRating.toStringAsFixed(1)} ★ verified grower feedback',
          trailingBadge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, size: 12, color: AppColors.ratingAmber),
                const SizedBox(width: 3),
                Text(
                  _averageRating.toStringAsFixed(1),
                  style: GoogleFonts.mukta(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF92400E),
                  ),
                ),
              ],
            ),
          ),
          content: _buildReviewsContent(isMobile: true),
        ),
      ],
    );
  }

  /// Individual Collapsible Accordion Card for Mobile
  Widget _buildAccordionCard({
    required int index,
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailingBadge,
    required Widget content,
  }) {
    final isExpanded = _expandedMobileSections.contains(index);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExpanded ? AppColors.primaryCrimson.withValues(alpha: 0.4) : AppColors.border,
          width: isExpanded ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isExpanded ? 0.04 : 0.015),
            blurRadius: isExpanded ? 8 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedMobileSections.remove(index);
                } else {
                  _expandedMobileSections.add(index);
                }
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isExpanded ? AppColors.softRose : const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 16,
                      color: isExpanded ? AppColors.primaryCrimson : iconColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.mukta(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isExpanded ? AppColors.primaryCrimson : AppColors.textPrimary,
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            style: GoogleFonts.mukta(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (trailingBadge != null) ...[
                    trailingBadge,
                    const SizedBox(width: 8),
                  ],
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Animated Expanded Body
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: content,
                ),
              ],
            ),
            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  /// Desktop Experience: Full Width Segmented Tab Bar
  Widget _buildDesktopTabsSection() {
    final tabItems = [
      (
        label: 'Description & Specifications',
        icon: Icons.article_outlined,
      ),
      (
        label: 'Farmer Reviews ($_totalReviewsCount)',
        icon: Icons.star_rounded,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Desktop Tab Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                for (int i = 0; i < tabItems.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _activeTabIndex = i;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: _activeTabIndex == i ? AppColors.primaryCrimson : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _activeTabIndex == i ? AppColors.primaryCrimson : const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                        boxShadow: _activeTabIndex == i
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
                          Icon(
                            tabItems[i].icon,
                            size: 16,
                            color: _activeTabIndex == i
                                ? Colors.white
                                : (i == 1 ? AppColors.ratingAmber : AppColors.textSecondary),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tabItems[i].label,
                            style: GoogleFonts.mukta(
                              fontSize: 13.5,
                              fontWeight: _activeTabIndex == i ? FontWeight.w700 : FontWeight.w500,
                              color: _activeTabIndex == i ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tab Body
          Padding(
            padding: const EdgeInsets.all(22),
            child: _buildActiveTabContent(isMobile: false),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTabContent({required bool isMobile}) {
    switch (_activeTabIndex) {
      case 0:
        return _buildProductDescriptionAndSpecs(isMobile: isMobile);
      case 1:
      default:
        return _buildReviewsContent(isMobile: isMobile);
    }
  }

  /// Authentic Product Details: Real Description from MongoDB + Verified Specifications Table
  Widget _buildProductDescriptionAndSpecs({required bool isMobile}) {
    final split = _splitDescriptionAndFaq(_product.description?.trim() ?? '');
    final rawDescription = split.description;
    final rawFaq = split.faq;
    final hasFaq = rawFaq.isNotEmpty;
    final effectiveTabIndex = (!hasFaq && _desktopDetailTabIndex == 2) ? 0 : _desktopDetailTabIndex;

    final descriptionSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMobile) ...[
          // Description Header (Desktop only — mobile accordion already shows single heading)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.description_rounded, size: 16, color: AppColors.primaryDarkCrimson),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  LanguageController.instance.tr('description'),
                  style: GoogleFonts.mukta(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Rich Product Description Content
        if (rawDescription.isNotEmpty)
          _buildRichDescription(rawDescription, isMobile: isMobile)
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Text(
              'Authentic product formulation provided by ${_product.vendor}. For technical dosage guidelines, contact EBS Agronomy Helpline at ${AppConstants.orderCallNumber}.',
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 12 : 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
      ],
    );

    final specsSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMobile) ...[
          // Specifications Header (Desktop tab only)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.fact_check_outlined, size: 16, color: Color(0xFF1D4ED8)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Product Specifications & Details',
                  style: GoogleFonts.mukta(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Specifications Table (Authentic product data)
        _buildProductSpecificationsTable(isMobile: isMobile),
      ],
    );

    if (!isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1.5)),
            ),
            child: Row(
              children: [
                _buildDesktopDetailTabButton(
                  index: 0,
                  label: 'Product Description',
                  icon: Icons.description_rounded,
                ),
                const SizedBox(width: 8),
                _buildDesktopDetailTabButton(
                  index: 1,
                  label: 'Specifications & Details',
                  icon: Icons.fact_check_outlined,
                ),
                if (hasFaq) ...[
                  const SizedBox(width: 8),
                  _buildDesktopDetailTabButton(
                    index: 2,
                    label: 'FAQs',
                    icon: Icons.quiz_outlined,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (effectiveTabIndex == 0)
            descriptionSection
          else if (effectiveTabIndex == 1)
            specsSection
          else
            _buildFaqSection(rawFaq, isMobile: isMobile),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        descriptionSection,
        const SizedBox(height: 24),
        const Divider(color: Color(0xFFE5E7EB), height: 1),
        const SizedBox(height: 20),
        specsSection,
      ],
    );
  }

  ({String description, String faq}) _splitDescriptionAndFaq(String raw) {
    if (raw.trim().isEmpty) return (description: '', faq: '');
    final faqHeadingHtml = RegExp(
      r'<(h[1-6]|p|div)(?:\s[^>]*)?>\s*(?:<(?:strong|b|span|u)(?:\s[^>]*)?>\s*)*(?:Frequently\s+Asked\s+Questions(?:\s*\([^)]*\))?|FAQ\x27?s?)(?:\s*[—\-:]\s*[^<]*)?\s*(?:</(?:strong|b|span|u)>\s*)*</\1>',
      caseSensitive: false,
    );
    final htmlMatch = faqHeadingHtml.firstMatch(raw);
    if (htmlMatch != null) {
      return (
        description: raw.substring(0, htmlMatch.start).trim(),
        faq: raw.substring(htmlMatch.end).trim(),
      );
    }
    final faqHeadingPlain = RegExp(
      r'^\s*(?:Frequently\s+Asked\s+Questions(?:\s*\([^)]*\))?|FAQ\x27?s?)(?:\s*[—\-:]\s*.*)?\s*$',
      caseSensitive: false,
      multiLine: true,
    );
    final plainMatch = faqHeadingPlain.firstMatch(raw);
    if (plainMatch != null) {
      return (
        description: raw.substring(0, plainMatch.start).trim(),
        faq: raw.substring(plainMatch.end).trim(),
      );
    }
    return (description: raw.trim(), faq: '');
  }

  Widget _buildFaqSection(String rawFaq, {required bool isMobile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMobile) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.quiz_outlined, size: 16, color: AppColors.primaryDarkCrimson),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Frequently Asked Questions (FAQs)',
                  style: GoogleFonts.mukta(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _buildRichDescription(rawFaq, isMobile: isMobile, collapsible: false),
      ],
    );
  }

  Widget _buildDesktopDetailTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _desktopDetailTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _desktopDetailTabIndex = index),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.softRose : Colors.transparent,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primaryCrimson : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? AppColors.primaryDarkCrimson : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.mukta(
                fontSize: 14.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? AppColors.primaryDarkCrimson : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRichDescription(String rawContent, {required bool isMobile, bool collapsible = true}) {
    final cleaned = _cleanAndDecodeHtml(rawContent);
    final isHtml = cleaned.contains('<') && cleaned.contains('>');
    // Match seller_hub AppHtmlEditor preview typography 1-to-1
    final baseStyle = GoogleFonts.plusJakartaSans(
      fontSize: 14,
      height: 1.5,
      letterSpacing: 0.1,
      color: const Color(0xFF0F172A),
    );

    Map<String, String>? descStyles(dynamic element) {
      switch (element.localName) {
        case 'p':
          final isOnlyBr = element.children.length == 1 && element.children.first.localName == 'br';
          return {
            'margin': isOnlyBr ? '0 0 14px 0' : '0 0 6px 0',
            'line-height': '1.5',
          };
        case 'h1':
          return {
            'margin': '14px 0 6px 0',
            'font-size': '22px',
            'font-weight': '700',
            'line-height': '1.3',
          };
        case 'h2':
          return {
            'margin': '12px 0 6px 0',
            'font-size': '18px',
            'font-weight': '700',
            'line-height': '1.3',
          };
        case 'h3':
          return {
            'margin': '10px 0 4px 0',
            'font-size': '16px',
            'font-weight': '600',
            'line-height': '1.35',
          };
        case 'h4':
          return {
            'margin': '8px 0 4px 0',
            'font-weight': '700',
          };
        case 'ul':
        case 'ol':
          return {
            'margin': '4px 0 6px 0',
            'padding-left': '22px',
            'line-height': '1.5',
          };
        case 'li':
          return {
            'margin': '2px 0',
            'line-height': '1.5',
          };
        case 'blockquote':
          return {
            'margin': '8px 0',
            'padding': '8px 14px',
            'border-left': '3.5px solid #A61E22',
            'background-color': '#F8FAFC',
            'font-style': 'italic',
            'line-height': '1.5',
          };
        case 'pre':
          return {
            'margin': '8px 0',
            'padding': '10px 14px',
            'background-color': '#F1F5F9',
            'border-radius': '6px',
            'font-family': 'monospace',
            'font-size': '13px',
            'line-height': '1.45',
            'white-space': 'pre-wrap',
          };
        case 'code':
          if (element.parent?.localName == 'pre') {
            return {
              'font-family': 'monospace',
              'background-color': 'transparent',
              'padding': '0',
              'margin': '0',
            };
          }
          return {
            'padding': '2px 5px',
            'background-color': '#F1F5F9',
            'border-radius': '4px',
            'font-family': 'monospace',
            'font-size': '12.5px',
          };
        case 'table':
          return {
            'margin': '12px 0',
            'border-collapse': 'collapse',
          };
        case 'th':
          final thInline = (element.attributes['style'] ?? '').toLowerCase();
          final trInline = (element.parent?.attributes['style'] ?? '').toLowerCase();
          final theadInline = (element.parent?.parent?.attributes['style'] ?? '').toLowerCase();
          final hasHeaderBg = thInline.contains('background-color') ||
              thInline.contains('background:') ||
              trInline.contains('background-color') ||
              trInline.contains('background:') ||
              theadInline.contains('background-color') ||
              theadInline.contains('background:');
          return {
            if (!hasHeaderBg) 'background-color': '#F1F5F9',
            'padding': '8px 12px',
            if (!thInline.contains('border')) 'border': '1px solid #CBD5E1',
            'font-weight': '700',
            'font-size': '12px',
            'text-align': 'left',
            'white-space': 'nowrap',
          };
        case 'td':
          final tdInline = (element.attributes['style'] ?? '').toLowerCase();
          return {
            'padding': '8px 12px',
            if (!tdInline.contains('border')) 'border': '1px solid #CBD5E1',
            'font-size': '12.5px',
          };
      }
      return null;
    }

    final Widget descriptionContent = isHtml
        ? HtmlWidget(
            cleaned,
            textStyle: baseStyle,
            factoryBuilder: () => _ProductHtmlWidgetFactory(resolveFontStyle: _resolveHtmlFontStyle),
            customStylesBuilder: descStyles,
            customWidgetBuilder: (element) {
              if (element.localName == 'table') {
                // Strip inline/attribute width: 100% on <table> so wide tables keep readable column widths and scroll horizontally
                var tableHtml = element.outerHtml.replaceAllMapped(
                  RegExp(r'''(<table\b[^>]*\bstyle\s*=\s*["'][^"']*?)\bwidth\s*:\s*100%\s*;?''', caseSensitive: false),
                  (m) => m.group(1) ?? '',
                );
                tableHtml = tableHtml.replaceAll(
                  RegExp(r'''(<table\b[^>]*?)\s+width\s*=\s*["']100%["']''', caseSensitive: false),
                  r'$1',
                );

                final firstRow = element.querySelector('tr');
                final colCount = firstRow?.querySelectorAll('th, td').length ?? 0;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
                    final minTableWidth = colCount >= 2 ? colCount * 135.0 : availableWidth;
                    final targetWidth = math.max(availableWidth, minTableWidth);

                    return Scrollbar(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: targetWidth,
                          child: HtmlWidget(
                            tableHtml,
                            textStyle: baseStyle,
                            factoryBuilder: () => _ProductHtmlWidgetFactory(resolveFontStyle: _resolveHtmlFontStyle),
                            customStylesBuilder: descStyles,
                          ),
                        ),
                      ),
                    );
                  },
                );
              }
              return null;
            },
          )
        : _renderPlainText(_decodePlainTextEntities(cleaned), isMobile: isMobile);

    final Widget activeDescriptionContent = LanguageController.instance.current.code == 'en'
        ? descriptionContent
        : AnimatedBuilder(
            animation: DynamicTranslationService.instance,
            builder: (context, _) {
              final plain = _decodePlainTextEntities(
                cleaned
                    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
                    .replaceAll(
                      RegExp(r'</(p|div|li|h1|h2|h3|h4|tr)>', caseSensitive: false),
                      '\n',
                    )
                    .replaceAll(RegExp(r'<[^>]*>'), '')
                    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
                    .trim(),
              );
              final lines = plain.split('\n').where((l) => l.trim().isNotEmpty).toList();
              final translatedLines = lines
                  .map((l) => DynamicTranslationService.instance.translateSync(l.trim()))
                  .join('\n\n');
              return _renderPlainText(translatedLines, isMobile: isMobile);
            },
          );

    if (!collapsible) {
      return activeDescriptionContent;
    }

    // 3 lines on mobile (~63px at 14px * 1.5 line height), ~4.5 lines on desktop
    final double collapsedHeight = isMobile ? 64.0 : 96.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: _isDescriptionExpanded
                  ? const BoxConstraints()
                  : BoxConstraints(maxHeight: collapsedHeight),
              child: Stack(
                children: [
                  SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: activeDescriptionContent,
                  ),
                  if (!_isDescriptionExpanded)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: isMobile ? 28.0 : 42.0,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () {
            setState(() {
              _isDescriptionExpanded = !_isDescriptionExpanded;
            });
          },
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isDescriptionExpanded ? 'Show Less' : 'Show More',
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 12.5 : 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryCrimson,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _isDescriptionExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.primaryCrimson,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _cleanAndDecodeHtml(String text) {
    var s = text.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    s = s.replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), '');
    // Strip redundant leading "Product Description" headings/paragraphs copied from external pages,
    // since the storefront card/accordion already renders the section heading.
    final leadingHeadingHtml = RegExp(
      r'^\s*(?:<(?:p|div|h[1-6]|strong|b|span)(?:\s[^>]*)?>\s*)*(?:Product\s+Description)\s*:?\s*(?:</(?:p|div|h[1-6]|strong|b|span)>\s*|<br\s*/?>\s*)+',
      caseSensitive: false,
    );
    while (leadingHeadingHtml.hasMatch(s)) {
      s = s.replaceFirst(leadingHeadingHtml, '');
    }
    s = s.replaceFirst(
      RegExp(r'^(?:\s*Product\s+Description\s*:?\s*(?:\r?\n|$))+', caseSensitive: false),
      '',
    );
    return s.trim();
  }

  String _decodePlainTextEntities(String text) {
    return text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&bull;', '•')
        .replaceAll('&deg;', '°');
  }

  TextStyle _resolveHtmlFontStyle(String fontName, {TextStyle? textStyle}) {
    final clean = fontName
        .replaceAll('"', '')
        .replaceAll("'", '')
        .replaceAll(RegExp(r'\s*\([^)]*\)'), '')
        .replaceAll(RegExp(r'_\w+$'), '')
        .trim();

    if (clean.isEmpty || clean.toLowerCase() == 'clear' || clean.toLowerCase() == 'default') {
      return textStyle ?? const TextStyle();
    }

    switch (clean.toLowerCase()) {
      case 'poppins':
        return GoogleFonts.poppins(textStyle: textStyle);
      case 'montserrat':
        return GoogleFonts.montserrat(textStyle: textStyle);
      case 'open sans':
        return GoogleFonts.openSans(textStyle: textStyle);
      case 'lato':
        return GoogleFonts.lato(textStyle: textStyle);
      case 'inter':
        return GoogleFonts.inter(textStyle: textStyle);
      case 'merriweather':
      case 'georgia':
      case 'serif':
        return GoogleFonts.merriweather(textStyle: textStyle);
      case 'lora':
        return GoogleFonts.lora(textStyle: textStyle);
      case 'playfair display':
        return GoogleFonts.playfairDisplay(textStyle: textStyle);
      case 'pt serif':
      case 'times new roman':
      case 'times':
      case 'tinos':
        return GoogleFonts.ptSerif(textStyle: textStyle);
      case 'courier prime':
      case 'courier new':
      case 'courier':
      case 'monospace':
        return GoogleFonts.courierPrime(textStyle: textStyle);
      case 'inconsolata':
        return GoogleFonts.inconsolata(textStyle: textStyle);
      case 'oswald':
        return GoogleFonts.oswald(textStyle: textStyle);
      case 'caveat':
        return GoogleFonts.caveat(textStyle: textStyle);
      case 'roboto':
      case 'arial':
      case 'sans-serif':
        return GoogleFonts.roboto(textStyle: textStyle);
      default:
        try {
          return GoogleFonts.getFont(clean, textStyle: textStyle);
        } catch (_) {
          return textStyle != null
              ? textStyle.copyWith(fontFamily: clean)
              : TextStyle(fontFamily: clean);
        }
    }
  }

  Widget _renderPlainText(String text, {required bool isMobile}) {
    final lines = text.split('\n');
    final List<Widget> widgets = [];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('•') || line.startsWith('-') || line.startsWith('*')) {
        final cleanText = line.replaceFirst(RegExp(r'^[•\-\*]\s*'), '');
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primaryCrimson),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cleanText,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 12 : 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (line.endsWith(':') && line.length < 60) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              line,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 13.5 : 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        );
      } else {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              line,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 12.5 : 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  // ignore: unused_element
  Widget _renderHtmlBlocks(String html, {required bool isMobile}) {
    final List<Widget> widgets = [];
    final blockRegex = RegExp(
      r'<(table|h[1-6]|[uo]l|p|div)[^>]*>([\s\S]*?)</\1>|<br\s*/?>',
      caseSensitive: false,
    );

    int lastEnd = 0;
    final matches = blockRegex.allMatches(html).toList();

    void addTrailingText(String text) {
      final stripped = text.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      if (stripped.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              stripped,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 12.5 : 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        );
      }
    }

    if (matches.isEmpty) {
      return _renderPlainText(
        html.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n'),
        isMobile: isMobile,
      );
    }

    for (final match in matches) {
      if (match.start > lastEnd) {
        addTrailingText(html.substring(lastEnd, match.start));
      }
      lastEnd = match.end;

      final matchedFull = match.group(0)!;
      if (matchedFull.toLowerCase().startsWith('<br')) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }

      final tag = match.group(1)!.toLowerCase();
      final inner = match.group(2) ?? '';

      if (tag.startsWith('h')) {
        final headingText = inner.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        if (headingText.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(
                headingText,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 14 : 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          );
        }
      } else if (tag == 'ul' || tag == 'ol') {
        final liRegex = RegExp(r'<li[^>]*>([\s\S]*?)</li>', caseSensitive: false);
        final liMatches = liRegex.allMatches(inner).toList();
        if (liMatches.isNotEmpty) {
          for (int idx = 0; idx < liMatches.length; idx++) {
            final liContent = liMatches[idx].group(1) ?? '';
            final cleanLi = liContent.replaceAll(RegExp(r'<[^>]*>'), '').trim();
            if (cleanLi.isNotEmpty) {
              widgets.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: tag == 'ol'
                            ? Text(
                                '${idx + 1}.',
                                style: GoogleFonts.mukta(
                                  fontSize: isMobile ? 11.5 : 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryCrimson,
                                ),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primaryCrimson),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildInlineRichText(liContent, isMobile: isMobile),
                      ),
                    ],
                  ),
                ),
              );
            }
          }
        }
      } else if (tag == 'table') {
        final tableWidget = _renderHtmlTable(inner, isMobile: isMobile);
        if (tableWidget != null) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: tableWidget,
            ),
          );
        }
      } else {
        // p or div
        final stripped = inner.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        if (stripped.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildInlineRichText(inner, isMobile: isMobile),
            ),
          );
        }
      }
    }

    if (lastEnd < html.length) {
      addTrailingText(html.substring(lastEnd));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget? _renderHtmlTable(String tableInnerHtml, {required bool isMobile}) {
    final trRegex = RegExp(r'<tr[^>]*>([\s\S]*?)</tr>', caseSensitive: false);
    final trMatches = trRegex.allMatches(tableInnerHtml).toList();
    if (trMatches.isEmpty) return null;

    final List<TableRow> tableRows = [];
    for (final trMatch in trMatches) {
      final rowHtml = trMatch.group(1) ?? '';
      final cellRegex = RegExp(r'<(th|td)[^>]*>([\s\S]*?)</\1>', caseSensitive: false);
      final cellMatches = cellRegex.allMatches(rowHtml).toList();
      if (cellMatches.isEmpty) continue;

      final List<Widget> cells = [];
      for (final cellMatch in cellMatches) {
        final isTh = cellMatch.group(1)!.toLowerCase() == 'th';
        final cellContent = (cellMatch.group(2) ?? '').replaceAll(RegExp(r'<[^>]*>'), '').trim();

        cells.add(
          Container(
            color: isTh ? const Color(0xFFF1F5F9) : Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 8 : 12,
              vertical: isMobile ? 6 : 9,
            ),
            child: Text(
              cellContent,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 11 : 12.5,
                fontWeight: isTh ? FontWeight.w700 : FontWeight.w400,
                color: isTh ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ),
        );
      }
      tableRows.add(TableRow(children: cells));
    }

    if (tableRows.isEmpty) return null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        border: TableBorder.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
          borderRadius: BorderRadius.circular(6),
        ),
        defaultColumnWidth: const IntrinsicColumnWidth(),
        children: tableRows,
      ),
    );
  }

  Widget _buildInlineRichText(String htmlFragment, {required bool isMobile}) {
    final inlineRegex = RegExp(r'<(b|strong|i|em)>([\s\S]*?)</\1>', caseSensitive: false);
    final matches = inlineRegex.allMatches(htmlFragment).toList();

    if (matches.isEmpty) {
      final cleanText = htmlFragment.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      return Text(
        cleanText,
        style: GoogleFonts.mukta(
          fontSize: isMobile ? 12.5 : 13.5,
          color: AppColors.textSecondary,
          height: 1.5,
        ),
      );
    }

    final List<InlineSpan> spans = [];
    int last = 0;
    for (final m in matches) {
      if (m.start > last) {
        final textBefore = htmlFragment.substring(last, m.start).replaceAll(RegExp(r'<[^>]*>'), '');
        if (textBefore.isNotEmpty) {
          spans.add(
            TextSpan(
              text: textBefore,
              style: GoogleFonts.mukta(
                fontSize: isMobile ? 12.5 : 13.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          );
        }
      }
      last = m.end;
      final tag = m.group(1)!.toLowerCase();
      final inner = (m.group(2) ?? '').replaceAll(RegExp(r'<[^>]*>'), '');
      final isBold = tag == 'b' || tag == 'strong';
      spans.add(
        TextSpan(
          text: inner,
          style: GoogleFonts.mukta(
            fontSize: isMobile ? 12.5 : 13.5,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            fontStyle: !isBold ? FontStyle.italic : FontStyle.normal,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            height: 1.5,
          ),
        ),
      );
    }

    if (last < htmlFragment.length) {
      final trailing = htmlFragment.substring(last).replaceAll(RegExp(r'<[^>]*>'), '');
      if (trailing.isNotEmpty) {
        spans.add(
          TextSpan(
            text: trailing,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 12.5 : 13.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        );
      }
    }

    return Text.rich(
      TextSpan(children: spans),
    );
  }

  Widget _buildProductSpecificationsTable({required bool isMobile}) {
    final specs = <MapEntry<String, String>>[];

    specs.add(MapEntry('Product Name', _product.title));
    if (_product.technicalName.isNotEmpty &&
        _product.technicalName != _product.title) {
      specs.add(MapEntry('Active Ingredient / Formula', _product.technicalName));
    }
    final displayBrand = _product.brandName.isNotEmpty
        ? _product.brandName
        : _product.vendor;
    if (displayBrand.isNotEmpty) {
      specs.add(MapEntry('Brand / Manufacturer', displayBrand));
    }
    if (_product.category.isNotEmpty) {
      specs.add(MapEntry('Category', _product.category));
    }
    if (_product.sku != null && _product.sku!.trim().isNotEmpty) {
      specs.add(MapEntry('SKU Code', _product.sku!.trim()));
    }
    if (_product.hsnCode != null && _product.hsnCode!.trim().isNotEmpty) {
      specs.add(MapEntry('HSN Code', _product.hsnCode!.trim()));
    }
    if (_product.variants.isNotEmpty) {
      final packSizes = _product.variants.map((v) => v.label).join(', ');
      specs.add(MapEntry('Available Pack Sizes', packSizes));
    } else if (_product.packSize.isNotEmpty) {
      specs.add(MapEntry('Pack Size', _product.packSize));
    }
    if (_product.productWeight != null && _product.productWeight! > 0) {
      final unit = _product.productWeightUnit ?? 'kg';
      specs.add(MapEntry('Net Weight', '${_product.productWeight} $unit'));
    }
    if (_product.refundPolicy != null && _product.refundPolicy!.trim().isNotEmpty) {
      specs.add(MapEntry('Return & Replacement Policy', _product.refundPolicy!.trim()));
    } else {
      specs.add(const MapEntry('Return & Replacement Policy', 'Standard 7-day replacement for damaged or incorrect deliveries'));
    }
    specs.add(const MapEntry('Authenticity Guarantee', '100% Genuine Lab Tested Agri-Input'));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < specs.length; i++)
            Container(
              color: i.isEven ? const Color(0xFFF8FAFC) : Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 12 : 16,
                vertical: isMobile ? 9 : 11,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: isMobile ? 130 : 220,
                    child: Text(
                      specs[i].key,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 11.5 : 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      specs[i].value,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 11.5 : 12.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Full-featured Reviews Section with Interactive "Add Review" form, Multi-Image, and Video Uploads
  Widget _buildReviewsContent({required bool isMobile}) {
    final mediaReviews = _reviews.where((r) => r.imageUrls.isNotEmpty || r.videoName != null).toList();
    final fiveStarReviews = _reviews.where((r) => r.rating == 5).toList();

    List<FarmerReviewItem> displayedReviews = _reviews;
    if (_selectedReviewFilter == 'media') {
      displayedReviews = mediaReviews;
    } else if (_selectedReviewFilter == '5star') {
      displayedReviews = fiveStarReviews;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Rating Header & "Write a Review" Action Bar
        Container(
          padding: EdgeInsets.all(isMobile ? 14 : 18),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  // Score & Stars
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _averageRating.toStringAsFixed(1),
                        style: GoogleFonts.mukta(
                          fontSize: isMobile ? 26 : 32,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < 5; i++)
                                  const Icon(Icons.star_rounded, size: 18, color: AppColors.ratingAmber),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _totalReviewsCount > 0
                                  ? 'Based on $_totalReviewsCount verified farmer reviews'
                                  : 'No customer reviews yet • Be the first to review',
                              style: GoogleFonts.mukta(
                                fontSize: isMobile ? 11 : 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // "Write a Review" Action Button
                  ElevatedButton.icon(
                    onPressed: _toggleReviewForm,
                    icon: Icon(
                      _isWritingReview ? Icons.close_rounded : Icons.rate_review_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _isWritingReview ? 'Close Form' : 'Write a Review',
                      style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isWritingReview ? const Color(0xFF64748B) : AppColors.primaryCrimson,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              // Verified Feedback guarantee note
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.verified_rounded, size: 14, color: AppColors.primaryCrimson),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '100% Authenticated field purchases by Indian farmers & agronomists',
                      style: GoogleFonts.mukta(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkCrimson,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Interactive "Add Review" Form (Animated Expansion)
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity, height: 0),
          secondChild: _buildAddReviewForm(isMobile),
          crossFadeState: _isWritingReview ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 250),
        ),

        if (_isWritingReview) const SizedBox(height: 16),

        // 3. Review Filter Chips Bar
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildReviewFilterChip(
              id: 'all',
              label: 'All Reviews ($_totalReviewsCount)',
              icon: Icons.reviews_outlined,
            ),
            _buildReviewFilterChip(
              id: 'media',
              label: 'With Photos & Videos (${mediaReviews.length})',
              icon: Icons.photo_library_outlined,
            ),
            _buildReviewFilterChip(
              id: '5star',
              label: '5 Star (${fiveStarReviews.length})',
              icon: Icons.star_rounded,
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 4. Reviews List
        if (displayedReviews.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(Icons.rate_review_outlined, size: 40, color: AppColors.textMuted),
                const SizedBox(height: 10),
                Text(
                  'No reviews matching this filter.',
                  style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Be the first to share your field experience!',
                  style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else
          for (int i = 0; i < displayedReviews.length; i++) ...[
            if (i > 0) const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
            _buildFarmerReviewCard(displayedReviews[i], isMobile),
          ],
      ],
    );
  }

  /// Toggle and Reset Review Form Handlers
  void _toggleReviewForm() {
    setState(() {
      _isWritingReview = !_isWritingReview;
      _formValidationError = null;
    });
  }

  void _resetReviewForm() {
    _reviewAuthorController.clear();
    _reviewRoleController.clear();
    _reviewTitleController.clear();
    _reviewCommentController.clear();
    _newReviewImages.clear();
    _newReviewVideo = null;
    _newReviewRating = 5;
    _newReviewCrop = 'Cotton';
    _formValidationError = null;
  }

  /// Review Filter Chip Builder
  Widget _buildReviewFilterChip({
    required String id,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedReviewFilter == id;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedReviewFilter = id;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.softRose : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryCrimson : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.primaryDarkCrimson : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.mukta(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primaryDarkCrimson : AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The Full "Add Review" Form Widget
  Widget _buildAddReviewForm(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryCrimson.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryCrimson.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.rate_review_rounded, color: AppColors.primaryCrimson, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Share Your Field Experience',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Provide crop details, dosage, results, photos, and video demonstration',
                      style: GoogleFonts.mukta(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),

          // Error validation alert
          if (_formValidationError != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF87171)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.primaryCrimson, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _formValidationError!,
                      style: GoogleFonts.mukta(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Section 1: Rating Selection
          Text(
            'Overall Rating *',
            style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              for (int i = 1; i <= 5; i++)
                InkWell(
                  onTap: () {
                    setState(() {
                      _newReviewRating = i;
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(3.0),
                    child: Icon(
                      Icons.star_rounded,
                      size: isMobile ? 32 : 36,
                      color: i <= _newReviewRating ? AppColors.ratingAmber : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _getRatingLabel(_newReviewRating),
                  style: GoogleFonts.mukta(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Section 2: Reviewer Name & Location
          if (isMobile) ...[
            _buildTextField(
              controller: _reviewAuthorController,
              label: 'Your Name *',
              hint: 'e.g. Ramesh Patil',
              icon: Icons.person_outline_rounded,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _reviewRoleController,
              label: 'Location / Occupation',
              hint: 'e.g. Cotton Grower, Jalna (MH)',
              icon: Icons.location_on_outlined,
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _reviewAuthorController,
                    label: 'Your Name *',
                    hint: 'e.g. Ramesh Patil',
                    icon: Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildTextField(
                    controller: _reviewRoleController,
                    label: 'Location / Occupation',
                    hint: 'e.g. Cotton Grower, Jalna (MH)',
                    icon: Icons.location_on_outlined,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // Section 3: Target Crop Selector
          Text(
            'Target Crop Treated:',
            style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final crop in ['Cotton', 'Chilli', 'Paddy', 'Sugarcane', 'Soybean', 'Tomato', 'Pomegranate', 'Other'])
                ChoiceChip(
                  label: Text(crop),
                  selected: _newReviewCrop == crop,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _newReviewCrop = crop;
                      });
                    }
                  },
                  labelStyle: GoogleFonts.mukta(
                    fontSize: 11,
                    fontWeight: _newReviewCrop == crop ? FontWeight.w700 : FontWeight.w500,
                    color: _newReviewCrop == crop ? Colors.white : AppColors.textPrimary,
                  ),
                  selectedColor: AppColors.primaryCrimson,
                  backgroundColor: const Color(0xFFF1F5F9),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  showCheckmark: false,
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Section 4: Title & Detailed Review
          _buildTextField(
            controller: _reviewTitleController,
            label: 'Review Headline *',
            hint: 'e.g. Outstanding pest knockdown within 48 hours',
            icon: Icons.title_rounded,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _reviewCommentController,
            label: 'Detailed Crop Experience *',
            hint: 'Mention pest/disease attack severity, dosage per pump/acre, knockdown time, crop safety, and yield response...',
            icon: Icons.description_outlined,
            maxLines: 4,
          ),

          const SizedBox(height: 16),

          // Section 5: Multiple Images Upload
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.photo_camera_rounded, size: 16, color: AppColors.primaryCrimson),
                  const SizedBox(width: 6),
                  Text(
                    'Upload Field Photos',
                    style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_newReviewImages.length} / 5 photos',
                  style: GoogleFonts.mukta(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.primaryDarkCrimson),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Photos Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Render already attached photos
                for (int i = 0; i < _newReviewImages.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        InkWell(
                          onTap: () => _showImageZoomDialog(context, _newReviewImages[i], 'Attached Field Photo #${i + 1}'),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.primaryCrimson, width: 1.5),
                              color: const Color(0xFFF8FAFC),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.network(
                              _newReviewImages[i],
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_rounded, size: 28, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                        // Delete Button
                        Positioned(
                          top: -6,
                          right: -6,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _newReviewImages.removeAt(i);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryCrimson,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // "+ Add Photo" button if less than 5
                if (_newReviewImages.length < 5) ...[
                  InkWell(
                    onTap: () => _openPhotoPickerDialog(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 80,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_a_photo_outlined, size: 22, color: AppColors.primaryCrimson),
                          const SizedBox(height: 4),
                          Text(
                            '+ Add Photo',
                            style: GoogleFonts.mukta(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primaryCrimson),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Section 6: Video Upload
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_rounded, size: 16, color: AppColors.primaryCrimson),
                  const SizedBox(width: 6),
                  Text(
                    'Upload Field Video Demonstration',
                    style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Text(
                'MP4 (max 50MB)',
                style: GoogleFonts.mukta(fontSize: 10.5, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_newReviewVideo == null) ...[
            InkWell(
              onTap: () => _openVideoPickerDialog(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.video_call_rounded, color: AppColors.primaryCrimson, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '+ Attach Crop Spray or Trial Video',
                            style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          ),
                          Text(
                            'Click to select recorded field demonstration or efficacy result video',
                            style: GoogleFonts.mukta(fontSize: 10.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.upload_file_rounded, color: AppColors.textSecondary, size: 20),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Attached Video Card
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => _showVideoPlayerDialog(
                      context,
                      _newReviewVideo!['name']!,
                      _newReviewVideo!['duration']!,
                      _newReviewVideo!['thumb'],
                      _reviewAuthorController.text.trim().isEmpty ? 'Your Video' : _reviewAuthorController.text.trim(),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            _newReviewVideo!['thumb']!,
                            width: 60,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 60,
                              height: 48,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 13, color: AppColors.primaryCrimson),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _newReviewVideo!['name']!,
                                style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_newReviewVideo!['duration']} • ${_newReviewVideo!['size']} • Tap preview',
                          style: GoogleFonts.mukta(fontSize: 10.5, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _newReviewVideo = null;
                      });
                    },
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.primaryCrimson, size: 20),
                    tooltip: 'Remove video',
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Section 7: Form Submission Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _resetReviewForm();
                    _isWritingReview = false;
                  });
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _submitReview,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: Text(
                  'Submit Verified Review',
                  style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryCrimson,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Helper to build standardized text input fields
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
            prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  String _getRatingLabel(int rating) {
    switch (rating) {
      case 5:
        return '⭐ 5 - Excellent (Highly Recommended)';
      case 4:
        return '⭐ 4 - Very Good Result';
      case 3:
        return '⭐ 3 - Good / Satisfactory';
      case 2:
        return '⭐ 2 - Below Expectations';
      case 1:
      default:
        return '⭐ 1 - Unsatisfactory';
    }
  }

  /// Action: Submit Review handler
  void _submitReview() {
    final author = _reviewAuthorController.text.trim();
    final comment = _reviewCommentController.text.trim();
    final title = _reviewTitleController.text.trim();
    final role = _reviewRoleController.text.trim();

    if (author.isEmpty) {
      setState(() {
        _formValidationError = 'Please enter your name or farm name.';
      });
      return;
    }

    if (comment.isEmpty || comment.length < 8) {
      setState(() {
        _formValidationError = 'Please provide detailed field feedback (minimum 8 characters).';
      });
      return;
    }

    final newReview = FarmerReviewItem(
      id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
      authorName: author,
      authorRole: role.isEmpty ? 'Farmer, Verified Buyer' : role,
      rating: _newReviewRating,
      title: title.isEmpty ? 'Farmer Review' : title,
      comment: comment,
      date: 'Just now',
      isVerified: true,
      cropType: _newReviewCrop,
      imageUrls: List.from(_newReviewImages),
      videoName: _newReviewVideo?['name'],
      videoDuration: _newReviewVideo?['duration'],
      videoSize: _newReviewVideo?['size'],
      videoThumbnailUrl: _newReviewVideo?['thumb'],
    );

    setState(() {
      _reviews.insert(0, newReview);
      _resetReviewForm();
      _isWritingReview = false;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Thank you $author! Your verified review and media have been published.',
                style: GoogleFonts.mukta(color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryDarkCrimson,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Dialog to Pick Field Photos (Presets or Custom URL)
  void _openPhotoPickerDialog(BuildContext context) {
    final samplePhotos = [
      (
        title: 'Treated Plot Crop Recovery',
        url: 'https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=600&auto=format&fit=crop&q=80',
      ),
      (
        title: 'Foliar Knockdown & Clean Leaves',
        url: 'https://images.unsplash.com/photo-1592982537447-7440770cbfc9?w=600&auto=format&fit=crop&q=80',
      ),
      (
        title: 'Agronomist Field Inspection',
        url: 'https://images.unsplash.com/photo-1625246333195-78d9c38ad449?w=600&auto=format&fit=crop&q=80',
      ),
      (
        title: 'Package Authenticity & Seal Check',
        url: _product.imageUrl,
      ),
    ];

    final customUrlController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.softRose,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.add_photo_alternate_rounded, color: AppColors.primaryCrimson, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Attach Field Photos',
                    style: GoogleFonts.mukta(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select representative crop photos to attach to your review:',
                        style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      for (final photo in samplePhotos) ...[
                        InkWell(
                          onTap: () {
                            if (_newReviewImages.length < 5 && !_newReviewImages.contains(photo.url)) {
                              setState(() {
                                _newReviewImages.add(photo.url);
                              });
                              Navigator.pop(ctx);
                            }
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _newReviewImages.contains(photo.url)
                                  ? AppColors.softRose.withValues(alpha: 0.3)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _newReviewImages.contains(photo.url)
                                    ? AppColors.primaryCrimson
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    photo.url,
                                    width: 46,
                                    height: 46,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_rounded, size: 28),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    photo.title,
                                    style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (_newReviewImages.contains(photo.url))
                                  const Icon(Icons.check_circle_rounded, color: AppColors.primaryCrimson, size: 20)
                                else
                                  const Icon(Icons.add_circle_outline_rounded, color: AppColors.textMuted, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        'Or Custom Photo Link:',
                        style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: customUrlController,
                              style: GoogleFonts.mukta(fontSize: 12),
                              decoration: InputDecoration(
                                hintText: 'https://...',
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final text = customUrlController.text.trim();
                              if (text.isNotEmpty && _newReviewImages.length < 5) {
                                setState(() {
                                  _newReviewImages.add(text);
                                });
                                Navigator.pop(ctx);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryCrimson,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text('Attach', style: GoogleFonts.mukta(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Close', style: GoogleFonts.mukta(color: AppColors.textSecondary)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Dialog to Pick Field Video Demonstration
  void _openVideoPickerDialog(BuildContext context) {
    final sampleVideos = [
      (
        title: 'Crop Spray Trial Demonstration',
        duration: '0:45 min',
        size: '16.8 MB',
        thumb: 'https://images.unsplash.com/photo-1592982537447-7440770cbfc9?w=600&auto=format&fit=crop&q=80',
        file: '${_product.title.split(' ').first.toLowerCase()}_field_demonstration.mp4',
      ),
      (
        title: 'Tank-Mix & Foliar Application Trial',
        duration: '1:12 min',
        size: '22.4 MB',
        thumb: 'https://images.unsplash.com/photo-1625246333195-78d9c38ad449?w=600&auto=format&fit=crop&q=80',
        file: '${_product.title.split(' ').first.toLowerCase()}_tankmix_trial.mp4',
      ),
      (
        title: 'Pre & Post Knockdown Trial Results',
        duration: '0:35 min',
        size: '12.1 MB',
        thumb: 'https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=600&auto=format&fit=crop&q=80',
        file: '${_product.title.split(' ').first.toLowerCase()}_efficacy_trial.mp4',
      ),
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.videocam_rounded, color: AppColors.primaryCrimson, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Upload Field Demonstration Video',
                style: GoogleFonts.mukta(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select a field video clip recording crop trial or application results:',
                  style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                for (final vid in sampleVideos) ...[
                  InkWell(
                    onTap: () {
                      setState(() {
                        _newReviewVideo = {
                          'name': vid.file,
                          'duration': vid.duration,
                          'size': vid.size,
                          'thumb': vid.thumb,
                        };
                      });
                      Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  vid.thumb,
                                  width: 52,
                                  height: 42,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    width: 52,
                                    height: 42,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              const CircleAvatar(
                                radius: 11,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  vid.title,
                                  style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${vid.file} • ${vid.duration} (${vid.size})',
                                  style: GoogleFonts.mukta(fontSize: 10.5, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: GoogleFonts.mukta(color: AppColors.textSecondary)),
            ),
          ],
        );
      },
    );
  }

  /// Fullscreen / Large Photo Zoom Modal
  void _showImageZoomDialog(BuildContext context, String imageUrl, String caption) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Modal Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.camera_alt_outlined, size: 16, color: AppColors.primaryCrimson),
                            const SizedBox(width: 6),
                            Text(
                              caption,
                              style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
                  Flexible(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Icon(Icons.broken_image_rounded, size: 60, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Interactive Video Demonstration Player Modal
  void _showVideoPlayerDialog(
    BuildContext context,
    String videoName,
    String duration,
    String? thumbUrl,
    String author,
  ) {
    bool isPlaying = true;
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setVideoState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.5),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Video Header
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.play_circle_filled_rounded, color: AppColors.primaryCrimson, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  videoName,
                                  style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                            ),
                          ],
                        ),
                      ),

                      // Video Viewport Simulator
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (thumbUrl != null)
                              Image.network(
                                thumbUrl,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
                              )
                            else
                              Container(color: Colors.black),

                            // Overlay gradient
                            Container(
                              color: Colors.black.withValues(alpha: 0.35),
                            ),

                            // Centered Play/Pause Button
                            InkWell(
                              onTap: () {
                                setVideoState(() {
                                  isPlaying = !isPlaying;
                                });
                              },
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor: AppColors.primaryCrimson.withValues(alpha: 0.9),
                                child: Icon(
                                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                            ),

                            // Bottom Controls Strip
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                color: Colors.black.withValues(alpha: 0.75),
                                child: Row(
                                  children: [
                                    Icon(
                                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '0:18 / $duration',
                                      style: GoogleFonts.mukta(fontSize: 10.5, color: Colors.white),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: const LinearProgressIndicator(
                                          value: 0.42,
                                          backgroundColor: Colors.white24,
                                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryCrimson),
                                          minHeight: 4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(Icons.volume_up_rounded, color: Colors.white, size: 16),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 18),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Caption & Agri Context
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user_rounded, color: AppColors.primaryCrimson, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Field trial demonstration recorded by $author • Verified EBS Batch Purchase',
                                style: GoogleFonts.mukta(fontSize: 11, color: const Color(0xFFCBD5E1)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Single Review Card in the Reviews List
  Widget _buildFarmerReviewCard(FarmerReviewItem item, bool isMobile) {
    // Generate Initials
    final initials = item.authorName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Initials Avatar
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.softRose,
                child: Text(
                  initials.isEmpty ? 'F' : initials,
                  style: GoogleFonts.mukta(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkCrimson,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Author & Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.authorName,
                                style: GoogleFonts.mukta(
                                  fontSize: isMobile ? 12.5 : 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                item.authorRole,
                                style: GoogleFonts.mukta(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Rating Stars & Date
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < item.rating; i++)
                                  const Icon(Icons.star_rounded, size: 14, color: AppColors.ratingAmber),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.date,
                              style: GoogleFonts.mukta(fontSize: 10, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (item.isVerified)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.softRose,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.verified_rounded, size: 11, color: AppColors.primaryDarkCrimson),
                                const SizedBox(width: 3),
                                Text(
                                  'Verified Buyer',
                                  style: GoogleFonts.mukta(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDarkCrimson,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (item.cropType != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '🌾 ${item.cropType}',
                              style: GoogleFonts.mukta(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Review Title
          Text(
            item.title,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 12.5 : 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 4),

          // Review Comment Text
          Text(
            item.comment,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 11.5 : 12.5,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),

          // Photos Gallery (if any)
          if (item.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Field Photos (${item.imageUrls.length}):',
              style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < item.imageUrls.length; i++) ...[
                    InkWell(
                      onTap: () => _showImageZoomDialog(
                        context,
                        item.imageUrls[i],
                        '${item.authorName} - Photo #${i + 1}',
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          item.imageUrls[i],
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_rounded, size: 24, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Attached Video Tile (if any)
          if (item.videoName != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => _showVideoPlayerDialog(
                context,
                item.videoName!,
                item.videoDuration ?? '0:45 min',
                item.videoThumbnailUrl,
                item.authorName,
              ),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: item.videoThumbnailUrl != null
                              ? Image.network(
                                  item.videoThumbnailUrl!,
                                  width: 48,
                                  height: 38,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(width: 48, height: 38, color: Colors.black87),
                                )
                              : Container(width: 48, height: 38, color: Colors.black87),
                        ),
                        const CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.videocam_rounded, size: 14, color: AppColors.primaryCrimson),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  item.videoName!,
                                  style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${item.videoDuration ?? "0:45 min"} • Verified field demonstration video',
                            style: GoogleFonts.mukta(fontSize: 10, color: AppColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.play_circle_outline_rounded, color: AppColors.primaryCrimson, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSimilarProductsSection(List<ProductItem> similarProducts, bool isMobile) {
    if (similarProducts.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Professional Section Header
        Container(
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4,
                height: isMobile ? 28 : 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryCrimson,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Similar Products',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 18 : 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'More in ${_product.category}',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 12.5 : 13.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 10 : 12,
                  vertical: isMobile ? 4 : 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.softRose,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${similarProducts.length} items',
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 11.5 : 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkCrimson,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            int crossAxisCount = 6;
            double childAspectRatio = 0.78;
            double crossAxisSpacing = 16;
            double mainAxisSpacing = 16;

            if (constraints.maxWidth < 600) {
              crossAxisCount = 2;
              childAspectRatio = 0.58;
              crossAxisSpacing = 8;
              mainAxisSpacing = 8;
            } else if (constraints.maxWidth < 850) {
              crossAxisCount = 3;
              childAspectRatio = 0.72;
              crossAxisSpacing = 10;
              mainAxisSpacing = 10;
            } else if (constraints.maxWidth < 1180) {
              crossAxisCount = 4;
              childAspectRatio = 0.74;
              crossAxisSpacing = 12;
              mainAxisSpacing = 12;
            } else if (constraints.maxWidth < 1520) {
              crossAxisCount = 5;
              childAspectRatio = 0.65;
              crossAxisSpacing = 14;
              mainAxisSpacing = 14;
            } else {
              crossAxisCount = 6;
              childAspectRatio = 0.66;
              crossAxisSpacing = 16;
              mainAxisSpacing = 16;
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: crossAxisSpacing,
                mainAxisSpacing: mainAxisSpacing,
                childAspectRatio: childAspectRatio,
              ),
              itemCount: similarProducts.length,
              itemBuilder: (context, index) {
                final prod = similarProducts[index];
                return ProductCard(
                  product: prod,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetailView(product: prod),
                      ),
                    );
                  },
                  onAddToCart: (p, v) {
                    CartToast.show(
                      context,
                      message: 'Added ${p.title} (${v.label}) to cart',
                      onViewCart: () => _scaffoldKey.currentState?.openEndDrawer(),
                    );
                  },
                  onBuyNow: (p, v) {
                    _scaffoldKey.currentState?.openEndDrawer();
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}

/// Data Model representing verified farmer reviews with multi-image and video assets
class FarmerReviewItem {
  final String id;
  final String authorName;
  final String authorRole;
  final int rating;
  final String title;
  final String comment;
  final String date;
  final bool isVerified;
  final String? cropType;
  final List<String> imageUrls;
  final String? videoName;
  final String? videoDuration;
  final String? videoSize;
  final String? videoThumbnailUrl;

  const FarmerReviewItem({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.rating,
    required this.title,
    required this.comment,
    required this.date,
    this.isVerified = true,
    this.cropType,
    this.imageUrls = const [],
    this.videoName,
    this.videoDuration,
    this.videoSize,
    this.videoThumbnailUrl,
  });
}

String? _formatPerUnitPrice(ProductVariant variant) {
  final rate = variant.displayRate;
  if (rate <= 0) return null;

  double? size = variant.packSizeValue;
  String unit = (variant.packSizeUnit ?? variant.unit ?? '').trim().toLowerCase();
  final int packQty = (variant.packQuantity != null && variant.packQuantity! > 1)
      ? variant.packQuantity!
      : 1;

  if (size == null || size <= 0 || unit.isEmpty) {
    final label = variant.label.trim();
    final multiMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*[x×]\s*(\d+(?:\.\d+)?)\s*([a-zA-Z]+)',
      caseSensitive: false,
    ).firstMatch(label);
    if (multiMatch != null) {
      final count = double.tryParse(multiMatch.group(1)!) ?? 1;
      final each = double.tryParse(multiMatch.group(2)!) ?? 0;
      size = count * each;
      unit = multiMatch.group(3)!.toLowerCase();
    } else {
      final singleMatch = RegExp(
        r'(\d+(?:\.\d+)?)\s*([a-zA-Z]+)',
        caseSensitive: false,
      ).firstMatch(label);
      if (singleMatch != null) {
        size = double.tryParse(singleMatch.group(1)!) ?? 0;
        unit = singleMatch.group(2)!.toLowerCase();
      }
    }
  } else {
    size = size * packQty;
  }

  if (size == null || size <= 0 || unit.isEmpty) return null;

  String fmt(double value) {
    if ((value - value.roundToDouble()).abs() < 0.01) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  if (unit == 'g' || unit == 'gm' || unit == 'gms' || unit == 'gram' || unit == 'grams') {
    return '₹${fmt(rate / size)} /1 gm';
  }
  if (unit == 'kg' || unit == 'kgs' || unit == 'kilogram' || unit == 'kilograms') {
    final totalGrams = size * 1000.0;
    return '₹${fmt(rate / totalGrams)} /1 gm';
  }
  if (unit == 'ml' || unit == 'millilitre' || unit == 'milliliter') {
    return '₹${fmt(rate / size)} /1 ml';
  }
  if (unit == 'l' || unit == 'ltr' || unit == 'litre' || unit == 'litres' || unit == 'liter' || unit == 'liters') {
    final totalMl = size * 1000.0;
    return '₹${fmt(rate / totalMl)} /1 ml';
  }
  return '₹${fmt(rate / size)} /1 $unit';
}

class _ProductHtmlWidgetFactory extends WidgetFactory {
  final TextStyle Function(String fontName, {TextStyle? textStyle}) resolveFontStyle;

  _ProductHtmlWidgetFactory({required this.resolveFontStyle});

  @override
  InlineSpan? buildTextSpan({
    List<InlineSpan>? children,
    GestureRecognizer? recognizer,
    TextStyle? style,
    String? text,
  }) {
    TextStyle? effectiveStyle = style;
    final family = style?.fontFamily;
    if (family != null &&
        family.isNotEmpty &&
        !family.startsWith('PlusJakartaSans') &&
        family.toLowerCase() != 'plus jakarta sans') {
      effectiveStyle = resolveFontStyle(family, textStyle: style);
    }
    return super.buildTextSpan(
      children: children,
      recognizer: recognizer,
      style: effectiveStyle,
      text: text,
    );
  }
}
