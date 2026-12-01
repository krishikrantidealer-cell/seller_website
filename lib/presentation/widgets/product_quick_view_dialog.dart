import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/wishlist_state.dart';
import 'app_product_image.dart';

/// Industry-standard Quick View modal triggered from the hover pill on
/// [ProductCard], featuring the Figma studio backdrop, variant selector,
/// Add to Cart, and View Full Details navigation.
class ProductQuickViewDialog extends StatefulWidget {
  final ProductItem product;
  final ProductVariant? initialVariant;
  final VoidCallback onViewFullDetails;

  const ProductQuickViewDialog({
    super.key,
    required this.product,
    this.initialVariant,
    required this.onViewFullDetails,
  });

  static Future<void> show(
    BuildContext context, {
    required ProductItem product,
    ProductVariant? initialVariant,
    required VoidCallback onViewFullDetails,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => ProductQuickViewDialog(
        product: product,
        initialVariant: initialVariant,
        onViewFullDetails: onViewFullDetails,
      ),
    );
  }

  @override
  State<ProductQuickViewDialog> createState() => _ProductQuickViewDialogState();
}

class _ProductQuickViewDialogState extends State<ProductQuickViewDialog> {
  static const Color _brandRed = Color(0xFFC81E1E);

  late ProductVariant _selectedVariant;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.initialVariant ?? widget.product.defaultVariant;
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final isMobile = screenW < 720;
    final variants = widget.product.variants.isNotEmpty
        ? widget.product.variants
        : [widget.product.defaultVariant];
    final discount = _selectedVariant.discountPercent;
    final savings = (_selectedVariant.printedMrp - _selectedVariant.displayRate)
        .clamp(0.0, double.infinity);
    final brandLabel = (widget.product.brandName.isNotEmpty
            ? widget.product.brandName
            : widget.product.vendor)
        .trim()
        .toUpperCase();

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: 20,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 800,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: isMobile
            ? SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStudioPanel(height: 230, isMobile: true),
                    _buildDetailsPanel(
                      variants: variants,
                      discount: discount,
                      savings: savings,
                      brandLabel: brandLabel,
                      isMobile: true,
                    ),
                  ],
                ),
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 4,
                      child: _buildStudioPanel(height: 460, isMobile: false),
                    ),
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        child: _buildDetailsPanel(
                          variants: variants,
                          discount: discount,
                          savings: savings,
                          brandLabel: brandLabel,
                          isMobile: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStudioPanel({required double height, required bool isMobile}) {
    return Container(
      height: isMobile ? height : null,
      constraints: BoxConstraints(minHeight: isMobile ? height : 420),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF0EE), Color(0xFFF3CAC5)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Center Radial Glow (#FFFFFF 92%)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xEBFFFFFF), Color(0x00FFFFFF)],
                center: Alignment(0, -0.02),
                radius: 0.78,
              ),
            ),
          ),
          // Studio Podium (#FFFFFF 70%)
          Positioned(
            left: 0,
            right: 0,
            bottom: isMobile ? 16 : 38,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.66,
                child: Container(
                  height: isMobile ? 16 : 22,
                  decoration: BoxDecoration(
                    color: const Color(0xB3FFFFFF),
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(160, 24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF262625).withValues(alpha: 0.14),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Product Bottle / Pack
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              isMobile ? 20 : 36,
              24,
              isMobile ? 26 : 52,
            ),
            child: AppProductImage(
              imageUrl: widget.product.imageUrl,
              fallbackUrls: widget.product.imageUrls,
              fit: BoxFit.contain,
              fallbackIcon: Icons.agriculture_rounded,
              fallbackIconSize: 64,
            ),
          ),
          // Wishlist Heart (Top Left)
          Positioned(
            top: 14,
            left: 14,
            child: ListenableBuilder(
              listenable: WishlistController.instance,
              builder: (context, _) {
                final isLiked =
                    WishlistController.instance.isLiked(widget.product.id);
                return InkWell(
                  onTap: () =>
                      WishlistController.instance.toggleWishlist(widget.product),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 18,
                      color: isLiked ? _brandRed : const Color(0xFF64748B),
                    ),
                  ),
                );
              },
            ),
          ),
          if (isMobile)
            Positioned(
              top: 12,
              right: 12,
              child: _buildCloseButton(),
            ),
        ],
      ),
    );
  }

  Widget _buildCloseButton() {
    return InkWell(
      onTap: () => Navigator.of(context).pop(),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Icon(
          Icons.close_rounded,
          size: 18,
          color: Color(0xFF334155),
        ),
      ),
    );
  }

  Widget _buildDetailsPanel({
    required List<ProductVariant> variants,
    required int discount,
    required double savings,
    required String brandLabel,
    required bool isMobile,
  }) {
    final p = widget.product;
    final hasTech = p.technicalName.trim().isNotEmpty;
    final hasCat = p.category.trim().isNotEmpty;
    final hasDesc = (p.description ?? '').trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  brandLabel.isNotEmpty ? brandLabel : 'EBS KRISHI DUKAAN',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              if (!isMobile) _buildCloseButton(),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            p.title,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
              height: 1.15,
            ),
          ),
          if (hasTech) ...[
            const SizedBox(height: 2),
            Text(
              p.technicalName,
              style: GoogleFonts.mukta(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Category & Pack Range Pills
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (hasCat)
                _InfoChip(
                  icon: Icons.science_outlined,
                  label: p.category,
                  bgColor: const Color(0xFFFEF2F2),
                  textColor: _brandRed,
                ),
              _InfoChip(
                icon: Icons.inventory_2_outlined,
                label: '${variants.length} Pack ${variants.length == 1 ? 'Option' : 'Options'}',
                bgColor: const Color(0xFFF8FAFC),
                textColor: const Color(0xFF475569),
              ),
            ],
          ),

          if (hasTech || hasCat) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (hasTech)
                  Expanded(
                    child: _SpecMiniBox(
                      label: 'ACTIVE INGREDIENT',
                      value: p.technicalName,
                    ),
                  ),
                if (hasTech && hasCat) const SizedBox(width: 8),
                if (hasCat)
                  Expanded(
                    child: _SpecMiniBox(
                      label: 'CATEGORY',
                      value: p.category,
                    ),
                  ),
              ],
            ),
          ],

          if (hasDesc) ...[
            const SizedBox(height: 12),
            Text(
              p.description!.trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: 13,
                color: const Color(0xFF475569),
                height: 1.35,
              ),
            ),
          ],

          const SizedBox(height: 14),
          Text(
            'SELECT PACK SIZE',
            style: GoogleFonts.mukta(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: variants.map((v) {
              final isSel = v.id == _selectedVariant.id;
              return InkWell(
                onTap: () => setState(() => _selectedVariant = v),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFFFEF2F2) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSel ? _brandRed : const Color(0xFFE2E8F0),
                      width: isSel ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            v.label,
                            style: GoogleFonts.mukta(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isSel
                                  ? _brandRed
                                  : const Color(0xFF111827),
                            ),
                          ),
                          if (isSel) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: _brandRed,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '₹${v.displayRate.toInt()}',
                        style: GoogleFonts.mukta(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isSel
                              ? _brandRed
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Price Row
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                '₹${_selectedVariant.displayRate.toInt()}',
                style: GoogleFonts.mukta(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  height: 1.0,
                ),
              ),
              if (_selectedVariant.printedMrp > _selectedVariant.displayRate)
                Text(
                  'MRP ₹${_selectedVariant.printedMrp.toInt()}',
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    decoration: TextDecoration.lineThrough,
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (discount > 0)
                Text(
                  '$discount% off',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _brandRed,
                  ),
                ),
              if (savings > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Save ₹${savings.toInt()}',
                    style: GoogleFonts.mukta(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF15803D),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // CTA Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    CartController.instance.addItem(
                      widget.product,
                      _selectedVariant,
                    );
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppColors.primaryDarkGreen,
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                          '${widget.product.title} (${_selectedVariant.label}) added to cart',
                          style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_cart_outlined, size: 17),
                  label: Text(
                    'Add to Cart',
                    style: GoogleFonts.mukta(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onViewFullDetails();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF111827),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'View full details',
                        style: GoogleFonts.mukta(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 15),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: Color(0xFF94A3B8),
              ),
              const SizedBox(width: 5),
              Text(
                'Read the product label before use.',
                style: GoogleFonts.mukta(
                  fontSize: 11.5,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color textColor;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.mukta(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecMiniBox extends StatelessWidget {
  final String label;
  final String value;

  const _SpecMiniBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF9F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEFE6D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.mukta(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: const Color(0xFF94A3B8),
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
        ],
      ),
    );
  }
}
