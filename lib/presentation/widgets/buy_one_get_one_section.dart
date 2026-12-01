import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

/// Dynamic "Buy 1. Get 1. On Us." section powered by the `Buy 1 Get 1`
/// collection (`slug: buy-1-get-1`) in MongoDB.
class BuyOneGetOneSection extends StatefulWidget {
  final StoreCollection collection;
  final List<ProductItem> allProducts;
  final bool isMobile;
  final ValueChanged<StoreSubCollection> onSelectDeal;
  final VoidCallback onViewAllOffers;

  const BuyOneGetOneSection({
    super.key,
    required this.collection,
    required this.allProducts,
    required this.isMobile,
    required this.onSelectDeal,
    required this.onViewAllOffers,
  });

  @override
  State<BuyOneGetOneSection> createState() => _BuyOneGetOneSectionState();
}

class _BuyOneGetOneSectionState extends State<BuyOneGetOneSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);
  bool _isViewAllHovered = false;

  static const List<Color> _cardTints = [
    Color(0xFFF7EFFA), // soft lilac
    Color(0xFFEAF6FE), // soft sky
    Color(0xFFFFF6EA), // warm cream
    Color(0xFFEDF9EE), // soft mint
    Color(0xFFFDF3EC), // soft peach
    Color(0xFFFAF6EE), // warm sand
  ];

  static const Map<String, ({String category, int price})> _fallbackMeta = {
    'azolex': (category: 'FUNGICIDE', price: 1299),
    'car-man': (category: 'FUNGICIDE', price: 999),
    'grow-homo': (category: 'PLANT GROWTH REGULATOR', price: 749),
    'packlor': (category: 'PLANT GROWTH REGULATOR', price: 899),
    'vbm': (category: 'BIO-PESTICIDE', price: 699),
    'suclaim': (category: 'INSECTICIDE', price: 1149),
  };

  ({String category, int price, int mrp}) _resolveMeta(
    StoreSubCollection sub,
  ) {
    // 1. Prefer live product explicitly assigned to this sub-collection
    ProductItem? matched;
    for (final p in widget.allProducts) {
      if (p.assignedCollections.contains(sub.id)) {
        matched = p;
        break;
      }
    }
    // 2. Otherwise match by product title containing the sub-collection name
    if (matched == null) {
      final needle = sub.name.toLowerCase().trim();
      if (needle.length >= 3) {
        for (final p in widget.allProducts) {
          if (p.title.toLowerCase().contains(needle)) {
            matched = p;
            break;
          }
        }
      }
    }

    final slugKey = sub.slug.toLowerCase().trim();
    final fb = _fallbackMeta[slugKey];

    if (matched != null) {
      final v = matched.defaultVariant;
      final price = v.displayRate.round();
      final mrp = v.printedMrp > v.displayRate
          ? v.printedMrp.round()
          : price * 2;
      final cat = matched.category.trim().isNotEmpty
          ? matched.category.trim().toUpperCase()
          : (fb?.category ?? 'CROP CARE');
      return (category: cat, price: price, mrp: mrp);
    }

    final fallbackPrice = fb?.price ?? 999;
    return (
      category: fb?.category ?? 'CROP CARE',
      price: fallbackPrice,
      mrp: fallbackPrice * 2,
    );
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
    final subs =
        widget.collection.subCollections.where((s) => s.isActive).toList();
    if (subs.isEmpty) return const SizedBox.shrink();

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
                          children: [
                            Text(
                              'EXCLUSIVE B1G1 OFFERS',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 10.5 : 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: _brandRed,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 22,
                              height: 2,
                              color: _brandRed,
                            ),
                          ],
                        ),
                        SizedBox(height: widget.isMobile ? 2 : 4),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 22 : 34,
                              fontWeight: FontWeight.w800,
                              height: 1.12,
                              color: const Color(0xFF111827),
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
                  const SizedBox(width: 12),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (_) => setState(() => _isViewAllHovered = true),
                    onExit: (_) => setState(() => _isViewAllHovered = false),
                    child: GestureDetector(
                      onTap: widget.onViewAllOffers,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.isMobile ? 11 : 18,
                          vertical: widget.isMobile ? 6 : 9,
                        ),
                        decoration: BoxDecoration(
                          color: _isViewAllHovered ? _brandRed : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _isViewAllHovered
                                ? _brandRed
                                : _brandRed.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.isMobile ? 'View All' : 'View All Offers',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 11.5 : 13.5,
                                fontWeight: FontWeight.w700,
                                color: _isViewAllHovered
                                    ? Colors.white
                                    : const Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: _isViewAllHovered
                                  ? Colors.white
                                  : _brandRed,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: widget.isMobile ? 14 : 26),

              // Responsive Grid of B1G1 Deal Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 1060
                      ? 3
                      : (constraints.maxWidth >= 660 ? 2 : 1);
                  final spacing = widget.isMobile ? 12.0 : 20.0;
                  final rows = <Widget>[];
                  for (int i = 0; i < subs.length; i += cols) {
                    final slice = subs.skip(i).take(cols).toList();
                    rows.add(
                      Row(
                        children: [
                          for (int j = 0; j < cols; j++) ...[
                            if (j > 0) SizedBox(width: spacing),
                            Expanded(
                              child: j < slice.length
                                  ? _B1g1DealCard(
                                      sub: slice[j],
                                      meta: _resolveMeta(slice[j]),
                                      tint: _cardTints[
                                          (i + j) % _cardTints.length],
                                      formatInr: _formatInr,
                                      isMobile: widget.isMobile,
                                      onTap: () =>
                                          widget.onSelectDeal(slice[j]),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    );
                    if (i + cols < subs.length) {
                      rows.add(SizedBox(height: spacing));
                    }
                  }
                  return Column(children: rows);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _B1g1DealCard extends StatefulWidget {
  final StoreSubCollection sub;
  final ({String category, int price, int mrp}) meta;
  final Color tint;
  final String Function(int) formatInr;
  final bool isMobile;
  final VoidCallback onTap;

  const _B1g1DealCard({
    required this.sub,
    required this.meta,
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

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.sub.image?.trim() ?? '';
    final savings = (widget.meta.mrp - widget.meta.price).clamp(0, 999999);
    final cardHeight = widget.isMobile ? 196.0 : 244.0;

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
          height: cardHeight,
          transform: _isHovered
              ? Matrix4.translationValues(0, -4, 0)
              : Matrix4.identity(),
          padding: EdgeInsets.all(widget.isMobile ? 10 : 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
          child: Row(
            children: [
              // Left Product Pack Image Box (full-cover rounded frame)
              Expanded(
                flex: 44,
                child: Container(
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: widget.tint,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: imageUrl.isNotEmpty
                        ? AppProductImage(
                            imageUrl: imageUrl,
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
                ),
              ),
              SizedBox(width: widget.isMobile ? 12 : 16),

              // Right Deal Details Column
              Expanded(
                flex: 56,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.meta.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 9.5 : 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          widget.sub.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 17 : 21,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                            height: 1.12,
                          ),
                        ),
                        SizedBox(height: widget.isMobile ? 5 : 7),
                        // 1 PAID + 1 FREE badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: _brandRed,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '1 PAID + 1 FREE',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 9.5 : 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        // 2 Packs Included chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.card_giftcard_rounded,
                                size: 11,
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

                    // Price + You Save + CTA Button
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          children: [
                            Text(
                              '₹${widget.formatInr(widget.meta.price)}',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 19 : 23,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                                height: 1.05,
                              ),
                            ),
                            Text(
                              'MRP ₹${widget.formatInr(widget.meta.mrp)}',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 11 : 12,
                                decoration: TextDecoration.lineThrough,
                                color: const Color(0xFF94A3B8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (savings > 0) ...[
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'You save ₹${widget.formatInr(savings)}',
                              style: GoogleFonts.mukta(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: widget.isMobile ? 6 : 8),
                        SizedBox(
                          width: double.infinity,
                          height: widget.isMobile ? 33 : 38,
                          child: ElevatedButton(
                            onPressed: widget.onTap,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _brandRed,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Get B1G1 Deal',
                                  style: GoogleFonts.mukta(
                                    fontSize: widget.isMobile ? 12 : 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                ),
                              ],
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
      ),
    );
  }
}
