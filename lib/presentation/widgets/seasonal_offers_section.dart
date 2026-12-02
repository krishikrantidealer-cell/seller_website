import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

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
  bool _isViewAllHovered = false;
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
                              'IN-SEASON PICKS',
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
                              TextSpan(text: 'Seasonal '),
                              TextSpan(
                                text: 'Offers',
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
                                'View All Seasonal Offers',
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
              SizedBox(height: widget.isMobile ? 14 : 22),

              // Dynamic Seasonal Banner Box (uploaded image or placeholder box)
              MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (e) {
                  if (e.kind == PointerDeviceKind.mouse) {
                    setState(() => _isBannerHovered = true);
                  }
                },
                onExit: (_) => setState(() => _isBannerHovered = false),
                child: GestureDetector(
                  onTap: widget.onExploreDeals,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    height: widget.isMobile ? 185 : 310,
                    transform: _isBannerHovered
                        ? Matrix4.translationValues(0, -3, 0)
                        : Matrix4.identity(),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(widget.isMobile ? 16 : 22),
                      border: Border.all(
                        color: bannerUrl.isNotEmpty
                            ? (_isBannerHovered
                                ? _brandRed.withValues(alpha: 0.5)
                                : const Color(0xFFE7DFD3))
                            : (_isBannerHovered
                                ? _brandRed
                                : const Color(0xFFD9C7BA)),
                        width: 1.4,
                      ),
                      gradient: bannerUrl.isEmpty
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFF8F5),
                                Color(0xFFFDF0EA),
                              ],
                            )
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: _isBannerHovered ? 0.1 : 0.05),
                          blurRadius: _isBannerHovered ? 22 : 14,
                          offset: Offset(0, _isBannerHovered ? 8 : 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(widget.isMobile ? 15 : 21),
                      child: bannerUrl.isNotEmpty
                          ? AppProductImage(
                              imageUrl: bannerUrl,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              fallbackIcon: Icons.campaign_rounded,
                            )
                          : _buildBannerPlaceholderBox(),
                    ),
                  ),
                ),
              ),
              if (widget.isMobile) ...[
                const SizedBox(height: 14),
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
              if (!widget.isMobile) ...[
                const SizedBox(height: 18),

                // Bottom 3-Feature Trust Strip (desktop/tablet only)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFEDE7DE)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.035),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildTrustItem(
                          icon: Icons.inventory_2_outlined,
                          title: 'Selected products',
                          subtitle: 'Campaign eligible items only',
                        ),
                      ),
                      _buildVerticalDivider(),
                      Expanded(
                        child: _buildTrustItem(
                          icon: Icons.event_note_outlined,
                          title: 'Offer validity',
                          subtitle: 'Check campaign start and end dates',
                        ),
                      ),
                      _buildVerticalDivider(),
                      Expanded(
                        child: _buildTrustItem(
                          icon: Icons.support_agent_rounded,
                          title: 'Expert support',
                          subtitle: 'Call or WhatsApp for guidance',
                        ),
                      ),
                    ],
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
                        'Explore Seasonal Deals',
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

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 18),
      color: const Color(0xFFEDE7DE),
    );
  }

  Widget _buildTrustItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      mainAxisAlignment:
          widget.isMobile ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFFDF2F2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _brandRed),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  height: 1.15,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
