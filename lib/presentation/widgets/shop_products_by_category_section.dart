import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';
import 'app_product_image.dart';
import 'view_all_pill_button.dart';

class ShopProductsByCategorySection extends StatelessWidget {
  final List<CategoryItem> categories;
  final List<ProductItem> allProducts;
  final bool isMobile;
  final void Function(String categoryId, String? subcategory) onSelectCategory;
  final VoidCallback onViewAllCategories;

  const ShopProductsByCategorySection({
    super.key,
    required this.categories,
    this.allProducts = const [],
    required this.isMobile,
    required this.onSelectCategory,
    required this.onViewAllCategories,
  });

  static const String _gcsBase =
      'https://storage.googleapis.com/sellerhub-prod-media-us/shop-by-category';
  static const String _v = '?v=3';
  static const Color _brandRed = Color(0xFFC81E1E);

  bool _groupHasProducts(CategoryGroup g) {
    if (allProducts.isEmpty) return true;
    final gId = g.id?.trim().toLowerCase() ?? '';
    final gName = g.name.trim().toLowerCase();
    return allProducts.any((p) {
      final byId = gId.isNotEmpty &&
          (p.categoryId?.trim().toLowerCase() == gId ||
              p.subCategoryIds.any((id) => id.trim().toLowerCase() == gId));
      final byName = p.category.trim().toLowerCase() == gName;
      return byId || byName;
    });
  }

  void _openMatched(
    bool Function(String lowerName) match,
    String fallbackName, {
    bool preferRoot = false,
  }) {
    if (preferRoot) {
      for (final cat in categories) {
        if (match(cat.name.trim().toLowerCase())) {
          onSelectCategory(cat.id, null);
          return;
        }
      }
    }

    CategoryItem? firstCat;
    CategoryGroup? firstGroup;
    for (final cat in categories) {
      for (final g in cat.groups) {
        if (!match(g.name.trim().toLowerCase())) continue;
        firstCat ??= cat;
        firstGroup ??= g;
        if (_groupHasProducts(g)) {
          onSelectCategory(cat.id, g.name);
          return;
        }
      }
    }

    if (firstCat != null && firstGroup != null) {
      onSelectCategory(firstCat.id, firstGroup.name);
      return;
    }

    for (final cat in categories) {
      if (match(cat.name.trim().toLowerCase())) {
        onSelectCategory(cat.id, null);
        return;
      }
    }
    onSelectCategory(fallbackName, null);
  }

  void _openInsecticides() => _openMatched(
        (n) => n.contains('insecticid') && !n.contains('bio'),
        'Insecticides',
      );

  void _openFungicides() => _openMatched(
        (n) => n.contains('fungicid') && !n.contains('bio'),
        'Fungicides',
      );

  void _openBioProducts() => _openMatched(
        (n) =>
            n.contains('bio pesticide') ||
            n.contains('bio fertilizer') ||
            n.contains('bio fertlizer') ||
            n.contains('bio fungicide') ||
            n.contains('bio product'),
        'Bio Products',
      );

  void _openPgr() => _openMatched(
        (n) => n.contains('plant growth') || n.contains('pgr'),
        'Plant Growth Regulators',
      );

  void _openFertilizers() => _openMatched(
        (n) => n == 'fertilizers' || n == 'fertilizer',
        'Fertilizers',
        preferRoot: true,
      );

