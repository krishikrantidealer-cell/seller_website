import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';
import 'app_product_image.dart';

class ShopProductsByCategorySection extends StatelessWidget {
  final List<CategoryItem> categories;
  final bool isMobile;
  final void Function(String categoryId, String? subcategory) onSelectCategory;
  final VoidCallback onViewAllCategories;

  const ShopProductsByCategorySection({
    super.key,
    required this.categories,
    required this.isMobile,
    required this.onSelectCategory,
    required this.onViewAllCategories,
  });

  static const String _gcsBase =
      'https://storage.googleapis.com/sellerhub-prod-media-us/shop-by-category';
  static const Color _brandRed = Color(0xFFC81E1E);

  void _openTarget(List<String> keywords, String fallbackName) {
    for (final cat in categories) {
      final catLower = cat.name.toLowerCase();
      if (keywords.any(catLower.contains)) {
        onSelectCategory(cat.id, null);
        return;
      }
      for (final sub in cat.subcategories) {
        final subLower = sub.toLowerCase();
        if (keywords.any(subLower.contains)) {
          onSelectCategory(cat.id, sub);
          return;
        }
      }
    }
    onSelectCategory(fallbackName, null);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 20,
        vertical: isMobile ? 8 : 14,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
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
                        fontSize: isMobile ? 21 : 27,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111827),
                        height: 1.15,
                      ),
                    ),
                    TextSpan(
                      text: 'Category',
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 21 : 27,
                        fontWeight: FontWeight.w800,
                        color: _brandRed,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isMobile ? 12 : 18),

              if (isMobile) _buildMobileLayout() else _buildDesktopLayout(),

              SizedBox(height: isMobile ? 12 : 16),

              SizedBox(
                width: double.infinity,
                height: isMobile ? 44 : 46,
                child: OutlinedButton(
                  onPressed: onViewAllCategories,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE7D8D5), width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'View All Categories',
                        style: GoogleFonts.mukta(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFA61E22),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: Color(0xFFA61E22),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildFeaturedCard(compact: true),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Fungicides',
                  subtitle: 'Fungal Disease Control',
                  imageUrl: '$_gcsBase/fungicides.png',
                  gradient: const [Color(0xFFF3F8FF), Color(0xFFDCEBFC)],
                  borderColor: const Color(0xFFCDE0FA),
                  onTap: () => _openTarget(['fungicide'], 'Fungicides'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Bio Products',
                  subtitle: 'Biological Solutions',
                  imageUrl: '$_gcsBase/bio-products.png',
                  gradient: const [Color(0xFFF3FBF4), Color(0xFFDDF3E0)],
                  borderColor: const Color(0xFFCBEAD0),
                  onTap: () => _openTarget(['bio product', 'bio-product', 'bio'], 'Bio Products'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Plant Growth Regulators',
                  subtitle: 'Plant Growth Support',
                  imageUrl: '$_gcsBase/pgrs.png',
                  gradient: const [Color(0xFFFAF3FD), Color(0xFFEDE0F7)],
                  borderColor: const Color(0xFFE2CEEF),
                  onTap: () => _openTarget(['plant growth', 'pgr'], 'Plant Growth Regulators'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Fertilizers',
                  subtitle: 'Crop Nutrition',
                  imageUrl: '$_gcsBase/bio-pesticide.png',
                  gradient: const [Color(0xFFF6FBEF), Color(0xFFE6F4D7)],
                  borderColor: const Color(0xFFD5EBC0),
                  onTap: () => _openTarget(['fertilizer'], 'Fertilizers'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _HoverWideBottomTile(
          imageUrl: '$_gcsBase/npk.png',
          onTap: () => _openTarget(['npk', 'water soluble'], 'NPK Fertilizers'),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _buildFeaturedCard(compact: false)),
              const SizedBox(width: 14),
              Expanded(
                flex: 7,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _HoverCategoryTile(
                        title: 'Fungicides',
                        subtitle: 'Fungal Disease Control',
                        imageUrl: '$_gcsBase/fungicides.png',
                        gradient: const [Color(0xFFF3F8FF), Color(0xFFDCEBFC)],
                        borderColor: const Color(0xFFCDE0FA),
                        onTap: () => _openTarget(['fungicide'], 'Fungicides'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _HoverCategoryTile(
                        title: 'Bio Products',
                        subtitle: 'Biological Solutions',
                        imageUrl: '$_gcsBase/bio-products.png',
                        gradient: const [Color(0xFFF3FBF4), Color(0xFFDDF3E0)],
                        borderColor: const Color(0xFFCBEAD0),
                        onTap: () => _openTarget(['bio product', 'bio-product', 'bio'], 'Bio Products'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Plant Growth Regulators',
                  subtitle: 'Plant Growth Support',
                  imageUrl: '$_gcsBase/pgrs.png',
                  gradient: const [Color(0xFFFAF3FD), Color(0xFFEDE0F7)],
                  borderColor: const Color(0xFFE2CEEF),
                  onTap: () => _openTarget(['plant growth', 'pgr'], 'Plant Growth Regulators'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _HoverCategoryTile(
                  title: 'Fertilizers',
                  subtitle: 'Crop Nutrition',
                  imageUrl: '$_gcsBase/bio-pesticide.png',
                  gradient: const [Color(0xFFF6FBEF), Color(0xFFE6F4D7)],
                  borderColor: const Color(0xFFD5EBC0),
                  onTap: () => _openTarget(['fertilizer'], 'Fertilizers'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: _HoverWideBottomTile(
                  imageUrl: '$_gcsBase/npk.png',
                  onTap: () => _openTarget(['npk', 'water soluble'], 'NPK Fertilizers'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedCard({required bool compact}) {
    return InkWell(
      onTap: () => _openTarget(['insecticide'], 'Insecticides'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          compact ? 14 : 20,
          compact ? 14 : 18,
          compact ? 8 : 14,
          compact ? 14 : 18,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3CAC5)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF5F4), Color(0xFFFADCD9)],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: _brandRed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'FEATURED CATEGORY',
                      style: GoogleFonts.mukta(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Insecticides',
                    style: GoogleFonts.mukta(
                      fontSize: compact ? 19 : 23,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1C1917),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Insect Pest Control',
                    style: GoogleFonts.mukta(
                      fontSize: compact ? 12.5 : 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF57534E),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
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
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: compact ? 148 : 178,
                child: AppProductImage(
                  imageUrl: '$_gcsBase/insecticides.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? _brandRed.withValues(alpha: 0.45) : widget.borderColor,
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.gradient,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Center(
                    child: AnimatedScale(
                      scale: _hovered ? 1.05 : 1.0,
                      duration: const Duration(milliseconds: 160),
                      child: SizedBox(
                        height: 112,
                        width: double.infinity,
                        child: AppProductImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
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
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered ? _brandRed.withValues(alpha: 0.45) : const Color(0xFFF3DEC6),
              width: _hovered ? 1.4 : 1.0,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFEF7EE), Color(0xFFFBE7D0)],
            ),
          ),
          child: Row(
            children: [
              AnimatedScale(
                scale: _hovered ? 1.05 : 1.0,
                duration: const Duration(milliseconds: 160),
                child: SizedBox(
                  width: 136,
                  height: 102,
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
      ),
    );
  }
}
