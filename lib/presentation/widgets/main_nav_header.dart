import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

import '../../data/models/cart_state.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/wishlist_state.dart';
import '../../data/services/search_service.dart';
import '../../logic/product/product_bloc.dart';
import 'app_product_image.dart';
import 'auth_modal.dart';
import '../profile/farmer_profile_view.dart';
import '../orders/my_orders_view.dart';
import '../product_detail/product_detail_view.dart';
import '../search/search_results_view.dart';
import '../technical/technical_search_view.dart';
import '../wishlist/wishlist_view.dart';

class MainNavHeader extends StatefulWidget {
  static final ValueNotifier<String> globalSearchNotifier = ValueNotifier<String>('');

  final int? cartItemCount;
  final ValueChanged<String>? onSearch;
  final String? searchQuery;
  final VoidCallback? onCartTap;
  final VoidCallback? onTechnicalSearchTap;

  final VoidCallback? onMenuTap;

  const MainNavHeader({
    super.key,
    this.cartItemCount,
    this.onSearch,
    this.searchQuery,
    this.onCartTap,
    this.onTechnicalSearchTap,
    this.onMenuTap,
  });

  @override
  State<MainNavHeader> createState() => _MainNavHeaderState();
}

class _MainNavHeaderState extends State<MainNavHeader> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _searchLayerLink = LayerLink();
  final GlobalKey _searchBarKey = GlobalKey();
  final Object _searchTapGroup = Object();
  OverlayEntry? _searchOverlay;
  List<String> _recentSearches = const [];

  @override
  void initState() {
    super.initState();
    if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
      _searchController.text = widget.searchQuery!;
    }
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _loadRecentSearches();
  }

  Future<void> _loadRecentSearches() async {
    final recent = await ProductSearchService.getRecentSearches();
    if (mounted) {
      _recentSearches = recent;
      _searchOverlay?.markNeedsBuild();
    }
  }

  void _onSearchFocusChanged() {
    if (_searchFocusNode.hasFocus) {
      _loadRecentSearches();
      _showSearchOverlay();
    }
  }

  @override
  void didUpdateWidget(covariant MainNavHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != null &&
        widget.searchQuery != oldWidget.searchQuery &&
        widget.searchQuery != _searchController.text) {
      if (widget.searchQuery!.isEmpty) {
        _searchController.clear();
      } else {
        _searchController.text = widget.searchQuery!;
      }
    }
  }

  void _handleSearchChanged(String value) {
    setState(() {});
    _showSearchOverlay();
  }

  void _handleSearchSubmitted(String value) {
    final trimmed = value.trim();
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    if (trimmed.isEmpty) return;

    ProductSearchService.addRecentSearch(trimmed).then((_) => _loadRecentSearches());

    if (widget.onSearch != null) {
      widget.onSearch!(trimmed);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsView(initialQuery: trimmed),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {});
    _searchOverlay?.markNeedsBuild();
    MainNavHeader.globalSearchNotifier.value = '';
    if (widget.onSearch != null) {
      widget.onSearch!('');
    }
  }

  void _showSearchOverlay() {
    if (!mounted) return;
    if (_searchOverlay != null) {
      _searchOverlay!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _searchOverlay = OverlayEntry(
      builder: (ctx) {
        final box =
            _searchBarKey.currentContext?.findRenderObject() as RenderBox?;
        final barWidth = box?.size.width ?? 420.0;
        final screenW = MediaQuery.of(ctx).size.width;
        final dropdownW =
            screenW < 600 ? (screenW - 24).clamp(280.0, 560.0) : barWidth.clamp(360.0, 680.0);

        return Positioned(
          width: dropdownW,
          child: CompositedTransformFollower(
            link: _searchLayerLink,
            showWhenUnlinked: false,
            offset: Offset(0, (box?.size.height ?? 44) + 6),
            child: TapRegion(
              groupId: _searchTapGroup,
              onTapOutside: (_) {
                _removeSearchOverlay();
                _searchFocusNode.unfocus();
              },
              child: Material(
                elevation: 14,
                shadowColor: Colors.black.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 430),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E1DA)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildSearchDropdownContent(),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_searchOverlay!);
  }

  void _removeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  String _formatInr(int amount) {
    final s = amount.toString();
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '$formattedRest,$last3';
  }

  Widget _buildSearchDropdownContent() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_recentSearches.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Searches',
                    style: GoogleFonts.mukta(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      await ProductSearchService.clearRecentSearches();
                      if (mounted) {
                        setState(() => _recentSearches = const []);
                        _searchOverlay?.markNeedsBuild();
                      }
                    },
                    child: Text(
                      'Clear All',
                      style: GoogleFonts.mukta(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ..._recentSearches.map(
                (term) => InkWell(
                  onTap: () {
                    _searchController.text = term;
                    _handleSearchSubmitted(term);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 16,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            term,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.north_west_rounded,
                          size: 14,
                          color: Color(0xFFCBD5E1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 18, color: Color(0xFFF1ECE4)),
            ],
            Text(
              'Popular Searches',
              style: GoogleFonts.mukta(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProductSearchService.popularSearches.map((term) {
                return InkWell(
                  onTap: () {
                    _searchController.text = term;
                    _handleSearchSubmitted(term);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      term,
                      style: GoogleFonts.mukta(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    final allProducts = context.read<ProductBloc>().state.products;
    final matches = ProductSearchService.search(allProducts, query);
    final preview = matches.take(6).toList();

    if (preview.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded,
                size: 32, color: Color(0xFF94A3B8)),
            const SizedBox(height: 8),
            Text(
              'No products matching "$query"',
              style: GoogleFonts.mukta(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Press Search to view all suggestions or try another keyword.',
              textAlign: TextAlign.center,
              style: GoogleFonts.mukta(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: preview.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
            itemBuilder: (_, idx) {
              final p = preview[idx];
              final v = p.defaultVariant;
              final price = v.displayRate.round();
              final mrp = v.printedMrp.round();
              final save = (mrp - price).clamp(0, 999999);
              final pct =
                  mrp > price ? (((mrp - price) * 100) / mrp).round() : 0;
              final imgUrl =
                  p.imageUrls.isNotEmpty ? p.imageUrls.first.trim() : '';

              return InkWell(
                onTap: () {
                  _removeSearchOverlay();
                  _searchFocusNode.unfocus();
                  ProductSearchService.addRecentSearch(query);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductDetailView(product: p),
                    ),
                  );
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0EE),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFEDE7DE)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: imgUrl.isNotEmpty
                              ? AppProductImage(
                                  imageUrl: imgUrl,
                                  fit: BoxFit.contain,
                                )
                              : const Icon(Icons.eco_rounded,
                                  size: 20, color: Color(0xFFC81E1E)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF111827),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '₹${_formatInr(price)}',
                                  style: GoogleFonts.mukta(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF111827),
                                  ),
                                ),
                                if (mrp > price)
                                  Text(
                                    '₹${_formatInr(mrp)}',
                                    style: GoogleFonts.mukta(
                                      fontSize: 11.5,
                                      color: const Color(0xFF94A3B8),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                if (pct > 0)
                                  Text(
                                    '$pct% OFF',
                                    style: GoogleFonts.mukta(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFC81E1E),
                                    ),
                                  ),
                                if (save > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Save ₹${_formatInr(save)}',
                                      style: GoogleFonts.mukta(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF047857),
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
                ),
              );
            },
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Color(0xFFFDFBF7),
            border: Border(top: BorderSide(color: Color(0xFFEDE7DE))),
          ),
          child: SizedBox(
            height: 38,
            child: ElevatedButton(
              onPressed: () => _handleSearchSubmitted(query),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC81E1E),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                "Show all ${matches.length} results for '$query'",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _removeSearchOverlay();
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openTechnicalSearch() {
    if (widget.onTechnicalSearchTap != null) {
      widget.onTechnicalSearchTap!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TechnicalSearchView()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 1100;

              if (isMobile) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top row: Brand logo + Quick Icons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (widget.onMenuTap != null) ...[
                                IconButton(
                                  icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 22),
                                  tooltip: 'Categories Menu',
                                  padding: const EdgeInsets.all(4),
                                  constraints: const BoxConstraints(),
                                  onPressed: widget.onMenuTap,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildLogo(
                                    isCompact: constraints.maxWidth < 600,
                                    isSmallMobile: constraints.maxWidth < 420,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (constraints.maxWidth >= 500) ...[
                              IconButton(
                                icon: const Icon(Icons.local_shipping_outlined, color: AppColors.textPrimary, size: 22),
                                tooltip: 'Track Order',
                                padding: const EdgeInsets.all(6),
                                constraints: const BoxConstraints(),
                                onPressed: () {},
                              ),
                              const SizedBox(width: 6),
                            ],
                            // Mobile Wishlist Button
                            AnimatedBuilder(
                              animation: WishlistController.instance,
                              builder: (context, _) {
                                final count = WishlistController.instance.totalCount;
                                return Tooltip(
                                  message: count > 0 ? 'Wishlist ($count)' : 'Wishlist',
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const WishlistView()),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: count > 0
                                          ? Badge(
                                              label: Text(
                                                count.toString(),
                                                style: GoogleFonts.mukta(fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                              backgroundColor: AppColors.primaryCrimson,
                                              child: const Icon(Icons.favorite_rounded, color: AppColors.primaryCrimson, size: 22),
                                            )
                                          : const Icon(Icons.favorite_border_rounded, color: AppColors.textPrimary, size: 22),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            AnimatedBuilder(
                              animation: CartController.instance,
                              builder: (context, _) {
                                final count = widget.cartItemCount ?? CartController.instance.totalCount;
                                return InkWell(
                                  onTap: widget.onCartTap,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: count > 0
                                        ? Badge(
                                            label: Text(
                                              count.toString(),
                                              style: GoogleFonts.mukta(fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                            backgroundColor: AppColors.primaryCrimson,
                                            child: const Icon(Icons.shopping_cart_outlined, color: AppColors.textPrimary, size: 22),
                                          )
                                        : const Icon(Icons.shopping_cart_outlined, color: AppColors.textPrimary, size: 22),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            AnimatedBuilder(
                              animation: AuthController.instance,
                              builder: (context, _) {
                                final auth = AuthController.instance;
                                if (auth.isLoggedIn) {
                                  return _buildProfileDropdown(
                                    context,
                                    auth,
                                    isMobile: true,
                                    isCompact: constraints.maxWidth < 360,
                                  );
                                }
                                return IconButton(
                                  icon: const Icon(Icons.person_outline_rounded, color: AppColors.primaryGreen, size: 22),
                                  tooltip: 'Login / My Account',
                                  padding: const EdgeInsets.all(4),
                                  constraints: const BoxConstraints(),
                                  onPressed: () => showAuthModal(context),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Search row
                    Row(
                      children: [
                        Expanded(
                          child: TapRegion(
                            groupId: _searchTapGroup,
                            child: CompositedTransformTarget(
                              link: _searchLayerLink,
                              child: Container(
                                key: _searchBarKey,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  onTap: _showSearchOverlay,
                                  onChanged: _handleSearchChanged,
                                  onSubmitted: _handleSearchSubmitted,
                              textAlignVertical: TextAlignVertical.center,
                              style: GoogleFonts.mukta(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                hoverColor: Colors.white,
                                hintText: 'Search products, crops, brands...',
                                hintStyle: GoogleFonts.mukta(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                                prefixIcon: const Icon(Icons.search, color: AppColors.textMuted, size: 18),
                                prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 40),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                suffixIconConstraints: BoxConstraints(
                                  minWidth: _searchController.text.isNotEmpty ? 68 : 36,
                                  minHeight: 40,
                                ),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_searchController.text.isNotEmpty)
                                      IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                                        icon: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 16),
                                        tooltip: 'Clear search',
                                        onPressed: _clearSearch,
                                      ),
                                    Container(
                                      margin: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryCrimson,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(Icons.search, color: Colors.white, size: 16),
                                        onPressed: () =>
                                            _handleSearchSubmitted(_searchController.text),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _openTechnicalSearch,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppColors.lightGreen,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.primaryGreen),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.science_outlined, size: 16, color: AppColors.primaryDarkGreen),
                                const SizedBox(width: 4),
                                Text(
                                  'Technical',
                                  style: GoogleFonts.mukta(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDarkGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }

              // Desktop Header
              return Row(
                children: [
                  // Brand Logo
                  _buildLogo(),
                  const SizedBox(width: 24),

                  // Search Bar
                  Expanded(
                    child: TapRegion(
                      groupId: _searchTapGroup,
                      child: CompositedTransformTarget(
                        link: _searchLayerLink,
                        child: Container(
                          key: _searchBarKey,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE5E1DA), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF78716C),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Center(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _searchFocusNode,
                                    onTap: _showSearchOverlay,
                                    onChanged: _handleSearchChanged,
                                    onSubmitted: _handleSearchSubmitted,
                                textAlignVertical: TextAlignVertical.center,
                                style: GoogleFonts.mukta(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  height: 1.25,
                                ),
                                decoration: InputDecoration(
                                  isCollapsed: true,
                                  filled: false,
                                  hintText:
                                      'Search products, crops, brands or crop problems...',
                                  hintStyle: GoogleFonts.mukta(
                                    color: const Color(0xFF78716C),
                                    fontSize: 13.5,
                                    height: 1.25,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                minimumSize: const Size(28, 36),
                                padding: EdgeInsets.zero,
                              ),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textMuted,
                                size: 18,
                              ),
                              tooltip: 'Clear search',
                              onPressed: _clearSearch,
                            ),
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: SizedBox(
                              height: 40,
                              child: ElevatedButton(
                                onPressed: () =>
                                    _handleSearchSubmitted(_searchController.text),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC81E1E),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 22),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                                child: Text(
                                  'Search',
                                  style: GoogleFonts.mukta(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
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
              ),
                  const SizedBox(width: 28),

                  // Right Navigation Actions: Account, Wishlist, Cart
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Account
                      AnimatedBuilder(
                        animation: AuthController.instance,
                        builder: (context, _) {
                          final auth = AuthController.instance;
                          if (auth.isLoggedIn) {
                            return _buildProfileDropdown(
                              context,
                              auth,
                              isMobile: false,
                            );
                          }
                          return InkWell(
                            onTap: () => showAuthModal(context),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    color: Color(0xFF1C1917),
                                    size: 22,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Account',
                                    style: GoogleFonts.mukta(
                                      color: const Color(0xFF1C1917),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.5,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 10),

                      // Wishlist
                      AnimatedBuilder(
                        animation: WishlistController.instance,
                        builder: (context, _) {
                          final count = WishlistController.instance.totalCount;
                          return InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const WishlistView()),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  count > 0
                                      ? Badge(
                                          label: Text(
                                            count.toString(),
                                            style: GoogleFonts.mukta(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          backgroundColor:
                                              const Color(0xFFC81E1E),
                                          child: const Icon(
                                            Icons.favorite_rounded,
                                            color: Color(0xFFC81E1E),
                                            size: 22,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.favorite_border_rounded,
                                          color: Color(0xFF1C1917),
                                          size: 22,
                                        ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Wishlist',
                                    style: GoogleFonts.mukta(
                                      color: count > 0
                                          ? const Color(0xFFC81E1E)
                                          : const Color(0xFF1C1917),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.5,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 10),

                      // Cart
                      AnimatedBuilder(
                        animation: CartController.instance,
                        builder: (context, _) {
                          final count = widget.cartItemCount ??
                              CartController.instance.totalCount;
                          return InkWell(
                            onTap: widget.onCartTap,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Badge(
                                    label: Text(
                                      count.toString(),
                                      style: GoogleFonts.mukta(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    backgroundColor: const Color(0xFFC81E1E),
                                    child: const Icon(
                                      Icons.shopping_bag_outlined,
                                      color: Color(0xFF1C1917),
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Cart',
                                    style: GoogleFonts.mukta(
                                      color: const Color(0xFF1C1917),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.5,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLogo({bool isCompact = false, bool isSmallMobile = false}) {
    final double logoHeight = isSmallMobile ? 48 : (isCompact ? 58 : 70);
    final double maxLogoWidth = isSmallMobile ? 185 : (isCompact ? 225 : 265);

    return Tooltip(
      message: 'Ebs Krishi Dukaan',
      child: InkWell(
        onTap: () {
          _clearSearch();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 2, horizontal: isSmallMobile ? 0 : 4),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxLogoWidth),
            child: SvgPicture.asset(
              'assets/images/ebs_logo.svg',
              height: logoHeight,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                height: logoHeight,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      'EBS Krishi Dukaan',
                      style: GoogleFonts.mukta(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileDropdown(BuildContext context, AuthController auth, {required bool isMobile, bool isCompact = false}) {
    final rawPhone = auth.currentUser?.phoneNumber ?? '';
    final shortPhone = rawPhone.length == 10
        ? '${rawPhone.substring(0, 5)} ${rawPhone.substring(5)}'
        : rawPhone;
    final phoneDisplay = isMobile ? shortPhone : (auth.currentUser?.formattedPhone ?? '');

    PopupMenuItem<String> buildMenuItem({
      required String value,
      required IconData icon,
      required Color iconColor,
      required Color iconBg,
      required String title,
      required String subtitle,
      bool isDestructive = false,
    }) {
      return PopupMenuItem<String>(
        value: value,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        height: 52,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.mukta(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDestructive ? AppColors.primaryCrimson : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: GoogleFonts.mukta(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: isDestructive
                  ? AppColors.primaryCrimson.withValues(alpha: 0.5)
                  : Colors.grey.shade400,
            ),
          ],
        ),
      );
    }

    final dropdownItems = <PopupMenuEntry<String>>[
      // Profile Card Header
      PopupMenuItem<String>(
        enabled: false,
        padding: EdgeInsets.zero,
        height: 68,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFFF0FDF4),
            border: Border(bottom: BorderSide(color: Color(0xFFDCFCE7), width: 1)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2F7D32), Color(0xFF1B5E20)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withValues(alpha: 0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: (auth.currentUser?.name != null && auth.currentUser!.name!.trim().isNotEmpty)
                    ? Text(
                        auth.currentUser!.name!.trim()[0].toUpperCase(),
                        style: GoogleFonts.mukta(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      )
                    : const Icon(Icons.person_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            (auth.currentUser?.name != null && auth.currentUser!.name!.trim().isNotEmpty)
                                ? auth.currentUser!.name!.trim()
                                : (auth.currentUser?.formattedPhone ?? phoneDisplay),
                            style: GoogleFonts.mukta(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'VERIFIED',
                            style: GoogleFonts.mukta(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDarkGreen,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (auth.currentUser?.villageOrTown != null && auth.currentUser!.villageOrTown!.trim().isNotEmpty)
                          ? '${auth.currentUser!.villageOrTown!.trim()}, ${((auth.currentUser?.district != null && auth.currentUser!.district!.isNotEmpty) ? auth.currentUser!.district : auth.currentUser?.state) ?? ''}'
                          : (auth.currentUser?.location ?? 'Verified Farmer • EBS Direct'),
                      style: GoogleFonts.mukta(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // Farmer Profile & Saved Addresses
      buildMenuItem(
        value: 'account',
        icon: Icons.person_outline_rounded,
        iconColor: const Color(0xFF16A34A),
        iconBg: const Color(0xFFF0FDF4),
        title: 'Farmer Profile',
        subtitle: 'Name, address & crop details',
      ),

      // Track Orders
      buildMenuItem(
        value: 'orders',
        icon: Icons.local_shipping_outlined,
        iconColor: const Color(0xFF2563EB),
        iconBg: const Color(0xFFEFF6FF),
        title: 'Track Orders',
        subtitle: 'Live parcel status & delivery',
      ),

      // My Wishlist
      buildMenuItem(
        value: 'wishlist',
        icon: Icons.favorite_outline_rounded,
        iconColor: AppColors.primaryCrimson,
        iconBg: const Color(0xFFFEF2F2),
        title: 'My Wishlist',
        subtitle: '${WishlistController.instance.totalCount} saved farm products',
      ),

      const PopupMenuDivider(height: 1),

      // Sign Out
      buildMenuItem(
        value: 'logout',
        icon: Icons.logout_rounded,
        iconColor: AppColors.primaryCrimson,
        iconBg: const Color(0xFFFEF2F2),
        title: 'Sign Out',
        subtitle: 'Switch or disconnect number',
        isDestructive: true,
      ),
    ];

    void handleSelect(String value) {
      if (value == 'account') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FarmerProfileView()),
        );
      } else if (value == 'orders') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyOrdersView()),
        );
      } else if (value == 'wishlist') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WishlistView()),
        );
      } else if (value == 'logout') {
        showSignOutConfirmationDialog(context).then((confirmed) {
          if (confirmed == true && context.mounted) {
            auth.logout();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Signed out successfully',
                      style: GoogleFonts.mukta(color: Colors.white, fontSize: 12.5),
                    ),
                  ],
                ),
                backgroundColor: AppColors.textPrimary,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        });
      }
    }

    if (isMobile) {
      return PopupMenuButton<String>(
        tooltip: 'Account Menu',
        offset: const Offset(0, 36),
        constraints: const BoxConstraints(minWidth: 260, maxWidth: 285),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.16),
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        padding: EdgeInsets.zero,
        onSelected: handleSelect,
        itemBuilder: (context) => dropdownItems,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF2F7D32), Color(0xFF1B5E20)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white, size: 12),
              ),
              if (!isCompact) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    shortPhone,
                    style: GoogleFonts.mukta(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(width: 2),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Account Menu',
      offset: const Offset(0, 48),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 300),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      padding: EdgeInsets.zero,
      onSelected: handleSelect,
      itemBuilder: (context) => dropdownItems,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF2F7D32), Color(0xFF1B5E20)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGreen.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Farmer Account',
                      style: GoogleFonts.mukta(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                  ],
                ),
                Text(
                  phoneDisplay,
                  style: GoogleFonts.mukta(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