  void _openNpk() => _openMatched(
        (n) => n.contains('water soluble') || n.contains('npk'),
        'Water Soluble Fertilizers',
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 8 : 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                fontSize: isMobile ? 11 : 12,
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
                                  fontSize: isMobile ? 21 : 32,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF111827),
                                  height: 1.15,
                                ),
                              ),
                              TextSpan(
                                text: 'Category',
                                style: GoogleFonts.mukta(
                                  fontSize: isMobile ? 21 : 32,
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
                  if (!isMobile)
                    _DesktopViewAllButton(onTap: onViewAllCategories),
                ],
              ),
              SizedBox(height: isMobile ? 12 : 20),

              if (isMobile) _buildMobileLayout() else _buildDesktopLayout(),

              if (isMobile) ...[
                const SizedBox(height: 12),
                Center(
                  child: ViewAllPillButton(
                    label: 'View All Categories',
                    isMobile: true,
                    onTap: onViewAllCategories,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _MobileFeaturedCard(
          imageUrl: '$_gcsBase/insecticides.png$_v',
          onTap: _openInsecticides,
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Fungicides',
                  subtitle: 'Fungal Disease Control',
                  imageUrl: '$_gcsBase/fungicides.png$_v',
                  gradient: const [Color(0xFFF3F8FF), Color(0xFFDCEBFC)],
                  borderColor: const Color(0xFFCDE0FA),
                  onTap: _openFungicides,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Bio Products',
                  subtitle: 'Biological Solutions',
                  imageUrl: '$_gcsBase/bio-products.png$_v',
                  gradient: const [Color(0xFFF3FBF4), Color(0xFFDDF3E0)],
                  borderColor: const Color(0xFFCBEAD0),
                  onTap: _openBioProducts,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Plant Growth Regulators',
                  subtitle: 'Plant Growth Support',
                  imageUrl: '$_gcsBase/pgrs.png$_v',
                  gradient: const [Color(0xFFFAF3FD), Color(0xFFEDE0F7)],
                  borderColor: const Color(0xFFE2CEEF),
                  onTap: _openPgr,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Fertilizers',
                  subtitle: 'Crop Nutrition',
                  imageUrl: '$_gcsBase/bio-pesticide.png$_v',
                  gradient: const [Color(0xFFF6FBEF), Color(0xFFE6F4D7)],
                  borderColor: const Color(0xFFD5EBC0),
                  onTap: _openFertilizers,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _HoverWideBottomTile(
          imageUrl: '$_gcsBase/npk.png$_v',
          onTap: _openNpk,
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left tall Featured Insecticides card (~38% width)
          Expanded(
            flex: 38,
            child: _DesktopFeaturedInsecticidesCard(
              imageUrl: '$_gcsBase/insecticides.png$_v',
              onTap: _openInsecticides,
            ),
          ),
          const SizedBox(width: 16),
          // Right 3-row Bento grid (~62% width)
          Expanded(
            flex: 62,
            child: Column(
              children: [
                // Row 1: Fungicides + Fertilizers
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _DesktopCategoryCard(
                          title: 'Fungicides',
                          subtitle: 'Fungal Disease Control',
                          badgeIcon: Icons.shield_outlined,
                          badgeColor: const Color(0xFF15803D),
                          imageUrl: '$_gcsBase/fungicides.png$_v',
                          gradient: const [
                            Color(0xFFF5FBF6),
                            Color(0xFFE0F3E3),
                          ],
                          borderColor: const Color(0xFFCDE8D1),
                          onTap: _openFungicides,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DesktopCategoryCard(
                          title: 'Fertilizers',
                          subtitle: 'Crop Nutrition',
                          badgeIcon: Icons.wb_sunny_outlined,
                          badgeColor: const Color(0xFFB45309),
                          imageUrl: '$_gcsBase/bio-pesticide.png$_v',
                          gradient: const [
                            Color(0xFFFFFAF2),
                            Color(0xFFF7E4C9),
                          ],
                          borderColor: const Color(0xFFEFD6B5),
                          onTap: _openFertilizers,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Row 2: Bio Products + Plant Growth Regulators (PGR)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _DesktopCategoryCard(
                          title: 'Bio Products',
                          subtitle: 'Biological Solutions',
                          badgeIcon: Icons.eco_outlined,
                          badgeColor: const Color(0xFF15803D),
                          imageUrl: '$_gcsBase/bio-products.png$_v',
                          gradient: const [
                            Color(0xFFF4FBF5),
                            Color(0xFFDEF2E1),
                          ],
                          borderColor: const Color(0xFFCBE7CF),
                          onTap: _openBioProducts,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _DesktopCategoryCard(
                          title: 'Plant Growth\nRegulators (PGR)',
                          subtitle: 'Plant Growth Support',
                          badgeIcon: Icons.trending_up_rounded,
                          badgeColor: const Color(0xFF9F1239),
                          imageUrl: '$_gcsBase/pgrs.png$_v',
                          gradient: const [
                            Color(0xFFFEF4F5),
                            Color(0xFFF9DFE3),
                          ],
                          borderColor: const Color(0xFFF1CDD3),
                          onTap: _openPgr,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Row 3: Wide NPK Fertilizers card
                SizedBox(
                  height: 164,
                  child: _DesktopWideBottomCard(
                    imageUrl: '$_gcsBase/npk.png$_v',
                    onTap: _openNpk,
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

class _MobileFeaturedCard extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;

  const _MobileFeaturedCard({
    required this.imageUrl,
    required this.onTap,
  });

  @override
  State<_MobileFeaturedCard> createState() => _MobileFeaturedCardState();
}

class _MobileFeaturedCardState extends State<_MobileFeaturedCard>
    with SingleTickerProviderStateMixin {
  static const Color _brandRed = Color(0xFFC81E1E);
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF3CAC5)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8F7), Color(0xFFFADCD9)],
          ),
          boxShadow: [
            BoxShadow(
              color: _brandRed.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 8,
              right: 10,
              width: 88,
              height: 88,
              child: CustomPaint(
                painter: _BentoDotGridPainter(
                  color: _brandRed.withValues(alpha: 0.09),
                  spacing: 11,
                  radius: 1.2,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, _) {
                final t = _pulseCtrl.value;
                return Positioned(
                  right: -20,
                  bottom: -24,
                  child: Container(
                    width: 170 + (t * 14),
                    height: 170 + (t * 14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.55 + (t * 0.2)),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              right: -26,
              bottom: -20,
              child: Container(
                width: 155,
                height: 155,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.50),
                    width: 1.0,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _brandRed,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'FEATURED CATEGORY',
                            style: GoogleFonts.mukta(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Insecticides',
                          style: GoogleFonts.mukta(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1C1917),
                            height: 1.12,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Insect Pest Control',
                          style: GoogleFonts.mukta(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF57534E),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _brandRed,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Shop Insecticides',
                                style: GoogleFonts.mukta(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 13.5,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 7,
                    child: Center(
                      child: SizedBox(
                        height: 118,
                        child: AppProductImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.contain,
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
    );
  }
}

class _DesktopViewAllButton extends StatefulWidget {
  final VoidCallback onTap;

  const _DesktopViewAllButton({required this.onTap});

  @override
  State<_DesktopViewAllButton> createState() => _DesktopViewAllButtonState();
}

class _DesktopViewAllButtonState extends State<_DesktopViewAllButton> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: _hovered ? _brandRed : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _hovered ? _brandRed : const Color(0xFFD9B2B2),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All Categories',
                style: GoogleFonts.mukta(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _hovered ? Colors.white : _brandRed,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: _hovered ? Colors.white : _brandRed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopFeaturedInsecticidesCard extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;

  const _DesktopFeaturedInsecticidesCard({
    required this.imageUrl,
    required this.onTap,
  });

  @override
  State<_DesktopFeaturedInsecticidesCard> createState() =>
      _DesktopFeaturedInsecticidesCardState();
}

class _DesktopFeaturedInsecticidesCardState
    extends State<_DesktopFeaturedInsecticidesCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFEED3A5),
              width: _hovered ? 1.5 : 1.0,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFCF6), Color(0xFFF3D5A3)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD97706)
                    .withValues(alpha: _hovered ? 0.16 : 0.06),
                blurRadius: _hovered ? 24 : 12,
                offset: Offset(0, _hovered ? 10 : 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle dot-grid pattern in upper-right matching Figma
              Positioned(
                top: 20,
                right: 18,
                width: 140,
                height: 140,
                child: CustomPaint(
                  painter: _BentoDotGridPainter(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    spacing: 14,
                    radius: 1.5,
                  ),
                ),
              ),
              // Warm radial spotlight behind the product bottles
              Positioned(
                right: -30,
                bottom: -30,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  width: _hovered ? 340 : 300,
                  height: _hovered ? 340 : 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: _hovered ? 0.65 : 0.45),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Subtle concentric arc rings matching Figma
              Positioned(
                right: -60,
                bottom: 40,
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.52),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -20,
                bottom: 80,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 24, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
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
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedScale(
                          scale: _hovered ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _hovered ? _brandRed : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.bug_report_outlined,
                              color: _hovered ? Colors.white : _brandRed,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Insecticides',
                      style: GoogleFonts.mukta(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C1917),
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.pest_control_outlined,
                            size: 14,
                            color: _brandRed,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Insect Pest Control',
                            style: GoogleFonts.mukta(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF44403C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: _hovered
                            ? const Color(0xFFA61717)
                            : _brandRed,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: _brandRed.withValues(alpha: 0.28),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Explore Insecticides',
                            style: GoogleFonts.mukta(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: _brandRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Center(
                        child: AnimatedSlide(
                          offset: Offset(0, _hovered ? -0.03 : 0),
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: AnimatedScale(
                            scale: _hovered ? 1.06 : 1.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: SizedBox(
                              width: double.infinity,
                              height: 270,
                              child: AppProductImage(
                                imageUrl: widget.imageUrl,
                                fit: BoxFit.contain,
                              ),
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
      ),
    );
  }
}

class _DesktopCategoryCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData badgeIcon;
  final Color badgeColor;
  final String imageUrl;
  final List<Color> gradient;
  final Color borderColor;
  final VoidCallback onTap;

  const _DesktopCategoryCard({
    required this.title,
    required this.subtitle,
    required this.badgeIcon,
    required this.badgeColor,
    required this.imageUrl,
    required this.gradient,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_DesktopCategoryCard> createState() => _DesktopCategoryCardState();
}

class _DesktopCategoryCardState extends State<_DesktopCategoryCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : widget.borderColor,
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.09 : 0.035),
                blurRadius: _hovered ? 18 : 8,
                offset: Offset(0, _hovered ? 8 : 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle dot pattern & radial glow behind product image
              Positioned(
                top: 10,
                right: 12,
                width: 96,
                height: 84,
                child: CustomPaint(
                  painter: _BentoDotGridPainter(
                    color: widget.badgeColor.withValues(alpha: 0.10),
                    spacing: 12,
                    radius: 1.25,
                  ),
                ),
              ),
              Positioned(
                right: -28,
                bottom: -28,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.60),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 16, 16),
                child: Row(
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
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1C1917),
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.badgeIcon,
                                size: 13,
                                color: widget.badgeColor,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  widget.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.mukta(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF44403C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Shop Now',
                          style: GoogleFonts.mukta(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _brandRed,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _hovered ? _brandRed : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: _hovered ? Colors.white : _brandRed,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 9,
                child: AnimatedSlide(
                  offset: Offset(0, _hovered ? -0.04 : 0),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: _hovered ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: SizedBox(
                      height: 126,
                      child: AppProductImage(
                        imageUrl: widget.imageUrl,
                        fit: BoxFit.contain,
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
      ),
    );
  }
}

class _DesktopWideBottomCard extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;

  const _DesktopWideBottomCard({
    required this.imageUrl,
    required this.onTap,
  });

  @override
  State<_DesktopWideBottomCard> createState() => _DesktopWideBottomCardState();
}

class _DesktopWideBottomCardState extends State<_DesktopWideBottomCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFC9E0FA),
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF3F8FE), Color(0xFFDCEBFC)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.09 : 0.035),
                blurRadius: _hovered ? 18 : 8,
                offset: Offset(0, _hovered ? 8 : 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 10,
                right: 16,
                width: 180,
                height: 90,
                child: CustomPaint(
                  painter: _BentoDotGridPainter(
                    color: const Color(0xFF1D4ED8).withValues(alpha: 0.09),
                    spacing: 13,
                    radius: 1.25,
                  ),
                ),
              ),
              Positioned(
                right: 40,
                bottom: -35,
                child: Container(
                  width: 220,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.65),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NPK Fertilizers',
                        style: GoogleFonts.mukta(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1C1917),
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.science_outlined,
                              size: 13,
                              color: Color(0xFF1D4ED8),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Balanced NPK Nutrition',
                              style: GoogleFonts.mukta(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF44403C),
                              ),
                            ),
                          ],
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
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: _brandRed,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _hovered ? _brandRed : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: _hovered ? Colors.white : _brandRed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              AnimatedSlide(
                offset: Offset(0, _hovered ? -0.04 : 0),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: AnimatedScale(
                  scale: _hovered ? 1.07 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: SizedBox(
                    width: 260,
                    height: 128,
                    child: AppProductImage(
                      imageUrl: widget.imageUrl,
                      fit: BoxFit.contain,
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
      ),
    );
  }
}

class _BentoDotGridPainter extends CustomPainter {
  final Color color;
  final double spacing;
  final double radius;

  const _BentoDotGridPainter({
    required this.color,
    required this.spacing,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double y = radius; y < size.height; y += spacing) {
      for (double x = radius; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BentoDotGridPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.spacing != spacing ||
        oldDelegate.radius != radius;
  }
}

class _HoverCategoryTile extends StatefulWidget {
  final String title;
  final String subtitle;
  final String imageUrl;
  final List<Color> gradient;
  final Color borderColor;
  final VoidCallback onTap;

  const _HoverCategoryTile({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.gradient,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_HoverCategoryTile> createState() => _HoverCategoryTileState();
}

class _HoverCategoryTileState extends State<_HoverCategoryTile> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : widget.borderColor,
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.07 : 0.025),
                blurRadius: _hovered ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 6,
                left: 8,
                width: 68,
                height: 54,
                child: CustomPaint(
                  painter: _BentoDotGridPainter(
                    color: Colors.black.withValues(alpha: 0.045),
                    spacing: 10,
                    radius: 1.1,
                  ),
                ),
              ),
              Positioned.fill(
                child: Align(
                  alignment: const Alignment(0, -0.25),
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.72),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                          child: Align(
                            alignment: Alignment.center,
                            child: AnimatedScale(
                              scale: _hovered ? 1.05 : 1.0,
                              duration: const Duration(milliseconds: 160),
                              child: SizedBox(
                                height: 84,
                                width: double.infinity,
                                child: AppProductImage(
                                  imageUrl: widget.imageUrl,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1C1917),
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF57534E),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 0,
                right: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _hovered ? _brandRed : Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: _hovered ? Colors.white : _brandRed,
                    ),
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
  }
}

class _HoverWideBottomTile extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;

  const _HoverWideBottomTile({
    required this.imageUrl,
    required this.onTap,
  });

  @override
  State<_HoverWideBottomTile> createState() => _HoverWideBottomTileState();
}

class _HoverWideBottomTileState extends State<_HoverWideBottomTile> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFF3DEC6),
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFEF7EE), Color(0xFFFBE7D0)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.07 : 0.025),
                blurRadius: _hovered ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 6,
                right: 12,
                width: 96,
                height: 54,
                child: CustomPaint(
                  painter: _BentoDotGridPainter(
                    color: const Color(0xFFD97706).withValues(alpha: 0.09),
                    spacing: 10,
                    radius: 1.1,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: -10,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.72),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    AnimatedScale(
                      scale: _hovered ? 1.05 : 1.0,
                      duration: const Duration(milliseconds: 160),
                      child: SizedBox(
                        width: 110,
                        height: 64,
                        child: AppProductImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'NPK Fertilizers',
                      style: GoogleFonts.mukta(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C1917),
                        height: 1.2,
                      ),
                    ),
                    Text(
                      'Balanced NPK Nutrition',
                      style: GoogleFonts.mukta(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF57534E),
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _hovered ? _brandRed : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: _hovered ? Colors.white : _brandRed,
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
  }
}
