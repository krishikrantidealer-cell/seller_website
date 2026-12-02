import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

/// Dynamic "Buy 1. Get 1. On Us." section powered by products assigned to the
/// `Buy 1 Get 1` collection (`slug: buy-1-get-1`) in MongoDB.
class BuyOneGetOneSection extends StatefulWidget {
  final StoreCollection collection;
  final List<ProductItem> products;
  final bool isMobile;
  final ValueChanged<ProductItem> onSelectProduct;
  final VoidCallback onViewAllOffers;

  const BuyOneGetOneSection({
    super.key,
    required this.collection,
    required this.products,
    required this.isMobile,
    required this.onSelectProduct,
    required this.onViewAllOffers,
  });

  @override
  State<BuyOneGetOneSection> createState() => _BuyOneGetOneSectionState();
}

class _BuyOneGetOneSectionState extends State<BuyOneGetOneSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);
  bool _isViewAllHovered = false;

  static const String _b1g1Bucket =
      'https://storage.googleapis.com/sellerhub-prod-media-us/buy-1-get-1';

  static const List<Color> _cardTints = [
    Color(0xFFF7EFFA), // soft lilac
    Color(0xFFEAF6FE), // soft sky
    Color(0xFFFFF6EA), // warm cream
    Color(0xFFEDF9EE), // soft mint
    Color(0xFFFDF3EC), // soft peach
    Color(0xFFFAF6EE), // warm sand
  ];

  String _resolveImageUrl(ProductItem product) {
    final t = product.title.toLowerCase();
    if (t.contains('azolex')) return '$_b1g1Bucket/azolex.jpg';
    if (t.contains('car-man') || t.contains('carman')) {
      return '$_b1g1Bucket/car-man.jpg';
    }
    if (t.contains('homo')) return '$_b1g1Bucket/grow-homo.jpg';
    if (t.contains('packlor')) return '$_b1g1Bucket/packlor.jpg';
    if (t.contains('vbm')) return '$_b1g1Bucket/vbm.jpg';
    if (t.contains('suclaim')) return '$_b1g1Bucket/suclaim.jpg';
    return product.imageUrls.isNotEmpty ? product.imageUrls.first.trim() : '';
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

  @override
  Widget build(BuildContext context) {
    final items = widget.products;
    if (items.isEmpty) return const SizedBox.shrink();

    final horizontalPad = widget.isMobile ? 12.0 : 32.0;

    return Container(
      width: double.infinity,
      color: _sectionBg,
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 20 : 42,
        horizontal: horizontalPad,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'EXCLUSIVE B1G1 OFFERS',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 10 : 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                                color: _brandRed,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 24,
                              height: 1.5,
                              color: _brandRed,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 21 : 30,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              height: 1.15,
                            ),
                            children: const [
                              TextSpan(text: 'Buy 1. Get 1. '),
                              TextSpan(
                                text: 'On Us.',
                                style: TextStyle(color: _brandRed),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.isMobile) ...[
                    const SizedBox(width: 12),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (e) {
                        if (e.kind == PointerDeviceKind.mouse) {
                          setState(() => _isViewAllHovered = true);
                        }
                      },
                      onExit: (_) => setState(() => _isViewAllHovered = false),
                      child: GestureDetector(
                        onTap: widget.onViewAllOffers,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _isViewAllHovered
                                ? _brandRed.withValues(alpha: 0.06)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _isViewAllHovered
                                  ? _brandRed
                                  : const Color(0xFFD6CEC2),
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
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View All Offers',
                                style: GoogleFonts.mukta(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _isViewAllHovered
                                      ? _brandRed
                                      : const Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: _isViewAllHovered
                                    ? _brandRed
                                    : const Color(0xFF1F2937),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: widget.isMobile ? 14 : 26),

              // Responsive Grid of B1G1 Deal Cards (3-col desktop, 2-col tablet/mobile)
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 1060 ? 3 : 2;
                  final spacing = widget.isMobile ? 10.0 : 20.0;
                  final rows = <Widget>[];
                  for (int i = 0; i < items.length; i += cols) {
                    final slice = items.skip(i).take(cols).toList();
                    rows.add(
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int j = 0; j < cols; j++) ...[
                            if (j > 0) SizedBox(width: spacing),
                            Expanded(
                              child: j < slice.length
                                  ? _B1g1DealCard(
                                      product: slice[j],
                                      imageUrl: _resolveImageUrl(slice[j]),
                                      tint: _cardTints[
                                          (i + j) % _cardTints.length],
                                      formatInr: _formatInr,
                                      isMobile: widget.isMobile,
                                      onTap: () =>
                                          widget.onSelectProduct(slice[j]),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    );
                    if (i + cols < items.length) {
                      rows.add(SizedBox(height: spacing));
                    }
                  }
                  return Column(children: rows);
                },
              ),
              if (widget.isMobile) ...[
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: widget.onViewAllOffers,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFD6CEC2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View All',
                            style: GoogleFonts.mukta(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: Color(0xFF1F2937),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _B1g1DealCard extends StatefulWidget {
  final ProductItem product;
  final String imageUrl;
  final Color tint;
  final String Function(int) formatInr;
  final bool isMobile;
  final VoidCallback onTap;

  const _B1g1DealCard({
    required this.product,
    required this.imageUrl,
    required this.tint,
    required this.formatInr,
    required this.isMobile,
    required this.onTap,
  });

  @override
  State<_B1g1DealCard> createState() => _B1g1DealCardState();
}

class _B1g1DealCardState extends State<_B1g1DealCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  Widget _buildImageFrame() {
    return Container(
      height: widget.isMobile ? null : double.infinity,
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.tint,
        borderRadius: BorderRadius.circular(widget.isMobile ? 11 : 13),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.isMobile ? 11 : 13),
        child: widget.imageUrl.isNotEmpty
            ? AppProductImage(
                imageUrl: widget.imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                fallbackIcon: Icons.card_giftcard_rounded,
              )
            : const Center(
                child: Icon(
                  Icons.card_giftcard_rounded,
                  size: 42,
                  color: _brandRed,
                ),
              ),
      ),
    );
  }

  Widget _buildDetailsColumn({
    required String category,
    required int price,
    required int mrp,
    required int savings,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: widget.isMobile ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: widget.isMobile ? 9 : 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              widget.product.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: widget.isMobile ? 12.5 : 16.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF111827),
                height: 1.15,
              ),
            ),
            SizedBox(height: widget.isMobile ? 5 : 6),
            // 1 PAID + 1 FREE badge
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isMobile ? 7 : 9,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _brandRed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '1 PAID + 1 FREE',
                    style: GoogleFonts.mukta(
                      fontSize: widget.isMobile ? 8.5 : 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (!widget.isMobile)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDFBF7),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFE7E0D5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.card_giftcard_rounded,
                          size: 11.5,
                          color: _brandRed,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '2 Packs Included',
                          style: GoogleFonts.mukta(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        SizedBox(height: widget.isMobile ? 4 : 0),
        // Price + Savings + CTA Button
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '₹${widget.formatInr(price)}',
                  style: GoogleFonts.mukta(
                    fontSize: widget.isMobile ? 16 : 21,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                    height: 1.05,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'MRP ₹${widget.formatInr(mrp)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      fontSize: widget.isMobile ? 10 : 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'You save ₹${widget.formatInr(savings)}',
                style: GoogleFonts.mukta(
                  fontSize: widget.isMobile ? 9.5 : 10.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF92400E),
                ),
              ),
            ),
            SizedBox(height: widget.isMobile ? 5 : 8),
            SizedBox(
              width: double.infinity,
              height: widget.isMobile ? 30 : 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      _isHovered ? const Color(0xFFA81717) : _brandRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Get B1G1 Deal',
                        style: GoogleFonts.mukta(
                          fontSize: widget.isMobile ? 11.5 : 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13.5,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.product.defaultVariant;
    final price = v.displayRate.round();
    final mrp = v.printedMrp > v.displayRate
        ? v.printedMrp.round()
        : price * 2;
    final savings = (mrp - price).clamp(0, 999999);
    final category = widget.product.category.trim().isNotEmpty
        ? widget.product.category.trim().toUpperCase()
        : 'CROP CARE';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) {
          setState(() => _isHovered = true);
        }
      },
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: widget.isMobile ? null : 252.0,
          transform: _isHovered
              ? Matrix4.translationValues(0, -4, 0)
              : Matrix4.identity(),
          padding: EdgeInsets.all(widget.isMobile ? 9 : 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(widget.isMobile ? 14 : 18),
            border: Border.all(
              color: _isHovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFEDE7DE),
              width: _isHovered ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isHovered ? 0.1 : 0.045),
                blurRadius: _isHovered ? 20 : 12,
                offset: Offset(0, _isHovered ? 8 : 4),
              ),
            ],
          ),
          child: widget.isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AspectRatio(
                      aspectRatio: 1.08,
                      child: _buildImageFrame(),
                    ),
                    const SizedBox(height: 8),
                    _buildDetailsColumn(
                      category: category,
                      price: price,
                      mrp: mrp,
                      savings: savings,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 44,
                      child: _buildImageFrame(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 56,
                      child: _buildDetailsColumn(
                        category: category,
                        price: price,
                        mrp: mrp,
                        savings: savings,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
