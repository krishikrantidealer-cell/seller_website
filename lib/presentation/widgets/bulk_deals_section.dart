import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/collection_api_service.dart';
import 'product_card.dart';
import 'view_all_pill_button.dart';

/// Dynamic "Buying in Bulk? Get Special Offers" section powered by the
/// `Bulk Deals` collection (`slug: bulk-deals`) in MongoDB.
class BulkDealsSection extends StatefulWidget {
  final StoreCollection collection;
  final List<ProductItem> products;
  final bool isMobile;
  final ValueChanged<ProductItem> onSelectProduct;
  final Function(ProductItem, ProductVariant) onAddToCart;
  final Function(ProductItem, ProductVariant) onBuyNow;
  final VoidCallback onExploreBulkDeals;

  const BulkDealsSection({
    super.key,
    required this.collection,
    required this.products,
    required this.isMobile,
    required this.onSelectProduct,
    required this.onAddToCart,
    required this.onBuyNow,
    required this.onExploreBulkDeals,
  });

  @override
  State<BulkDealsSection> createState() => _BulkDealsSectionState();
}

class _BulkDealsSectionState extends State<BulkDealsSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);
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
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          SizedBox(
                            height: 375,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (int i = 0; i < 4; i++) ...[
                                  if (i > 0) const SizedBox(width: 14),
                                  Expanded(
                                    child: i < items.length
                                        ? ProductCard(
                                            product: items[i],
                                            onTap: () => widget
                                                .onSelectProduct(items[i]),
                                            onAddToCart: widget.onAddToCart,
                                            onBuyNow: widget.onBuyNow,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildFootnote(),
                        ],
                      ),
                    ),
                  ],
                ),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildEyebrow(),
                const SizedBox(height: 3),
                _buildHeading(fontSize: 21),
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
        // 2-column mobile grid of regular ProductCards
        for (int i = 0; i < items.length; i += 2) ...[
          SizedBox(
            height: 320,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ProductCard(
                    product: items[i],
                    onTap: () => widget.onSelectProduct(items[i]),
                    onAddToCart: widget.onAddToCart,
                    onBuyNow: widget.onBuyNow,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < items.length
                      ? ProductCard(
                          product: items[i + 1],
                          onTap: () => widget.onSelectProduct(items[i + 1]),
                          onAddToCart: widget.onAddToCart,
                          onBuyNow: widget.onBuyNow,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (i + 2 < items.length) const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF3D5D3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDF2F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.request_quote_outlined,
                      size: 18,
                      color: _brandRed,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need Bulk Pricing?',
                          style: GoogleFonts.mukta(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111827),
                            height: 1.15,
                          ),
                        ),
                        Text(
                          'Share product, qty & PIN on call',
                          style: GoogleFonts.mukta(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _launchExternal('tel:+919098544263'),
                    icon: const Icon(Icons.call_outlined, size: 14),
                    label: Text(
                      'Call Us',
                      style: GoogleFonts.mukta(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _brandRed,
                      side: const BorderSide(color: _brandRed),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Custom quotes for larger quantities',
                      style: GoogleFonts.mukta(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildExploreButton(compact: true),
                ],
              ),
            ],
          ),
        ),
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEyebrow(),
            const SizedBox(height: 6),
            _buildHeading(fontSize: 32),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: GoogleFonts.mukta(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
                height: 1.45,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBenefitRow(
              icon: Icons.inventory_2_outlined,
              title: 'Selected Products',
              subtitle: 'Handpicked products for bulk orders',
            ),
            const SizedBox(height: 22),
            _buildBenefitRow(
              icon: Icons.local_offer_outlined,
              title: 'Special Bulk Pricing',
              subtitle: 'Exclusive offers on larger quantities',
            ),
            const SizedBox(height: 22),
            _buildBenefitRow(
              icon: Icons.support_agent_rounded,
              title: 'Team Assistance',
              subtitle: 'Get quick support from our experts',
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanningBox(),
            const SizedBox(height: 14),
            _buildCallUsButton(),
          ],
        ),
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
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFDF2F2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 21, color: _brandRed),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.mukta(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.mukta(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  height: 1.25,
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
    return ViewAllPillButton(
      label: compact ? 'Explore All' : 'Explore Bulk Deals',
      compact: compact,
      isMobile: widget.isMobile,
      onTap: widget.onExploreBulkDeals,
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

