import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../data/models/catalog_models.dart';
import 'product_card.dart';
import 'view_all_pill_button.dart';

class RecentlyViewedSection extends StatefulWidget {
  final List<ProductItem> products;
  final bool isMobile;
  final VoidCallback onClearHistory;
  final VoidCallback onViewAll;
  final Function(ProductItem) onProductTap;
  final Function(ProductItem, ProductVariant) onAddToCart;
  final Function(ProductItem, ProductVariant) onBuyNow;

  const RecentlyViewedSection({
    super.key,
    required this.products,
    required this.isMobile,
    required this.onClearHistory,
    required this.onViewAll,
    required this.onProductTap,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  @override
  State<RecentlyViewedSection> createState() => _RecentlyViewedSectionState();
}

class _RecentlyViewedSectionState extends State<RecentlyViewedSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  final ScrollController _scrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollArrows());
  }

  @override
  void didUpdateWidget(covariant RecentlyViewedSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products.length != widget.products.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollArrows());
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollArrows);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateScrollArrows() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final canLeft = pos.pixels > 4;
    final canRight = pos.maxScrollExtent > 4 && pos.pixels < pos.maxScrollExtent - 4;
    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canLeft;
        _canScrollRight = canRight;
      });
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final target = (_scrollController.offset + delta).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = widget.isMobile ? 320.0 : 375.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableW = constraints.maxWidth;
        final visibleCount = availableW >= 1280
            ? 6
            : (availableW >= 1000
                ? 5
                : (availableW >= 760
                    ? 4
                    : (availableW >= 520 ? 3 : 2)));
        final gap = widget.isMobile ? 10.0 : 14.0;
        final cardWidth =
            ((availableW - (gap * (visibleCount - 1))) / visibleCount)
                .clamp(155.0, 290.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: "— YOUR BROWSING" + "Recently Viewed" + "Clear History" + "View All ->"
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 16, height: 2, color: _brandRed),
                          const SizedBox(width: 8),
                          Text(
                            LanguageController.instance.tr('your_browsing'),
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
                      Builder(
                        builder: (context) {
                          final words = LanguageController.instance
                              .tr('recently_viewed')
                              .trim()
                              .split(RegExp(r'\s+'));
                          final firstPart = words.length > 1
                              ? '${words.sublist(0, words.length - 1).join(' ')} '
                              : '';
                          final lastWord = words.isNotEmpty ? words.last : '';
                          return RichText(
                            text: TextSpan(
                              children: [
                                if (firstPart.isNotEmpty)
                                  TextSpan(
                                    text: firstPart,
                                    style: GoogleFonts.mukta(
                                      fontSize: widget.isMobile ? 22 : 28,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF111827),
                                      height: 1.15,
                                    ),
                                  ),
                                TextSpan(
                                  text: lastWord,
                                  style: GoogleFonts.mukta(
                                    fontSize: widget.isMobile ? 22 : 28,
                                    fontWeight: FontWeight.w800,
                                    color: _brandRed,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _confirmClearHistory(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.isMobile ? 9 : 13,
                          vertical: widget.isMobile ? 6 : 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFD6D3D1)),
                        ),
                        child: Text(
                          LanguageController.instance.tr('clear_history'),
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 11.5 : 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1C1917),
                          ),
                        ),
                      ),
                    ),
                    if (!widget.isMobile) ...[
                      const SizedBox(width: 12),
                      ViewAllPillButton(
                        label: LanguageController.instance.tr('view_all'),
                        compact: true,
                        onTap: widget.onViewAll,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            SizedBox(height: widget.isMobile ? 12 : 16),

            // Horizontal Carousel with exact card width so no card is half-cut
            SizedBox(
              height: cardHeight,
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _updateScrollArrows());
                  return false;
                },
                child: Stack(
                  clipBehavior: widget.isMobile ? Clip.none : Clip.hardEdge,
                  children: [
                    ListView.separated(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      clipBehavior: widget.isMobile ? Clip.none : Clip.hardEdge,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: widget.products.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(width: gap),
                      itemBuilder: (context, index) {
                        final product = widget.products[index];
                        return SizedBox(
                          width: cardWidth,
                          child: ProductCard(
                            product: product,
                            onTap: () => widget.onProductTap(product),
                            onAddToCart: widget.onAddToCart,
                            onBuyNow: widget.onBuyNow,
                          ),
                        );
                      },
                    ),
                    if (!widget.isMobile && _canScrollLeft)
                      Positioned(
                        left: -14,
                        top: (cardHeight - 38) / 2,
                        child: _buildArrowButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: () => _scrollBy(-(cardWidth + gap) * 2),
                        ),
                      ),
                    if (!widget.isMobile && _canScrollRight)
                      Positioned(
                        right: -14,
                        top: (cardHeight - 38) / 2,
                        child: _buildArrowButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () => _scrollBy((cardWidth + gap) * 2),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (widget.isMobile) ...[
              const SizedBox(height: 14),
              Center(
                child: ViewAllPillButton(
                  label: LanguageController.instance.tr('view_all'),
                  isMobile: true,
                  onTap: widget.onViewAll,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildArrowButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE7E5E4)),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF1C1917)),
        ),
      ),
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: TrText(
          'Clear Browsing History?',
          style: GoogleFonts.mukta(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1C1917),
          ),
        ),
        content: TrText(
          'Remove all recently viewed products from your browsing history?',
          style: GoogleFonts.mukta(
            fontSize: 14,
            color: const Color(0xFF57534E),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: TrText(
              'Cancel',
              style: GoogleFonts.mukta(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF57534E),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: TrText(
              'Clear',
              style: GoogleFonts.mukta(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onClearHistory();
    }
  }
}
