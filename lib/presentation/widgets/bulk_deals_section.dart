import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

/// Dynamic "Buying in Bulk? Get Special Offers" section powered by the
/// `Bulk Deals` collection (`slug: bulk-deals`) in MongoDB.
class BulkDealsSection extends StatefulWidget {
  final StoreCollection collection;
  final List<ProductItem> products;
  final bool isMobile;
  final ValueChanged<ProductItem> onSelectProduct;
  final VoidCallback onExploreBulkDeals;

  const BulkDealsSection({
    super.key,
    required this.collection,
    required this.products,
    required this.isMobile,
    required this.onSelectProduct,
    required this.onExploreBulkDeals,
  });

  @override
  State<BulkDealsSection> createState() => _BulkDealsSectionState();
}

class _BulkDealsSectionState extends State<BulkDealsSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);
  bool _isExploreHovered = false;
  bool _isCallHovered = false;

  Future<void> _launchExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.products.take(4).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    final horizontalPad = widget.isMobile ? 12.0 : 32.0;
    final subtitle = widget.collection.description.trim().isNotEmpty
        ? widget.collection.description.trim()
        : 'Selected agricultural products with special bulk pricing. Enquire with our team for the best offers and availability.';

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 1060;
              if (!isWide) {
                return _buildMobileLayout(items, subtitle);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Info + Planning Box + Call Us CTA
                  Expanded(
                    flex: 31,
                    child: _buildLeftColumn(subtitle),
                  ),
                  const SizedBox(width: 28),
                  // Right How It Works + 4 Product Cards + Footnote
                  Expanded(
                    flex: 69,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [_buildExploreButton()],
                        ),
                        const SizedBox(height: 16),
                        _buildHowItWorksCard(isCompact: false),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = 0; i < 4; i++) ...[
                              if (i > 0) const SizedBox(width: 14),
                              Expanded(
                                child: i < items.length
                                    ? _BulkDealProductCard(
                                        product: items[i],
                                        isMobile: false,
                                        onTap: () =>
                                            widget.onSelectProduct(items[i]),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildFootnote(),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout(List<ProductItem> items, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildEyebrow(),
                  const SizedBox(height: 3),
                  _buildHeading(fontSize: 21),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildExploreButton(compact: true),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.mukta(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 14),
        _buildHowItWorksCard(isCompact: true),
        const SizedBox(height: 14),
        // 2-column mobile grid
        for (int i = 0; i < items.length; i += 2) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _BulkDealProductCard(
                  product: items[i],
                  isMobile: true,
                  onTap: () => widget.onSelectProduct(items[i]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < items.length
                    ? _BulkDealProductCard(
                        product: items[i + 1],
                        isMobile: true,
                        onTap: () => widget.onSelectProduct(items[i + 1]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          if (i + 2 < items.length) const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        _buildPlanningBox(),
        const SizedBox(height: 10),
        _buildCallUsButton(),
        const SizedBox(height: 10),
        _buildFootnote(),
      ],
    );
  }

  Widget _buildEyebrow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'BULK DEALS',
          style: GoogleFonts.mukta(
            fontSize: widget.isMobile ? 10 : 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: _brandRed,
          ),
        ),
        const SizedBox(width: 8),
        Container(width: 24, height: 1.5, color: _brandRed),
      ],
    );
  }

  Widget _buildHeading({double fontSize = 30}) {
    return RichText(
      text: TextSpan(
        style: GoogleFonts.mukta(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF111827),
          height: 1.12,
        ),
        children: const [
          TextSpan(text: 'Buying in Bulk?\nGet '),
          TextSpan(
            text: 'Special Offers',
            style: TextStyle(color: _brandRed),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftColumn(String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildEyebrow(),
        const SizedBox(height: 4),
        _buildHeading(fontSize: 30),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: GoogleFonts.mukta(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        _buildBenefitRow(
          icon: Icons.inventory_2_outlined,
          title: 'Selected Products',
          subtitle: 'Handpicked products for bulk orders',
        ),
        const SizedBox(height: 12),
        _buildBenefitRow(
          icon: Icons.local_offer_outlined,
          title: 'Special Bulk Pricing',
          subtitle: 'Exclusive offers on larger quantities',
        ),
        const SizedBox(height: 12),
        _buildBenefitRow(
          icon: Icons.support_agent_rounded,
          title: 'Team Assistance',
          subtitle: 'Get quick support from our experts',
        ),
        const SizedBox(height: 18),
        _buildPlanningBox(),
        const SizedBox(height: 12),
        _buildCallUsButton(),
      ],
    );
  }

  Widget _buildBenefitRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFFDF2F2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: _brandRed),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.mukta(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  height: 1.15,
                ),
              ),
              Text(
                subtitle,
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

  Widget _buildPlanningBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF0EF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF6D5D2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Planning a bulk order?',
            style: GoogleFonts.mukta(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
            ),
          ),
          Text(
            'Share these details with our team for a quicker quotation.',
            style: GoogleFonts.mukta(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildDetailPill(Icons.inventory_2_outlined, 'Product'),
              _buildDetailPill(Icons.scale_outlined, 'Required Quantity'),
              _buildDetailPill(Icons.location_on_outlined, 'Delivery PIN Code'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFEDE7DE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: _brandRed),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.mukta(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallUsButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isCallHovered = true),
      onExit: (_) => setState(() => _isCallHovered = false),
      child: GestureDetector(
        onTap: () => _launchExternal('tel:+919098544263'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: double.infinity,
          height: 44,
          decoration: BoxDecoration(
            color: _isCallHovered ? _brandRed : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _brandRed, width: 1.3),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.call_outlined,
                size: 16,
                color: _isCallHovered ? Colors.white : _brandRed,
              ),
              const SizedBox(width: 8),
              Text(
                'Call Us',
                style: GoogleFonts.mukta(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _isCallHovered ? Colors.white : const Color(0xFF111827),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: _isCallHovered ? Colors.white : _brandRed,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreButton({bool compact = false}) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isExploreHovered = true),
      onExit: (_) => setState(() => _isExploreHovered = false),
      child: GestureDetector(
        onTap: widget.onExploreBulkDeals,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 18,
            vertical: compact ? 7 : 9,
          ),
          decoration: BoxDecoration(
            color: _isExploreHovered
                ? _brandRed.withValues(alpha: 0.06)
                : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _isExploreHovered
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
                compact ? 'Explore All' : 'Explore Bulk Deals',
                style: GoogleFonts.mukta(
                  fontSize: compact ? 12 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: _isExploreHovered
                      ? _brandRed
                      : const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: compact ? 14 : 15,
                color:
                    _isExploreHovered ? _brandRed : const Color(0xFF1F2937),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksCard({required bool isCompact}) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 16),
          padding: EdgeInsets.fromLTRB(
            isCompact ? 12 : 22,
            isCompact ? 24 : 26,
            isCompact ? 12 : 22,
            isCompact ? 14 : 16,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFFDF3F2)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF2E2DF)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: isCompact
              ? Column(
                  children: [
                    _buildStepItem(
                      icon: Icons.shopping_cart_outlined,
                      iconBg: const Color(0xFFFDF2F2),
                      iconColor: _brandRed,
                      title: '1. Choose a Product',
                      subtitle: 'Select from bulk eligible products',
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => _launchExternal(
                        'https://wa.me/919098544263?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20want%20to%20enquire%20about%20a%20bulk%20order.',
                      ),
                      child: _buildStepItem(
                        icon: Icons.chat_rounded,
                        iconBg: const Color(0xFFECFDF5),
                        iconColor: const Color(0xFF16A34A),
                        title: '2. Contact Our Team',
                        subtitle: 'Share your requirement on WhatsApp or call',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildStepItem(
                      icon: Icons.description_outlined,
                      iconBg: const Color(0xFFFDF2F2),
                      iconColor: _brandRed,
                      title: '3. Get Your Bulk Quote',
                      subtitle: 'Receive the best available offer from our team',
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _buildStepItem(
                        icon: Icons.shopping_cart_outlined,
                        iconBg: const Color(0xFFFDF2F2),
                        iconColor: _brandRed,
                        title: '1. Choose a Product',
                        subtitle: 'Select from bulk eligible products',
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 16, color: _brandRed),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => _launchExternal(
                          'https://wa.me/919098544263?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20want%20to%20enquire%20about%20a%20bulk%20order.',
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: _buildStepItem(
                          icon: Icons.chat_rounded,
                          iconBg: const Color(0xFFECFDF5),
                          iconColor: const Color(0xFF16A34A),
                          title: '2. Contact Our Team',
                          subtitle:
                              'Share your requirement on WhatsApp or call',
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 16, color: _brandRed),
                    ),
                    Expanded(
                      child: _buildStepItem(
                        icon: Icons.description_outlined,
                        iconBg: const Color(0xFFFDF2F2),
                        iconColor: _brandRed,
                        title: '3. Get Your Bulk Quote',
                        subtitle:
                            'Receive the best available offer from our team',
                      ),
                    ),
                  ],
                ),
        ),
        // Floating Pill Badge at Top Center
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
          decoration: BoxDecoration(
            color: _brandRed,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: _brandRed.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            'How Bulk Enquiry Works?',
            style: GoogleFonts.mukta(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  height: 1.15,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: 11,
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

  Widget _buildFootnote() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.info_outline_rounded,
            size: 13, color: Color(0xFF94A3B8)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Bulk pricing depends on product and order quantity. Contact our team for a personalised quote.',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }
}

class _BulkDealProductCard extends StatefulWidget {
  final ProductItem product;
  final bool isMobile;
  final VoidCallback onTap;

  const _BulkDealProductCard({
    required this.product,
    required this.isMobile,
    required this.onTap,
  });

  @override
  State<_BulkDealProductCard> createState() => _BulkDealProductCardState();
}

class _BulkDealProductCardState extends State<_BulkDealProductCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final imgUrl = p.imageUrls.isNotEmpty ? p.imageUrls.first.trim() : '';
    final subLabel = p.technicalName.trim().isNotEmpty
        ? p.technicalName.trim()
        : (p.category.trim().isNotEmpty ? p.category.trim() : 'Crop Care');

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
          transform: _isHovered
              ? Matrix4.translationValues(0, -4, 0)
              : Matrix4.identity(),
          padding: EdgeInsets.all(widget.isMobile ? 8 : 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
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
                blurRadius: _isHovered ? 18 : 10,
                offset: Offset(0, _isHovered ? 7 : 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Studio Gradient Image Box + Bulk Offer Available Pill
              AspectRatio(
                aspectRatio: 1.02,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFF0EE), Color(0xFFF3CAC5)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(12),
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
                        bottom: 8,
                        child: Center(
                          child: FractionallySizedBox(
                            widthFactor: 0.72,
                            child: Container(
                              height: 13,
                              decoration: BoxDecoration(
                                color: const Color(0xB3FFFFFF),
                                borderRadius: const BorderRadius.all(
                                  Radius.elliptical(140, 22),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF262625)
                                        .withValues(alpha: 0.12),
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
                        padding: const EdgeInsets.fromLTRB(10, 26, 10, 12),
                        child: imgUrl.isNotEmpty
                            ? AppProductImage(
                                imageUrl: imgUrl,
                                fit: BoxFit.contain,
                                fallbackIcon: Icons.inventory_2_outlined,
                              )
                            : const Center(
                                child: Icon(
                                  Icons.inventory_2_outlined,
                                  size: 40,
                                  color: _brandRed,
                                ),
                              ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _brandRed,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_offer_rounded,
                                  size: 10, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                'Bulk Offer Available',
                                style: GoogleFonts.mukta(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Title + Subtitle + Red Arrow Circle
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 13 : 14,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                            height: 1.2,
                          ),
                        ),
                        Text(
                          subLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            fontSize: widget.isMobile ? 11 : 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _isHovered
                          ? _brandRed
                          : const Color(0xFFFDF2F2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: _isHovered ? Colors.white : _brandRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
