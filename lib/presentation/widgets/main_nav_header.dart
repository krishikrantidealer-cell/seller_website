import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';

import '../../data/models/cart_state.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/wishlist_state.dart';
import '../../data/services/product_api_service.dart';
import '../../data/services/search_service.dart';
import 'auth_modal.dart';
import 'unified_search_overlay.dart';
import '../profile/farmer_profile_view.dart';
import '../orders/my_orders_view.dart';
import '../search/search_results_view.dart';
import '../shell/main_shell_view.dart';
import '../wishlist/wishlist_view.dart';

class MainNavHeader extends StatefulWidget {
  static final ValueNotifier<String> globalSearchNotifier = ValueNotifier<String>('');

  final int? cartItemCount;
  final ValueChanged<String>? onSearch;
  final String? searchQuery;
  final VoidCallback? onCartTap;
  final VoidCallback? onTechnicalSearchTap;

  final VoidCallback? onMenuTap;
  final bool showCartOnMobile;

  const MainNavHeader({
    super.key,
    this.cartItemCount,
    this.onSearch,
    this.searchQuery,
    this.onCartTap,
    this.onTechnicalSearchTap,
    this.onMenuTap,
    this.showCartOnMobile = false,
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

  @override
  void initState() {
    super.initState();
    if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
      _searchController.text = widget.searchQuery!;
    }
    _searchFocusNode.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (_searchFocusNode.hasFocus) {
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

    ProductSearchService.addRecentSearch(trimmed);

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

  List<ProductItem> _currentCatalogProducts() {
    return ProductController.instance.products;
  }

  void _openMobileSearchScreen({
    bool technicalMode = false,
    String? initialQueryOverride,
  }) {
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MobileSearchScreen(
          allProducts: _currentCatalogProducts(),
          initialQuery: initialQueryOverride ?? _searchController.text.trim(),
          initialTechnicalMode: technicalMode,
          onSubmitQuery: widget.onSearch,
        ),
      ),
    );
  }

  void _openDesktopSearchOverlay({bool technicalMode = false}) {
    _removeSearchOverlay();
    _searchFocusNode.unfocus();
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close search',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, _) => DesktopSearchOverlay(
        allProducts: _currentCatalogProducts(),
        logoWidget: _buildLogo(),
        initialQuery: _searchController.text.trim(),
        initialTechnicalMode: technicalMode,
        onSubmitQuery: widget.onSearch,
      ),
      transitionBuilder: (ctx, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  void _showSearchOverlay() {
    if (!mounted) return;
    if (MediaQuery.sizeOf(context).width < 1100) {
      _openMobileSearchScreen();
    } else {
      _openDesktopSearchOverlay();
    }
  }

  void _removeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  @override
  void dispose() {
    _removeSearchOverlay();
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) {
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
                    // Top row: Menu (left) + Centered Brand Logo + Quick Icons (right)
                    SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (widget.onMenuTap != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                icon: const Icon(Icons.menu_rounded,
                                    color: AppColors.textPrimary, size: 22),
                                tooltip: 'Categories Menu',
                                padding: const EdgeInsets.all(4),
                                constraints: const BoxConstraints(),
                                onPressed: widget.onMenuTap,
                              ),
                            ),
                          Center(
                            child: _buildLogo(
                              isCompact: constraints.maxWidth < 600,
                              isSmallMobile: constraints.maxWidth < 420,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                        // On mobile, Home / Cart / Wishlist / Profile live in MobileBottomNavBar,
                        // keeping the top bar clean with Menu + Logo + Support call icon.
                        if (widget.showCartOnMobile) ...[
                          Material(
                            color: AppColors.softRose.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: widget.onCartTap,
                              child: Tooltip(
                                message: 'Cart',
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      const Icon(
                                        Icons.shopping_cart_outlined,
                                        color: AppColors.primaryCrimson,
                                        size: 25,
                                      ),
                                      if ((widget.cartItemCount ?? 0) > 0)
                                        Positioned(
                                          right: -5,
                                          top: -5,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFC62828),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '${widget.cartItemCount}',
                                              style: GoogleFonts.mukta(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.0,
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
                          const SizedBox(width: 8),
                        ],
                        Material(
                          color: AppColors.softRose.withValues(alpha: 0.65),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              launchUrl(
                                Uri.parse('tel:${AppConstants.helplineNumber}'),
                                mode: LaunchMode.externalApplication,
                              );
                            },
                            child: const Tooltip(
                              message: 'Call Expert Support',
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.support_agent_rounded,
                                  color: AppColors.primaryCrimson,
                                  size: 27,
                                ),
                              ),
                            ),
                          ),
                        ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Mobile Pill Search Bar matching Figma (`media_1797078817343_5f51c8e6.jpg`)
                    InkWell(
                      onTap: () => _openMobileSearchScreen(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        key: _searchBarKey,
                        height: 44,
                        padding: const EdgeInsets.fromLTRB(12, 4, 5, 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE5E1DA),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              color: Color(0xFFC81E1E),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _searchController.text.trim().isNotEmpty
                                  ? Text(
                                      _searchController.text.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.mukta(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Search products, brands, crops...',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.mukta(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF44403C),
                                            height: 1.15,
                                          ),
                                        ),
                                        Text(
                                          'Try: Azolex, Paddy, Imidacloprid',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.mukta(
                                            fontSize: 10.5,
                                            color: const Color(0xFF78716C),
                                            height: 1.1,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 28, minHeight: 28),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textMuted,
                                  size: 16,
                                ),
                                tooltip: 'Clear search',
                                onPressed: _clearSearch,
                              ),
                            Material(
                              color: const Color(0xFFC81E1E),
                              borderRadius: BorderRadius.circular(8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () async {
                                  final spoken =
                                      await showVoiceSearchDialog(context);
                                  if (spoken != null &&
                                      spoken.isNotEmpty &&
                                      mounted) {
                                    _openMobileSearchScreen(
                                      initialQueryOverride: spoken,
                                    );
                                  }
                                },
                                child: const Tooltip(
                                  message: 'Voice Search',
                                  child: SizedBox(
                                    width: 34,
                                    height: 34,
                                    child: Icon(
                                      Icons.mic_none_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
                            borderRadius: BorderRadius.circular(10),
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
                                  filled: true,
                                  fillColor: Colors.white,
                                  hoverColor: Colors.white,
                                  focusColor: Colors.white,
                                  hintText:
                                      LanguageController.instance.tr('search_placeholder'),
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
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                                child: Text(
                                  LanguageController.instance.tr('search_btn'),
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
                                    LanguageController.instance.tr('account'),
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
                                    LanguageController.instance.tr('wishlist'),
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
                                    LanguageController.instance.tr('cart'),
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
      },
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
          MainShellController.instance.selectTab(0);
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
                  color: AppColors.primaryCrimson,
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
                  TrText(
                    title,
                    style: GoogleFonts.mukta(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDestructive ? AppColors.primaryCrimson : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  TrText(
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
            color: Color(0xFFF8E8E8),
            border: Border(bottom: BorderSide(color: Color(0xFFF8E8E8), width: 1)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA61E22), Color(0xFF801417)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryCrimson.withValues(alpha: 0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  auth.currentUser?.avatarInitial ?? 'A',
                  style: GoogleFonts.mukta(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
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
                            color: const Color(0xFFF8E8E8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: TrText(
                            'VERIFIED',
                            style: GoogleFonts.mukta(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDarkCrimson,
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
                          : ((auth.currentUser?.location.trim().isNotEmpty == true)
                              ? auth.currentUser!.location
                              : 'Manage profile & delivery address'),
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

      // Profile & Saved Addresses
      buildMenuItem(
        value: 'account',
        icon: Icons.person_outline_rounded,
        iconColor: const Color(0xFFA61E22),
        iconBg: const Color(0xFFF8E8E8),
        title: 'My Profile',
        subtitle: 'Name & delivery address',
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
                    colors: [Color(0xFFA61E22), Color(0xFF801417)],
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
                  colors: [Color(0xFFA61E22), Color(0xFF801417)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryCrimson.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                auth.currentUser?.avatarInitial ?? 'A',
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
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
                      (auth.currentUser?.name != null && auth.currentUser!.name!.trim().isNotEmpty)
                          ? auth.currentUser!.name!.trim()
                          : 'Account',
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
                        color: Color(0xFFA61E22),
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
