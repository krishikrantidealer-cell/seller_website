import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';
import 'app_product_image.dart';
import 'category_icon_badge.dart';

class _SubcategoryEntry {
  final CategoryItem parent;
  final CategoryGroup group;
  final List<ProductItem> products;

  const _SubcategoryEntry({
    required this.parent,
    required this.group,
    required this.products,
  });
}

class ShopBySubcategorySection extends StatefulWidget {
  final List<CategoryItem> categories;
  final List<ProductItem> allProducts;
  final bool isMobile;
  final void Function(String categoryId, String? subcategory) onSelectSubcategory;
  final VoidCallback onViewAllCategories;

  const ShopBySubcategorySection({
    super.key,
    required this.categories,
    required this.allProducts,
    required this.isMobile,
    required this.onSelectSubcategory,
    required this.onViewAllCategories,
  });

  @override
  State<ShopBySubcategorySection> createState() =>
      _ShopBySubcategorySectionState();
}

class _ShopBySubcategorySectionState extends State<ShopBySubcategorySection>
    with SingleTickerProviderStateMixin {
  static const Color _brandRed = Color(0xFFC81E1E);

  static const List<List<Color>> _cardGradients = [
    [Colors.white, Colors.white],
  ];

  static String? _resolveCategoryAsset(String name, String? slug) {
    final key = '${name.toLowerCase()} ${(slug ?? '').toLowerCase()}';
    if (key.contains('bio') && key.contains('fungicid')) {
      return 'assets/images/cat_bio_fungicides.jpg';
    }
    if (key.contains('bio') &&
        (key.contains('pesticid') || key.contains('insecticid'))) {
      return 'assets/images/cat_bio_pesticides.jpg';
    }
    if (key.contains('bio') && key.contains('fert')) {
      return 'assets/images/cat_bio_fertilizers.jpg';
    }
    if (key.contains('growth') || key.contains('pgr')) {
      return 'assets/images/cat_plant_growth_regulators.jpg';
    }
    if (key.contains('fungicid')) {
      return 'assets/images/cat_fungicides.jpg';
    }
    if (key.contains('insecticid')) {
      return 'assets/images/cat_insecticides.jpg';
    }
    if (key.contains('fert') ||
        key.contains('npk') ||
        key.contains('water soluble')) {
      return 'assets/images/cat_fertilizers.jpg';
    }
    return null;
  }

  late final AnimationController _entranceController;
  bool _isViewAllHovered = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  List<_SubcategoryEntry> _collectEntries() {
    final available = widget.allProducts.where((p) => p.isInStock).toList();
    final List<_SubcategoryEntry> entries = [];

    for (final cat in widget.categories) {
      for (final group in cat.groups) {
        final gId = group.id?.trim().toLowerCase() ?? '';
        final gName = group.name.trim().toLowerCase();
        final gSlug = group.slug?.trim().toLowerCase() ?? '';
        final matched = available.where((p) {
          if (gId.isNotEmpty) {
            if (p.categoryId?.trim().toLowerCase() == gId) return true;
            if (p.subCategoryIds.any((id) => id.trim().toLowerCase() == gId)) {
              return true;
            }
          }
          if (p.category.trim().toLowerCase() == gName) return true;
          if (gSlug.isNotEmpty && p.category.trim().toLowerCase() == gSlug) {
            return true;
          }
          return false;
        }).toList();

        entries.add(_SubcategoryEntry(
          parent: cat,
          group: group,
          products: matched,
        ));
      }
    }
    return entries;
  }

  Widget _staggeredReveal({required int index, required Widget child}) {
    final start = (index * 0.1).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allEntries = _collectEntries();
    if (allEntries.isEmpty) return const SizedBox.shrink();

    // Pick featured subcategory (first with isFeatured == true, else first with products, else first)
    final featuredIndex = allEntries.indexWhere((e) => e.group.isFeatured);
    final chosenFeaturedIdx = featuredIndex >= 0
        ? featuredIndex
        : (allEntries.indexWhere((e) => e.products.isNotEmpty) >= 0
            ? allEntries.indexWhere((e) => e.products.isNotEmpty)
            : 0);

    final featured = allEntries[chosenFeaturedIdx];
    final others = <_SubcategoryEntry>[
      for (var i = 0; i < allEntries.length; i++)
        if (i != chosenFeaturedIdx) allEntries[i],
    ];
    // Prioritize sub-categories explicitly marked showOnHome (ordered by sortOrder),
    // then curated category-image entries (without repeating the same curated asset),
    // then remaining sub-categories with products.
    final pinned = others.where((e) => e.group.showOnHome).toList()
      ..sort((a, b) => a.group.sortOrder.compareTo(b.group.sortOrder));
    final usedAssets = <String>{
      if (_resolveCategoryAsset(featured.group.name, featured.group.slug) != null)
        _resolveCategoryAsset(featured.group.name, featured.group.slug)!,
      for (final p in pinned)
        if (_resolveCategoryAsset(p.group.name, p.group.slug) != null)
          _resolveCategoryAsset(p.group.name, p.group.slug)!,
    };
    final unpinnedCurated = <_SubcategoryEntry>[];
    final unpinnedRemaining = <_SubcategoryEntry>[];
    for (final e in others.where((e) => !e.group.showOnHome)) {
      final asset = _resolveCategoryAsset(e.group.name, e.group.slug);
      if (asset != null && !usedAssets.contains(asset)) {
        usedAssets.add(asset);
        unpinnedCurated.add(e);
      } else {
        unpinnedRemaining.add(e);
      }
    }
    final unpinnedWithProducts = unpinnedRemaining
        .where((e) => e.products.isNotEmpty)
        .toList();
    final unpinnedEmpty = unpinnedRemaining
        .where((e) => e.products.isEmpty)
        .toList();
    final visibleOthers = [
      ...pinned,
      ...unpinnedCurated,
      ...unpinnedWithProducts,
      ...unpinnedEmpty,
    ].take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: "— SHOP BY CATEGORIES" + "Shop Products by Category" + "View All Categories ->"
        _staggeredReveal(
          index: 0,
          child: Row(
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
                        Container(width: 16, height: 2, color: _brandRed),
                        const SizedBox(width: 8),
                        Text(
                          'SHOP BY CATEGORIES',
                          style: GoogleFonts.mukta(
                            color: _brandRed,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'Shop Products by ',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 22 : 28,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              height: 1.15,
                            ),
                          ),
                          TextSpan(
                            text: 'Category',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 22 : 28,
                              fontWeight: FontWeight.w800,
                              color: _brandRed,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _isViewAllHovered = true),
                onExit: (_) => setState(() => _isViewAllHovered = false),
                child: InkWell(
                  onTap: widget.onViewAllCategories,
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.isMobile ? 10 : 14,
                      vertical: widget.isMobile ? 6 : 7,
                    ),
                    decoration: BoxDecoration(
                      color: _isViewAllHovered ? _brandRed : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _isViewAllHovered
                            ? _brandRed
                            : _brandRed.withValues(alpha: 0.4),
                      ),
                      boxShadow: _isViewAllHovered
                          ? [
                              BoxShadow(
                                color: _brandRed.withValues(alpha: 0.18),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.isMobile ? 'View All' : 'View All Categories',
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 12 : 13,
                            fontWeight: FontWeight.w700,
                            color: _isViewAllHovered ? Colors.white : _brandRed,
                          ),
                        ),
                        const SizedBox(width: 5),
                        AnimatedSlide(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          offset: _isViewAllHovered
                              ? const Offset(0.2, 0)
                              : Offset.zero,
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: _isViewAllHovered ? Colors.white : _brandRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: widget.isMobile ? 14 : 20),

        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 960;
            if (!isWide) {
              final gridItems = visibleOthers.length.isOdd
                  ? visibleOthers.take(visibleOthers.length - 1).toList()
                  : visibleOthers;
              final trailingWide =
                  visibleOthers.length.isOdd ? visibleOthers.last : null;

              return Column(
                children: [
                  _staggeredReveal(
                    index: 1,
                    child: _buildMobileFeaturedCard(featured),
                  ),
                  if (gridItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (int i = 0; i < gridItems.length; i += 2) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _staggeredReveal(
                              index: i + 2,
                              child: _buildMobileGridCard(gridItems[i]),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: i + 1 < gridItems.length
                                ? _staggeredReveal(
                                    index: i + 3,
                                    child:
                                        _buildMobileGridCard(gridItems[i + 1]),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ],
                  ],
                  if (trailingWide != null) ...[
                    const SizedBox(height: 10),
                    _staggeredReveal(
                      index: visibleOthers.length + 2,
                      child: _buildSubCard(
                        trailingWide,
                        gradient: const [Colors.white, Colors.white],
                        height: 118,
                      ),
                    ),
                  ],
                ],
              );
            }

            // Desktop Bento Grid: Left large Featured Card + Right 2x2 + 1 full-width bottom card
            final topFour = visibleOthers.take(4).toList();
            final bottomWide =
                visibleOthers.length > 4 ? visibleOthers[4] : null;
            final rightHeight = bottomWide != null ? 446.0 : 300.0;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: _staggeredReveal(
                    index: 1,
                    child: _buildFeaturedCard(featured, height: rightHeight),
                  ),
                ),
                if (visibleOthers.isNotEmpty) ...[
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 7,
                    child: Column(
                      children: [
                        if (topFour.isNotEmpty)
                          Row(
                            children: [
                              Expanded(
                                child: _staggeredReveal(
                                  index: 2,
                                  child: _buildSubCard(
                                    topFour[0],
                                    gradient: _cardGradients[0],
                                    height: 142,
                                  ),
                                ),
                              ),
                              if (topFour.length > 1) ...[
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _staggeredReveal(
                                    index: 3,
                                    child: _buildSubCard(
                                      topFour[1],
                                      gradient: _cardGradients[1],
                                      height: 142,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        if (topFour.length > 2) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _staggeredReveal(
                                  index: 4,
                                  child: _buildSubCard(
                                    topFour[2],
                                    gradient: _cardGradients[2],
                                    height: 142,
                                  ),
                                ),
                              ),
                              if (topFour.length > 3) ...[
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _staggeredReveal(
                                    index: 5,
                                    child: _buildSubCard(
                                      topFour[3],
                                      gradient: _cardGradients[3],
                                      height: 142,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                        if (bottomWide != null) ...[
                          const SizedBox(height: 14),
                          _staggeredReveal(
                            index: 6,
                            child: _buildSubCard(
                              bottomWide,
                              gradient: _cardGradients[4],
                              height: 134,
                              maxImages: 3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeaturedCard(_SubcategoryEntry entry, {required double height}) {
    final g = entry.group;
    final assetPath = _resolveCategoryAsset(g.name, g.slug);
    final imgs = entry.products
        .map((p) => p.imageUrl.trim())
        .where((u) => u.isNotEmpty)
        .take(3)
        .toList();

    return _AnimatedBentoCard(
      height: height,
      borderRadius: 20,
      padding: const EdgeInsets.all(24),
      gradientColors: const [Colors.white, Colors.white],
      defaultBorderColor: const Color(0xFFE5E7EB),
      hoverBorderColor: _brandRed.withValues(alpha: 0.35),
      onTap: () => widget.onSelectSubcategory(entry.parent.id, g.name),
      builder: (isHovered) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _brandRed.withValues(alpha: 0.18)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _brandRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'FEATURED CATEGORY',
                      style: GoogleFonts.mukta(
                        color: const Color(0xFF44403C),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedScale(
                scale: isHovered ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: CategoryIconBadge.hasAnyIcon(
                    categoryImageUrl: g.categoryImageUrl,
                    iconUrl: g.iconUrl,
                    iconEmoji: g.icon,
                  )
                      ? CategoryIconBadge(
                          categoryImageUrl: g.categoryImageUrl,
                          iconUrl: g.iconUrl,
                          iconEmoji: g.icon,
                          size: 24,
                          emojiSize: 18,
                          borderRadius: 6,
                        )
                      : const Icon(
                          Icons.category_rounded,
                          color: _brandRed,
                          size: 20,
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            g.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              color: const Color(0xFF111827),
              fontSize: widget.isMobile ? 22 : 26,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              entry.products.isNotEmpty
                  ? '${entry.parent.name} • ${entry.products.length} Products'
                  : entry.parent.name,
              style: GoogleFonts.mukta(
                color: const Color(0xFF57534E),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () =>
                widget.onSelectSubcategory(entry.parent.id, g.name),
            style: ElevatedButton.styleFrom(
              backgroundColor: _brandRed,
              foregroundColor: Colors.white,
              elevation: isHovered ? 3 : 0,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Explore ${g.name}',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSlide(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  offset: isHovered ? const Offset(0.22, 0) : Offset.zero,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: _brandRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedScale(
              scale: isHovered ? 1.05 : 1.0,
              alignment: Alignment.bottomCenter,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: assetPath != null
                  ? Center(
                      child: Transform.scale(
                        scale: 1.18,
                        child: Image.asset(
                          assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  : imgs.isNotEmpty
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: imgs.map((url) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: AppProductImage(
                              imageUrl: url,
                              fit: BoxFit.contain,
                              fallbackIcon: Icons.agriculture_rounded,
                              fallbackIconSize: 36,
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  : Center(
                      child: CategoryIconBadge.hasAnyIcon(
                        categoryImageUrl: g.categoryImageUrl,
                        iconUrl: g.iconUrl,
                        iconEmoji: g.icon,
                      )
                          ? CategoryIconBadge(
                              categoryImageUrl: g.categoryImageUrl,
                              iconUrl: g.iconUrl,
                              iconEmoji: g.icon,
                              size: 96,
                              emojiSize: 56,
                              borderRadius: 16,
                            )
                          : const Icon(
                              Icons.agriculture_rounded,
                              size: 72,
                              color: Color(0xFFB45309),
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubCard(
    _SubcategoryEntry entry, {
    required List<Color> gradient,
    required double height,
    int maxImages = 2,
  }) {
    final g = entry.group;
    final assetPath = _resolveCategoryAsset(g.name, g.slug);
    final imgs = entry.products
        .map((p) => p.imageUrl.trim())
        .where((u) => u.isNotEmpty)
        .take(maxImages)
        .toList();

    return _AnimatedBentoCard(
      height: height,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      gradientColors: gradient,
      defaultBorderColor: const Color(0xFFE5E7EB),
      hoverBorderColor: _brandRed.withValues(alpha: 0.35),
      onTap: () => widget.onSelectSubcategory(entry.parent.id, g.name),
      builder: (isHovered) => Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        color: const Color(0xFF111827),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        entry.products.isNotEmpty
                            ? '${entry.parent.name} • ${entry.products.length}'
                            : entry.parent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          color: const Color(0xFF57534E),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Shop Now',
                      style: GoogleFonts.mukta(
                        color: _brandRed,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      offset:
                          isHovered ? const Offset(0.25, 0) : Offset.zero,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: isHovered ? _brandRed : const Color(0xFFFEF2F2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: isHovered ? Colors.white : _brandRed,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: AnimatedScale(
              scale: isHovered ? 1.07 : 1.0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: assetPath != null
                  ? Center(
                      child: Transform.scale(
                        scale: 1.2,
                        child: Image.asset(
                          assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  : imgs.isNotEmpty
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: imgs.map((url) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: AppProductImage(
                              imageUrl: url,
                              fit: BoxFit.contain,
                              fallbackIcon: Icons.agriculture_rounded,
                              fallbackIconSize: 28,
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  : Align(
                      alignment: Alignment.centerRight,
                      child: CategoryIconBadge.hasAnyIcon(
                        categoryImageUrl: g.categoryImageUrl,
                        iconUrl: g.iconUrl,
                        iconEmoji: g.icon,
                      )
                          ? CategoryIconBadge(
                              categoryImageUrl: g.categoryImageUrl,
                              iconUrl: g.iconUrl,
                              iconEmoji: g.icon,
                              size: 56,
                              emojiSize: 36,
                              borderRadius: 12,
                            )
                          : const Icon(
                              Icons.agriculture_rounded,
                              size: 48,
                              color: Color(0xFF78716C),
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFeaturedCard(_SubcategoryEntry entry) {
    final g = entry.group;
    final assetPath = _resolveCategoryAsset(g.name, g.slug);
    final imgs = entry.products
        .map((p) => p.imageUrl.trim())
        .where((u) => u.isNotEmpty)
        .take(2)
        .toList();

    return _AnimatedBentoCard(
      height: 162,
      borderRadius: 16,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      gradientColors: const [Colors.white, Colors.white],
      defaultBorderColor: const Color(0xFFE5E7EB),
      hoverBorderColor: _brandRed.withValues(alpha: 0.35),
      onTap: () => widget.onSelectSubcategory(entry.parent.id, g.name),
      builder: (isHovered) => Row(
        children: [
          Expanded(
            flex: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _brandRed.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _brandRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'FEATURED',
                            style: GoogleFonts.mukta(
                              color: _brandRed,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      g.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        color: const Color(0xFF111827),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.products.isNotEmpty
                          ? '${entry.parent.name} • ${entry.products.length} Products'
                          : entry.parent.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        color: const Color(0xFF6B7280),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _brandRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Explore',
                        style: GoogleFonts.mukta(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 9,
            child: assetPath != null
                ? Center(
                    child: Transform.scale(
                      scale: 1.12,
                      child: Image.asset(
                        assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                : imgs.isNotEmpty
                    ? AppProductImage(
                        imageUrl: imgs.first,
                        fit: BoxFit.contain,
                        fallbackIcon: Icons.agriculture_rounded,
                        fallbackIconSize: 32,
                      )
                    : const Icon(
                        Icons.agriculture_rounded,
                        size: 48,
                        color: Color(0xFF9CA3AF),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileGridCard(_SubcategoryEntry entry) {
    final g = entry.group;
    final assetPath = _resolveCategoryAsset(g.name, g.slug);
    final imgs = entry.products
        .map((p) => p.imageUrl.trim())
        .where((u) => u.isNotEmpty)
        .take(1)
        .toList();

    return _AnimatedBentoCard(
      height: 176,
      borderRadius: 14,
      padding: EdgeInsets.zero,
      gradientColors: const [Colors.white, Colors.white],
      defaultBorderColor: const Color(0xFFE5E7EB),
      hoverBorderColor: _brandRed.withValues(alpha: 0.35),
      onTap: () => widget.onSelectSubcategory(entry.parent.id, g.name),
      builder: (isHovered) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: assetPath != null
                  ? Center(
                      child: Transform.scale(
                        scale: 1.12,
                        child: Image.asset(
                          assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  : imgs.isNotEmpty
                      ? Center(
                          child: AppProductImage(
                            imageUrl: imgs.first,
                            fit: BoxFit.contain,
                            fallbackIcon: Icons.agriculture_rounded,
                            fallbackIconSize: 28,
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.agriculture_rounded,
                            size: 36,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6)),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          color: const Color(0xFF111827),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        entry.products.isNotEmpty
                            ? '${entry.products.length} Products'
                            : entry.parent.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          color: const Color(0xFF6B7280),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF2F2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: _brandRed,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedBentoCard extends StatefulWidget {
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final List<Color> gradientColors;
  final Color defaultBorderColor;
  final Color hoverBorderColor;
  final VoidCallback onTap;
  final Widget Function(bool isHovered) builder;

  const _AnimatedBentoCard({
    required this.height,
    required this.borderRadius,
    required this.padding,
    required this.gradientColors,
    required this.defaultBorderColor,
    required this.hoverBorderColor,
    required this.onTap,
    required this.builder,
  });

  @override
  State<_AnimatedBentoCard> createState() => _AnimatedBentoCardState();
}

class _AnimatedBentoCardState extends State<_AnimatedBentoCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: widget.height,
          clipBehavior: Clip.antiAlias,
          transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              colors: widget.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: _isHovered
                  ? widget.hoverBorderColor
                  : widget.defaultBorderColor,
              width: _isHovered ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isHovered ? 0.10 : 0.04),
                blurRadius: _isHovered ? 22 : 12,
                offset: Offset(0, _isHovered ? 10 : 4),
              ),
            ],
          ),
          child: widget.builder(_isHovered),
        ),
      ),
    );
  }
}
