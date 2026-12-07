import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';
import 'view_all_pill_button.dart';

/// Dynamic "Seasonal Offers" section powered by the `Seasonal Offers`
/// collection (`slug: seasonal-offers`) in MongoDB.
///
/// Displays the uploaded collection banner (`collection.image`) when set in
/// Seller Hub -> Catalog -> Collections -> Seasonal Offers, or a clean
/// placeholder banner box until the banner image is uploaded.
class SeasonalOffersSection extends StatefulWidget {
  final StoreCollection collection;
  final bool isMobile;
  final VoidCallback onExploreDeals;
  final VoidCallback onViewAllOffers;

  const SeasonalOffersSection({
    super.key,
    required this.collection,
    required this.isMobile,
    required this.onExploreDeals,
    required this.onViewAllOffers,
  });

  @override
  State<SeasonalOffersSection> createState() => _SeasonalOffersSectionState();
}

class _SeasonalOffersSectionState extends State<SeasonalOffersSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFAF6F1);
  bool _isBannerHovered = false;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = widget.isMobile ? 12.0 : 32.0;
    final bannerUrl = widget.collection.image?.trim() ?? '';
    final subtitle = widget.collection.description.trim().isNotEmpty
        ? widget.collection.description.trim()
        : 'Explore timely crop-care solutions and special offers for the current farming season.';

    return Container(
      width: double.infinity,
      color: _sectionBg,
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 20 : 40,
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
                              LanguageController.instance.tr('in_season_picks'),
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
                        Builder(
                          builder: (context) {
                            final words = LanguageController.instance
                                .tr('seasonal_offers')
                                .trim()
                                .split(RegExp(r'\s+'));
                            final firstPart = words.length > 1
                                ? '${words.sublist(0, words.length - 1).join(' ')} '
                                : '';
                            final lastWord = words.isNotEmpty ? words.last : '';
                            return RichText(
                              text: TextSpan(
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 21 : 30,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF111827),
                                  height: 1.15,
                                ),
                                children: [
                                  if (firstPart.isNotEmpty) TextSpan(text: firstPart),
                                  TextSpan(
                                    text: lastWord,
                                    style: const TextStyle(color: _brandRed),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 3),
                        TrText(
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
                  if (!widget.isMobile) ...[
                    const SizedBox(width: 12),
                    ViewAllPillButton(
                      label: LanguageController.instance.tr('view_all_seasonal_offers'),
                      compact: true,
                      onTap: widget.onViewAllOffers,
                    ),
                  ],
                ],
              ),
              SizedBox(height: widget.isMobile ? 14 : 22),

              // Dynamic Seasonal Banner Box (matches HeroBannerCarousel 3:1 sizing)
              LayoutBuilder(
                builder: (context, bannerConstraints) {
                  final bannerHeight = widget.isMobile
                      ? (bannerConstraints.maxWidth / 3.0).clamp(125.0, 240.0)
                      : (bannerConstraints.maxWidth / 3.0).clamp(240.0, 640.0);
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (e) {
                      if (e.kind == PointerDeviceKind.mouse) {
                        setState(() => _isBannerHovered = true);
                      }
                    },
                    onExit: (_) => setState(() => _isBannerHovered = false),
                    child: GestureDetector(
                      onTap: widget.onExploreDeals,
                      child: bannerUrl.isNotEmpty
                          ? AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              width: double.infinity,
                              height: bannerHeight,
                              transform: _isBannerHovered
                                  ? Matrix4.translationValues(0, -3, 0)
                                  : Matrix4.identity(),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                    widget.isMobile ? 14 : 20),
                                child: AppProductImage(
                                  imageUrl: bannerUrl,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.contain,
                                  fallbackIcon: Icons.campaign_rounded,
                                ),
                              ),
                            )
                          : AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              width: double.infinity,
                              height: bannerHeight,
                              transform: _isBannerHovered
                                  ? Matrix4.translationValues(0, -3, 0)
                                  : Matrix4.identity(),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                    widget.isMobile ? 16 : 22),
                                border: Border.all(
                                  color: _isBannerHovered
                                      ? _brandRed
                                      : const Color(0xFFD9C7BA),
                                  width: 1.4,
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFF8F5),
                                    Color(0xFFFDF0EA),
                                  ],
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                    widget.isMobile ? 15 : 21),
                                child: _buildBannerPlaceholderBox(),
                              ),
                            ),
                    ),
                  );
                },
              ),
              if (widget.isMobile) ...[
                const SizedBox(height: 14),
                Center(
                  child: ViewAllPillButton(
                    label: LanguageController.instance.tr('view_all'),
                    isMobile: true,
                    onTap: widget.onViewAllOffers,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBannerPlaceholderBox() {
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.isMobile ? 18 : 36,
              vertical: widget.isMobile ? 16 : 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isMobile ? 10 : 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _brandRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _brandRed.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 14,
                        color: _brandRed,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'SEASONAL BANNER',
                        style: GoogleFonts.mukta(
                          fontSize: widget.isMobile ? 10 : 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: _brandRed,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: widget.isMobile ? 8 : 12),
                Text(
                  'Get season-ready crop care',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: widget.isMobile ? 18 : 28,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Seasonal banner slot — upload from Seller Hub → Collections → Seasonal Offers',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: widget.isMobile ? 11.5 : 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                SizedBox(height: widget.isMobile ? 10 : 16),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isMobile ? 14 : 20,
                    vertical: widget.isMobile ? 6 : 9,
                  ),
                  decoration: BoxDecoration(
                    color: _brandRed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        LanguageController.instance.tr('explore_seasonal_deals'),
                        style: GoogleFonts.mukta(
                          fontSize: widget.isMobile ? 12 : 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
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
        ),
      ],
    );
  }
}
