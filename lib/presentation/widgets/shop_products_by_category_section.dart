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
              // Heading matching Figma & HomeView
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

              // Full-Width View All Categories Pill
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
        Row(
          children: [
            Expanded(
              child: _buildGridTile(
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
              child: _buildGridTile(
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
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildGridTile(
                title: 'Plant Growth Regulators',
                subtitle: 'Plant Growth Support',
                imageUrl: '$_gcsBase/pgrs.png',
                gradient: const [Color(0xFFFAF3FD), Color(0xFFEDE0F7)],
                borderColor: const Color(0xFFE2CEEF),
                highlightArrow: true,
                onTap: () => _openTarget(['plant growth', 'pgr'], 'Plant Growth Regulators'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildGridTile(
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
        const SizedBox(height: 10),
        _buildWideBottomTile(),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: _buildFeaturedCard(compact: false)),
            const SizedBox(width: 14),
            Expanded(
              flex: 7,
              child: Row(
                children: [
                  Expanded(
                    child: _buildGridTile(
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
                    child: _buildGridTile(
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
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildGridTile(
                title: 'Plant Growth Regulators',
                subtitle: 'Plant Growth Support',
                imageUrl: '$_gcsBase/pgrs.png',
                gradient: const [Color(0xFFFAF3FD), Color(0xFFEDE0F7)],
                borderColor: const Color(0xFFE2CEEF),
                highlightArrow: true,
                onTap: () => _openTarget(['plant growth', 'pgr'], 'Plant Growth Regulators'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildGridTile(
                title: 'Fertilizers',
                subtitle: 'Crop Nutrition',
                imageUrl: '$_gcsBase/bio-pesticide.png',
                gradient: const [Color(0xFFF6FBEF), Color(0xFFE6F4D7)],
                borderColor: const Color(0xFFD5EBC0),
                onTap: () => _openTarget(['fertilizer'], 'Fertilizers'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(flex: 2, child: _buildWideBottomTile()),
          ],
        ),
      ],
    );
  }

  Widget _buildFeaturedCard({required bool compact}) {
    return InkWell(
      onTap: () => _openTarget(['insecticide'], 'Insecticides'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 18),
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
                      fontSize: compact ? 18 : 22,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1C1917),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Insect Pest Control',
                    style: GoogleFonts.mukta(
                      fontSize: compact ? 12 : 13.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF57534E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            const SizedBox(width: 10),
            Expanded(
              flex: 5,
              child: SizedBox(
                height: compact ? 115 : 155,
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

  Widget _buildGridTile({
    required String title,
    required String subtitle,
    required String imageUrl,
    required List<Color> gradient,
    required Color borderColor,
    required VoidCallback onTap,
    bool highlightArrow = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    height: 82,
                    child: AppProductImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1C1917),
                    height: 1.2,
                  ),
                ),
                Text(
                  subtitle,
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
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: highlightArrow ? _brandRed : Colors.white,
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
                  size: 14,
                  color: highlightArrow ? Colors.white : _brandRed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideBottomTile() {
    return InkWell(
      onTap: () => _openTarget(['npk', 'water soluble'], 'NPK Fertilizers'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3DEC6)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFEF7EE), Color(0xFFFBE7D0)],
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 112,
              height: 84,
              child: AppProductImage(
                imageUrl: '$_gcsBase/npk.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'NPK Fertilizers',
                    style: GoogleFonts.mukta(
                      fontSize: 15.5,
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
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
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
    );
  }
}
