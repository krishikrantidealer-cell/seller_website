import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/wishlist_state.dart';
import 'app_product_image.dart';

/// Modern, interactive Quick View modal triggered from the hover pill on
/// [ProductCard]. Supports multi-variant selection, live cart quantity stepper
/// (staying open so multiple variants can be added/adjusted), HTML-free
/// description rendering, and direct navigation to full product details.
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
      barrierColor: Colors.black.withValues(alpha: 0.5),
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
  int _activeImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.initialVariant ?? widget.product.defaultVariant;
  }

  String _stripHtml(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|h[1-6]|li)>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _galleryUrls() {
    final urls = <String>[];
    if (widget.product.imageUrl.trim().isNotEmpty) {
      urls.add(widget.product.imageUrl.trim());
    }
    for (final u in widget.product.imageUrls) {
      final trimmed = u.trim();
      if (trimmed.isNotEmpty && !urls.contains(trimmed)) {
        urls.add(trimmed);
      }
    }
    return urls;
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final isMobile = screenW < 760;
    final variants = widget.product.variants.isNotEmpty
        ? widget.product.variants
        : [widget.product.defaultVariant];

    return AnimatedBuilder(
      animation: Listenable.merge([
        CartController.instance,
        WishlistController.instance,
      ]),
      builder: (context, _) {
        final cart = CartController.instance;
        final discount = _selectedVariant.discountPercent;
        final savings =
            (_selectedVariant.printedMrp - _selectedVariant.displayRate)
                .clamp(0.0, double.infinity);
        final brandLabel = (widget.product.brandName.isNotEmpty
                ? widget.product.brandName
                : widget.product.vendor)
            .trim()
            .toUpperCase();

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 28,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 860,
              maxHeight: MediaQuery.sizeOf(context).height * 0.9,
            ),
            child: isMobile
                ? SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStudioPanel(
                          height: 240,
                          discount: discount,
                          isMobile: true,
                        ),
                        _buildDetailsPanel(
                          cart: cart,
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
                          flex: 42,
                          child: _buildStudioPanel(
                            height: 490,
                            discount: discount,
                            isMobile: false,
                          ),
                        ),
                        Expanded(
                          flex: 58,
                          child: SingleChildScrollView(
                            child: _buildDetailsPanel(
                              cart: cart,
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
      },
    );
  }

  Widget _buildStudioPanel({
    required double height,
    required int discount,
    required bool isMobile,
  }) {
    final gallery = _galleryUrls();
    final safeIdx =
        gallery.isEmpty ? 0 : _activeImageIndex.clamp(0, gallery.length - 1);
    final activeUrl = gallery.isNotEmpty ? gallery[safeIdx] : widget.product.imageUrl;
    final isLiked = WishlistController.instance.isLiked(widget.product.id);

    return Container(
      height: isMobile ? height : null,
      constraints: BoxConstraints(minHeight: isMobile ? height : 460),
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
          // Center Radial Studio Glow (#FFFFFF 92%)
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
            bottom: isMobile ? 16 : 44,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.62,
                child: Container(
                  height: isMobile ? 15 : 20,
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
          // Properly Proportioned Product Bottle Standing Directly on Podium
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isMobile ? 32 : 40,
                isMobile ? 48 : 64,
                isMobile ? 32 : 40,
                isMobile ? 22 : 52,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: isMobile ? 175 : 325,
                  maxWidth: isMobile ? 190 : 275,
                ),
                child: AppProductImage(
                  imageUrl: activeUrl,
                  fallbackUrls: gallery,
                  fit: BoxFit.contain,
                  fallbackIcon: Icons.agriculture_rounded,
                  fallbackIconSize: 64,
                ),
              ),
            ),
          ),
          // Top-left Wishlist + Discount Badge
          Positioned(
            top: 16,
            left: 16,
            child: Row(
              children: [
                InkWell(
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
                          blurRadius: 10,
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
                ),
                if (discount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _brandRed,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: _brandRed.withValues(alpha: 0.28),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '$discount% OFF',
                      style: GoogleFonts.mukta(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (gallery.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: isMobile ? 4 : 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(gallery.length.clamp(0, 5), (idx) {
                  final active = idx == safeIdx;
                  return InkWell(
                    onTap: () => setState(() => _activeImageIndex = idx),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active
                            ? _brandRed
                            : Colors.white.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }),
              ),
            ),
          if (isMobile)
            Positioned(
              top: 14,
              right: 14,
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
        width: 34,
        height: 34,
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
    required CartController cart,
    required List<ProductVariant> variants,
    required int discount,
    required double savings,
    required String brandLabel,
    required bool isMobile,
  }) {
    final p = widget.product;
    final hasTech = p.technicalName.trim().isNotEmpty;
    final hasCat = p.category.trim().isNotEmpty;
    final cleanDesc = _stripHtml(p.description ?? '');
    final currentQty = cart.getQuantity(p.id, _selectedVariant.id);
    final isOutOfStock = !p.isAvailable ||
        !_selectedVariant.inStock ||
        (_selectedVariant.stock != null && _selectedVariant.stock! <= 0);

    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 12,
                            color: Color(0xFFA61E22),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            brandLabel.isNotEmpty
                                ? brandLabel
                                : 'EBS KRISHI DUKAAN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!isMobile) _buildCloseButton(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.title,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 20 : 23,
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
          const SizedBox(height: 12),

          if (hasTech || hasCat) ...[
            Row(
              children: [
                if (hasTech)
                  Expanded(
                    child: _SpecMiniBox(
                      icon: Icons.science_outlined,
                      label: 'ACTIVE INGREDIENT',
                      value: p.technicalName,
                    ),
                  ),
                if (hasTech && hasCat) const SizedBox(width: 8),
                if (hasCat)
                  Expanded(
                    child: _SpecMiniBox(
                      icon: Icons.category_outlined,
                      label: 'CATEGORY',
                      value: p.category,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          if (cleanDesc.isNotEmpty) ...[
            Text(
              cleanDesc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: 13,
                color: const Color(0xFF475569),
                height: 1.38,
              ),
            ),
            const SizedBox(height: 14),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SELECT PACK SIZE',
                style: GoogleFonts.mukta(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                '${variants.length} ${variants.length == 1 ? 'Option' : 'Options'}',
                style: GoogleFonts.mukta(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: variants.map((v) {
              final isSel = v.id == _selectedVariant.id;
              final vQty = cart.getQuantity(p.id, v.id);
              return InkWell(
                onTap: () => setState(() => _selectedVariant = v),
                borderRadius: BorderRadius.circular(11),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? const Color(0xFFFEF2F2) : Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: isSel
                          ? _brandRed
                          : (vQty > 0
                              ? AppColors.primaryCrimson.withValues(alpha: 0.6)
                              : const Color(0xFFE2E8F0)),
                      width: isSel ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            v.label,
                            style: GoogleFonts.mukta(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isSel
                                  ? _brandRed
                                  : const Color(0xFF111827),
                            ),
                          ),
                          if (vQty > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryCrimson,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$vQty',
                                style: GoogleFonts.mukta(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ] else if (isSel) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 13,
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

          // Price + Savings Container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFCF9F6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEFE6D8)),
            ),
            child: Wrap(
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8E8E8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Save ₹${savings.toInt()}',
                      style: GoogleFonts.mukta(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFA61E22),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Action Row: Quantity Stepper / Add to Cart + View Full Details
          Row(
            children: [
              Expanded(
                child: isOutOfStock
                    ? OutlinedButton(
                        onPressed: null,
                        style: OutlinedButton.styleFrom(
                          disabledForegroundColor: _brandRed,
                          backgroundColor: const Color(0xFFFEF2F2),
                          side: const BorderSide(color: Color(0xFFFECACA)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: Text(
                          'Out of Stock',
                          style: GoogleFonts.mukta(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : (currentQty > 0
                        ? _buildQuantityStepper(cart, currentQty)
                        : ElevatedButton.icon(
                            onPressed: () {
                              cart.addItem(p, _selectedVariant);
                            },
                            icon: const Icon(
                              Icons.shopping_cart_outlined,
                              size: 17,
                            ),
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
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          )),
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
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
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
                      const SizedBox(width: 5),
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

  Widget _buildQuantityStepper(CartController cart, int qty) {
    final itemKey = '${widget.product.id}_${_selectedVariant.id}';
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.softRose,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.primaryCrimson, width: 1.4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => cart.decrement(itemKey),
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(10)),
            child: SizedBox(
              width: 44,
              height: 46,
              child: Icon(
                qty == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
                size: 18,
                color: qty == 1 ? _brandRed : AppColors.primaryDarkCrimson,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$qty in cart',
                style: GoogleFonts.mukta(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkCrimson,
                  height: 1.1,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () => cart.increment(itemKey),
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(10)),
            child: const SizedBox(
              width: 44,
              height: 46,
              child: Icon(
                Icons.add_rounded,
                size: 18,
                color: AppColors.primaryDarkCrimson,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecMiniBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SpecMiniBox({
    required this.icon,
    required this.label,
    required this.value,
  });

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
          Row(
            children: [
              Icon(icon, size: 12, color: const Color(0xFFC81E1E)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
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
