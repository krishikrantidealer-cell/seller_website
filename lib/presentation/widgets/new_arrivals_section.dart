import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/catalog_models.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/wishlist_state.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

/// Dynamic "Fresh on the shelf." New Arrivals section powered by the
/// `New Arrivals` collection (`slug: new-arrivals`) in MongoDB.
class NewArrivalsSection extends StatefulWidget {
  final StoreCollection collection;
  final List<ProductItem> products;
  final bool isMobile;
  final ValueChanged<ProductItem> onSelectProduct;
  final void Function(ProductItem product, ProductVariant variant) onAddToCart;
  final VoidCallback onViewAll;

  const NewArrivalsSection({
    super.key,
    required this.collection,
    required this.products,
    required this.isMobile,
    required this.onSelectProduct,
    required this.onAddToCart,
    required this.onViewAll,
  });

  @override
  State<NewArrivalsSection> createState() => _NewArrivalsSectionState();
}

class _NewArrivalsSectionState extends State<NewArrivalsSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);
  bool _isViewAllHovered = false;

  static const List<({Color top, Color bottom, Color glow})> _secondaryPalettes = [
    (
      top: Color(0xFFFCECEF),
      bottom: Color(0xFFF5D4DA),
      glow: Color(0xFFFFFFFF),
    ),
    (
      top: Color(0xFFEDF9EE),
      bottom: Color(0xFFD5EED7),
      glow: Color(0xFFFFFFFF),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final items = widget.products;
    if (items.isEmpty) return const SizedBox.shrink();

    final horizontalPad = widget.isMobile ? 12.0 : 32.0;
    final subtitle = widget.collection.description.trim().isNotEmpty
        ? widget.collection.description.trim()
        : 'Discover the latest additions to our agricultural product collection.';
    final heroProduct = items.first;
    final secondaryProducts = items.skip(1).toList();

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
                              'NEW ARRIVALS',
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
                              TextSpan(text: 'Fresh on the '),
                              TextSpan(
                                text: 'shelf.',
                                style: TextStyle(color: _brandRed),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 12 : 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                      onTap: widget.onViewAll,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.isMobile ? 12 : 18,
                          vertical: widget.isMobile ? 7 : 9,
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
                              widget.isMobile
                                  ? 'View All'
                                  : 'View All New Arrivals',
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 12 : 13.5,
                                fontWeight: FontWeight.w700,
                                color: _isViewAllHovered
                                    ? _brandRed
                                    : const Color(0xFF1F2937),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: widget.isMobile ? 14 : 15,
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
              ),
              SizedBox(height: widget.isMobile ? 14 : 24),

              // Featured Hero Card (Product #1)
              _FeaturedNewArrivalCard(
                product: heroProduct,
                isMobile: widget.isMobile,
                onTap: () => widget.onSelectProduct(heroProduct),
                onAddToCart: (v) => widget.onAddToCart(heroProduct, v),
              ),

              if (secondaryProducts.isNotEmpty) ...[
                SizedBox(height: widget.isMobile ? 12 : 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 760 ? 2 : 1;
                    final spacing = widget.isMobile ? 12.0 : 20.0;
                    final rows = <Widget>[];
                    for (int i = 0; i < secondaryProducts.length; i += cols) {
                      final slice =
                          secondaryProducts.skip(i).take(cols).toList();
                      rows.add(
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int j = 0; j < cols; j++) ...[
                              if (j > 0) SizedBox(width: spacing),
                              Expanded(
                                child: j < slice.length
                                    ? _SecondaryNewArrivalCard(
                                        product: slice[j],
                                        palette: _secondaryPalettes[(i + j) %
                                            _secondaryPalettes.length],
                                        isMobile: widget.isMobile,
                                        onTap: () =>
                                            widget.onSelectProduct(slice[j]),
                                        onAddToCart: (v) =>
                                            widget.onAddToCart(slice[j], v),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      );
                      if (i + cols < secondaryProducts.length) {
                        rows.add(SizedBox(height: spacing));
                      }
                    }
                    return Column(children: rows);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedNewArrivalCard extends StatefulWidget {
  final ProductItem product;
  final bool isMobile;
  final VoidCallback onTap;
  final ValueChanged<ProductVariant> onAddToCart;

  const _FeaturedNewArrivalCard({
    required this.product,
    required this.isMobile,
    required this.onTap,
    required this.onAddToCart,
  });

  @override
  State<_FeaturedNewArrivalCard> createState() =>
      _FeaturedNewArrivalCardState();
}

class _FeaturedNewArrivalCardState extends State<_FeaturedNewArrivalCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  late ProductVariant _selectedVariant;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.product.defaultVariant;
  }

  @override
  void didUpdateWidget(covariant _FeaturedNewArrivalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _selectedVariant = widget.product.defaultVariant;
    }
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
    final p = widget.product;
    final price = _selectedVariant.displayRate.round();
    final mrp = _selectedVariant.printedMrp.round();
    final discountPct = mrp > price
        ? (((mrp - price) * 100) / mrp).round()
        : 0;
    final brandLabel = p.brandName.trim().isNotEmpty
        ? p.brandName.trim().toUpperCase()
        : 'EBS';
    final catLabel = p.category.trim().isNotEmpty
        ? p.category.trim().toUpperCase()
        : 'CROP CARE';
    final imgUrl = p.imageUrls.isNotEmpty ? p.imageUrls.first.trim() : '';

    return ListenableBuilder(
      listenable:
          Listenable.merge([CartController.instance, WishlistController.instance]),
      builder: (context, _) {
        final cart = CartController.instance;
        final isLiked = WishlistController.instance.isLiked(p.id);
        final itemKey = '${p.id}_${_selectedVariant.id}';
        final qty = cart.getQuantity(p.id, _selectedVariant.id);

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
              padding: EdgeInsets.all(widget.isMobile ? 12 : 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFFFFFAFA),
                    Color(0xFFFCEEEB),
                  ],
                ),
                borderRadius: BorderRadius.circular(widget.isMobile ? 16 : 22),
                border: Border.all(
                  color: _isHovered
                      ? _brandRed.withValues(alpha: 0.45)
                      : const Color(0xFFF0DDD9),
                  width: _isHovered ? 1.4 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: _isHovered ? 0.09 : 0.04),
                    blurRadius: _isHovered ? 22 : 14,
                    offset: Offset(0, _isHovered ? 8 : 4),
                  ),
                ],
              ),
              child: widget.isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 210,
                          width: double.infinity,
                          child: _buildHeroStudioBox(imgUrl),
                        ),
                        const SizedBox(height: 14),
                        _buildHeroDetails(
                          p: p,
                          brandLabel: brandLabel,
                          catLabel: catLabel,
                          isLiked: isLiked,
                          price: price,
                          mrp: mrp,
                          discountPct: discountPct,
                          qty: qty,
                          cart: cart,
                          itemKey: itemKey,
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 42,
                          child: SizedBox(
                            height: 290,
                            child: _buildHeroStudioBox(imgUrl),
                          ),
                        ),
                        const SizedBox(width: 28),
                        Expanded(
                          flex: 58,
                          child: _buildHeroDetails(
                            p: p,
                            brandLabel: brandLabel,
                            catLabel: catLabel,
                            isLiked: isLiked,
                            price: price,
                            mrp: mrp,
                            discountPct: discountPct,
                            qty: qty,
                            cart: cart,
                            itemKey: itemKey,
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

  Widget _buildHeroStudioBox(String imgUrl) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF0EE),
            Color(0xFFF3CAC5),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFEFE6D8).withValues(alpha: 0.75),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Center Radial Studio Glow (#FFFFFF 92% -> 0%)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  Color(0xEBFFFFFF),
                  Color(0x00FFFFFF),
                ],
                center: Alignment(0, -0.02),
                radius: 0.78,
              ),
            ),
          ),
          // Bottom Studio Podium / Pedestal (#FFFFFF 70% + soft #262625 shadow)
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.68,
                child: Container(
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xB3FFFFFF),
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(140, 22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            const Color(0xFF262625).withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Product image
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: imgUrl.isNotEmpty
                ? AppProductImage(
                    imageUrl: imgUrl,
                    fit: BoxFit.contain,
                    fallbackIcon: Icons.eco_rounded,
                  )
                : const Center(
                    child: Icon(
                      Icons.eco_rounded,
                      size: 64,
                      color: _brandRed,
                    ),
                  ),
          ),
          // Top-left NEW ARRIVAL ribbon badge
          Positioned(
            top: 0,
            left: 14,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: const BoxDecoration(
                color: _brandRed,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(10),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33C81E1E),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded,
                      size: 12, color: Colors.white),
                  const SizedBox(height: 1),
                  Text(
                    'NEW\nARRIVAL',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.mukta(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: Colors.white,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroDetails({
    required ProductItem p,
    required String brandLabel,
    required String catLabel,
    required bool isLiked,
    required int price,
    required int mrp,
    required int discountPct,
    required int qty,
    required CartController cart,
    required String itemKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$brandLabel  |  $catLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
            _WishlistCircleButton(
              isLiked: isLiked,
              onTap: () => WishlistController.instance.toggleWishlist(p),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          p.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.mukta(
            fontSize: widget.isMobile ? 18 : 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF111827),
            height: 1.15,
          ),
        ),
        if (p.technicalName.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            p.technicalName.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              fontSize: widget.isMobile ? 12.5 : 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
        const SizedBox(height: 10),
        // 3 Info Pills
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (p.technicalName.trim().isNotEmpty)
              _InfoChip(
                icon: Icons.science_outlined,
                label: 'ACTIVE INGREDIENT',
                value: p.technicalName.trim(),
              ),
            _InfoChip(
              icon: Icons.category_outlined,
              label: 'CATEGORY',
              value: p.category.trim().isNotEmpty ? p.category.trim() : 'Crop Care',
            ),
            _InfoChip(
              icon: Icons.inventory_2_outlined,
              label: 'PACK OPTIONS',
              value: '${p.variants.length} Pack${p.variants.length == 1 ? '' : 's'}',
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Pack Size Dropdown + Price + MRP + Discount
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _PackSizeDropdown(
              variants: p.variants,
              selected: _selectedVariant,
              onChanged: (v) => setState(() => _selectedVariant = v),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '₹${_formatInr(price)}',
                  style: GoogleFonts.mukta(
                    fontSize: widget.isMobile ? 22 : 26,
                    fontWeight: FontWeight.w800,
                    color: _brandRed,
                    height: 1.0,
                  ),
                ),
                if (mrp > price) ...[
                  const SizedBox(width: 8),
                  Text(
                    'MRP ₹${_formatInr(mrp)}',
                    style: GoogleFonts.mukta(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
                if (discountPct > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$discountPct% OFF',
                      style: GoogleFonts.mukta(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: _brandRed,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Action Buttons
        Row(
          children: [
            Expanded(
              child: qty > 0
                  ? _LiveQtyStepper(
                      qty: qty,
                      height: 42,
                      onDecrement: () => cart.decrement(itemKey),
                      onIncrement: () => cart.increment(itemKey),
                    )
                  : SizedBox(
                      height: 42,
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onAddToCart(_selectedVariant),
                        icon: const Icon(Icons.shopping_cart_outlined, size: 17),
                        label: Text(
                          'Add to Cart',
                          style: GoogleFonts.mukta(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 42,
                child: OutlinedButton(
                  onPressed: widget.onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF111827),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFD6CEC2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'View Product',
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
            ),
          ],
        ),
      ],
    );
  }
}

class _SecondaryNewArrivalCard extends StatefulWidget {
  final ProductItem product;
  final ({Color top, Color bottom, Color glow}) palette;
  final bool isMobile;
  final VoidCallback onTap;
  final ValueChanged<ProductVariant> onAddToCart;

  const _SecondaryNewArrivalCard({
    required this.product,
    required this.palette,
    required this.isMobile,
    required this.onTap,
    required this.onAddToCart,
  });

  @override
  State<_SecondaryNewArrivalCard> createState() =>
      _SecondaryNewArrivalCardState();
}

class _SecondaryNewArrivalCardState extends State<_SecondaryNewArrivalCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  late ProductVariant _selectedVariant;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.product.defaultVariant;
  }

  @override
  void didUpdateWidget(covariant _SecondaryNewArrivalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _selectedVariant = widget.product.defaultVariant;
    }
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
    final p = widget.product;
    final price = _selectedVariant.displayRate.round();
    final mrp = _selectedVariant.printedMrp.round();
    final discountPct = mrp > price
        ? (((mrp - price) * 100) / mrp).round()
        : 0;
    final brandLabel = p.brandName.trim().isNotEmpty
        ? p.brandName.trim().toUpperCase()
        : 'EBS';
    final catLabel = p.category.trim().isNotEmpty
        ? p.category.trim().toUpperCase()
        : 'CROP CARE';
    final imgUrl = p.imageUrls.isNotEmpty ? p.imageUrls.first.trim() : '';

    return ListenableBuilder(
      listenable:
          Listenable.merge([CartController.instance, WishlistController.instance]),
      builder: (context, _) {
        final cart = CartController.instance;
        final isLiked = WishlistController.instance.isLiked(p.id);
        final itemKey = '${p.id}_${_selectedVariant.id}';
        final qty = cart.getQuantity(p.id, _selectedVariant.id);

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
              padding: EdgeInsets.all(widget.isMobile ? 12 : 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(widget.isMobile ? 16 : 20),
                border: Border.all(
                  color: _isHovered
                      ? _brandRed.withValues(alpha: 0.45)
                      : const Color(0xFFEDE7DE),
                  width: _isHovered ? 1.4 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: _isHovered ? 0.09 : 0.04),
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
                        SizedBox(
                          height: 175,
                          width: double.infinity,
                          child: _buildStudioTile(imgUrl),
                        ),
                        const SizedBox(height: 12),
                        _buildDetails(
                          p: p,
                          brandLabel: brandLabel,
                          catLabel: catLabel,
                          isLiked: isLiked,
                          price: price,
                          mrp: mrp,
                          discountPct: discountPct,
                          qty: qty,
                          cart: cart,
                          itemKey: itemKey,
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 38,
                          child: SizedBox(
                            height: 205,
                            child: _buildStudioTile(imgUrl),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 62,
                          child: _buildDetails(
                            p: p,
                            brandLabel: brandLabel,
                            catLabel: catLabel,
                            isLiked: isLiked,
                            price: price,
                            mrp: mrp,
                            discountPct: discountPct,
                            qty: qty,
                            cart: cart,
                            itemKey: itemKey,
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

  Widget _buildStudioTile(String imgUrl) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF0EE),
            Color(0xFFF3CAC5),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFEFE6D8).withValues(alpha: 0.75),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  Color(0xEBFFFFFF),
                  Color(0x00FFFFFF),
                ],
                center: Alignment(0, -0.02),
                radius: 0.78,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.72,
                child: Container(
                  height: 15,
                  decoration: BoxDecoration(
                    color: const Color(0xB3FFFFFF),
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(140, 22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            const Color(0xFF262625).withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: imgUrl.isNotEmpty
                ? AppProductImage(
                    imageUrl: imgUrl,
                    fit: BoxFit.contain,
                    fallbackIcon: Icons.eco_rounded,
                  )
                : const Center(
                    child: Icon(
                      Icons.eco_rounded,
                      size: 46,
                      color: _brandRed,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails({
    required ProductItem p,
    required String brandLabel,
    required String catLabel,
    required bool isLiked,
    required int price,
    required int mrp,
    required int discountPct,
    required int qty,
    required CartController cart,
    required String itemKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$brandLabel  |  $catLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
            _WishlistCircleButton(
              isLiked: isLiked,
              onTap: () => WishlistController.instance.toggleWishlist(p),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          p.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.mukta(
            fontSize: widget.isMobile ? 16 : 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF111827),
            height: 1.15,
          ),
        ),
        if (p.technicalName.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            p.technicalName.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _PackSizeDropdown(
              variants: p.variants,
              selected: _selectedVariant,
              compact: true,
              onChanged: (v) => setState(() => _selectedVariant = v),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '₹${_formatInr(price)}',
                  style: GoogleFonts.mukta(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _brandRed,
                  ),
                ),
                if (mrp > price) ...[
                  const SizedBox(width: 6),
                  Text(
                    'MRP ₹${_formatInr(mrp)}',
                    style: GoogleFonts.mukta(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
                if (discountPct > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$discountPct% OFF',
                      style: GoogleFonts.mukta(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: _brandRed,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: qty > 0
                  ? _LiveQtyStepper(
                      qty: qty,
                      height: 36,
                      onDecrement: () => cart.decrement(itemKey),
                      onIncrement: () => cart.increment(itemKey),
                    )
                  : SizedBox(
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onAddToCart(_selectedVariant),
                        icon: const Icon(Icons.shopping_cart_outlined, size: 15),
                        label: Text(
                          'Add to Cart',
                          style: GoogleFonts.mukta(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 36,
                child: OutlinedButton(
                  onPressed: widget.onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF111827),
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    side: const BorderSide(color: Color(0xFFD6CEC2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'View Product',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 14),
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
}

class _WishlistCircleButton extends StatelessWidget {
  final bool isLiked;
  final VoidCallback onTap;

  const _WishlistCircleButton({required this.isLiked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE7E0D5)),
        ),
        child: Icon(
          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: 16,
          color: isLiked ? const Color(0xFFC81E1E) : const Color(0xFF64748B),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEEDCC8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFB45309)),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.mukta(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: const Color(0xFF94A3B8),
                  height: 1.0,
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PackSizeDropdown extends StatelessWidget {
  final List<ProductVariant> variants;
  final ProductVariant selected;
  final bool compact;
  final ValueChanged<ProductVariant> onChanged;

  const _PackSizeDropdown({
    required this.variants,
    required this.selected,
    this.compact = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2D9CC)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected.id,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
          style: GoogleFonts.mukta(
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF111827),
          ),
          items: variants
              .map(
                (v) => DropdownMenuItem<String>(
                  value: v.id,
                  child: Text(
                    v.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val == null) return;
            final match = variants.where((v) => v.id == val).firstOrNull;
            if (match != null) onChanged(match);
          },
        ),
      ),
    );
  }
}

class _LiveQtyStepper extends StatelessWidget {
  final int qty;
  final double height;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _LiveQtyStepper({
    required this.qty,
    required this.height,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primaryGreen, width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: onDecrement,
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(999)),
            child: SizedBox(
              width: 34,
              height: height,
              child: Icon(
                qty == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded,
                size: 16,
                color: qty == 1
                    ? const Color(0xFFC81E1E)
                    : AppColors.primaryDarkGreen,
              ),
            ),
          ),
          Text(
            '$qty',
            style: GoogleFonts.mukta(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkGreen,
            ),
          ),
          InkWell(
            onTap: onIncrement,
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(999)),
            child: SizedBox(
              width: 34,
              height: height,
              child: const Icon(
                Icons.add_rounded,
                size: 16,
                color: AppColors.primaryDarkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
