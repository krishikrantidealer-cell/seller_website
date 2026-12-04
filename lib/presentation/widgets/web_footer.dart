import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../category/category_detail_view.dart';
import '../wishlist/wishlist_view.dart';
import '../orders/my_orders_view.dart';
import '../sell_with_us/sell_with_us_view.dart';
import '../be_a_partner/be_a_partner_view.dart';
import '../technical/technical_search_view.dart';
import 'floating_whatsapp_button.dart';

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  static const Color _borderHairline = Color(0xFF2D2A28);
  static const Color _mutedText = Color(0xFF9CA3AF);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) {
        final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;

    return Container(
      width: double.infinity,
      color: const Color(0xFF1F1D1B),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 36,
              vertical: isMobile ? 28 : 44,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    if (w >= 1060) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 32, child: _brandColumn(context)),
                          const SizedBox(width: 32),
                          Expanded(flex: 17, child: _shopColumn(context)),
                          const SizedBox(width: 20),
                          Expanded(flex: 18, child: _supportLinksColumn(context)),
                          const SizedBox(width: 20),
                          Expanded(flex: 15, child: _companyColumn(context)),
                          const SizedBox(width: 28),
                          Expanded(flex: 30, child: _supportColumn(context)),
                        ],
                      );
                    }
                    if (w >= 640) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _brandColumn(context)),
                              const SizedBox(width: 24),
                              Expanded(child: _supportColumn(context)),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _shopColumn(context)),
                              const SizedBox(width: 20),
                              Expanded(child: _supportLinksColumn(context)),
                              const SizedBox(width: 20),
                              Expanded(child: _companyColumn(context)),
                            ],
                          ),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _brandColumn(context, compact: true, showScrollTop: true),
                        const SizedBox(height: 18),
                        _MobileFooterAccordion(
                          title: LanguageController.instance.tr('shop_heading'),
                          child: _shopColumn(context, hideTitle: true),
                        ),
                        _MobileFooterAccordion(
                          title: LanguageController.instance.tr('customer_support_heading'),
                          child: _supportLinksColumn(context, hideTitle: true),
                        ),
                        _MobileFooterAccordion(
                          title: LanguageController.instance.tr('company_heading'),
                          child: _companyColumn(context, hideTitle: true),
                        ),
                        const SizedBox(height: 16),
                        _supportColumn(context, compact: true),
                      ],
                    );
                  },
                ),

                Padding(
                  padding: EdgeInsets.only(
                    top: isMobile ? 26 : 40,
                    bottom: isMobile ? 16 : 20,
                  ),
                  child: const Divider(color: _borderHairline, height: 1),
                ),

                _buildBottomLegalRow(context),
              ],
            ),
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildBottomLegalRow(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        runSpacing: 10,
        children: [
          Text(
            '© 2026 Essential Bio Crop Science. ${LanguageController.instance.tr('all_rights_reserved')}',
            style: GoogleFonts.mukta(color: _mutedText, fontSize: 12),
          ),
          Wrap(
            spacing: 20,
            runSpacing: 6,
            children: [
              _footerLink(
                LanguageController.instance.tr('privacy_policy'),
                onTap: () => _showPolicyDialog(
                  context,
                  LanguageController.instance.tr('privacy_policy'),
                  'At ${AppConstants.appName}, we prioritize customer confidentiality. We only collect essential contact, shipping, and order details necessary to fulfill agricultural product deliveries. Your personal information is never sold or shared with unauthorized third parties. All online payments are encrypted through PCI-DSS compliant secure gateways.',
                ),
              ),
              _footerLink(
                LanguageController.instance.tr('terms_of_service'),
                onTap: () => _showPolicyDialog(
                  context,
                  LanguageController.instance.tr('terms_of_service'),
                  'All agricultural inputs, seeds, bio-fertilizers, and crop protection products listed on ${AppConstants.appName} are 100% genuine and verified. Recommendations, dosages, and application methods provided on this site are for general guidance; farmers are advised to adhere to product packaging instructions according to local soil and crop conditions.',
                ),
              ),
              _footerLink(
                LanguageController.instance.tr('refund_policy'),
                onTap: () => _showPolicyDialog(
                  context,
                  LanguageController.instance.tr('refund_policy'),
                  'We ensure complete peace of mind with our 7-day Easy Replacement & Refund guarantee for damaged, leaked, or incorrect shipments. Orders can be cancelled prior to warehouse dispatch through My Orders or by contacting our Farmer Support Helpline at ${AppConstants.helplineNumber}.',
                ),
              ),
              _footerLink(
                LanguageController.instance.tr('shipping_policy'),
                onTap: () => _showPolicyDialog(
                  context,
                  LanguageController.instance.tr('shipping_policy'),
                  'Orders placed on ${AppConstants.appName} are dispatched from verified agricultural warehouses across India. Most orders ship within 24–48 business hours with live tracking available in My Orders.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _brandColumn(BuildContext context, {bool compact = false, bool showScrollTop = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF3A1D20),
            Color(0xFF262322),
            Color(0xFF242120),
          ],
        ),
        border: Border.all(color: const Color(0xFF382F2E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SvgPicture.asset(
                  'assets/images/ebs_logo.svg',
                  height: 44,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.eco_rounded,
                          color: AppColors.primaryGreen, size: 22),
                      const SizedBox(width: 8),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'EBS ',
                              style: GoogleFonts.mukta(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryCrimson,
                              ),
                            ),
                            TextSpan(
                              text: 'Krishi Dukaan',
                              style: GoogleFonts.mukta(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showScrollTop)
                InkWell(
                  onTap: () {
                    final ctrl = PrimaryScrollController.maybeOf(context);
                    if (ctrl != null && ctrl.hasClients) {
                      ctrl.animateTo(
                        0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2F2B29),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF423D3A)),
                    ),
                    child: const Icon(Icons.arrow_upward_rounded, size: 17, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            LanguageController.instance.tr('everything_crops_need'),
            style: GoogleFonts.mukta(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
            'Explore crop-care products, compare pack sizes and find solutions for your farming needs.',
            style: GoogleFonts.mukta(
              color: _mutedText,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            LanguageController.instance.tr('follow_us'),
            style: GoogleFonts.mukta(
              color: const Color(0xFF9CA3AF),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          _buildSocialMediaRow(context),
        ],
      ),
    );
  }

  Widget _shopColumn(BuildContext context, {bool hideTitle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hideTitle) _columnTitle(LanguageController.instance.tr('shop_heading')),
        _footerLink(
          'Shop All Products',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoryDetailView(
                  initialCategoryId: 'all',
                ),
              ),
            );
          },
        ),
        _footerLink(
          'Insecticides',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoryDetailView(
                  initialCategoryId: 'crop-protection',
                  initialSubcategory: 'Insecticides',
                ),
              ),
            );
          },
        ),
        _footerLink(
          'Fungicides',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoryDetailView(
                  initialCategoryId: 'crop-protection',
                  initialSubcategory: 'Fungicides',
                ),
              ),
            );
          },
        ),
        _footerLink(
          'Bio & Organic Fertilizers',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoryDetailView(
                  initialCategoryId: 'fertilizers',
                  initialSubcategory: 'Bio Fertilizers',
                ),
              ),
            );
          },
        ),
        _footerLink(
          'Certified Hybrid Seeds',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CategoryDetailView(
                  initialCategoryId: 'seeds',
                ),
              ),
            );
          },
        ),
        _footerLink(
          'Research & Formulations',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TechnicalSearchView()),
            );
          },
        ),
      ],
    );
  }

  Widget _supportLinksColumn(BuildContext context, {bool hideTitle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hideTitle) _columnTitle(LanguageController.instance.tr('customer_support_heading')),
        _footerLink(
          LanguageController.instance.tr('my_saved_wishlist'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WishlistView()),
            );
          },
        ),
        _footerLink(
          LanguageController.instance.tr('track_your_order'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyOrdersView()),
            );
          },
        ),
        _footerLink(
          LanguageController.instance.tr('returns_refunds'),
          onTap: () => _showPolicyDialog(
            context,
            LanguageController.instance.tr('returns_refunds'),
            'We offer a 7-day Easy Replacement & Refund guarantee for damaged, leaked, or incorrect shipments. Contact our support helpline at ${AppConstants.helplineNumber}.',
          ),
        ),
        _footerLink(
          LanguageController.instance.tr('agronomist_consultation'),
          onTap: () async {
            final clean =
                AppConstants.helplineNumber.replaceAll(RegExp(r'[^0-9]'), '');
            final uri = Uri.parse(
                'https://wa.me/$clean?text=Hello%20EBS%20Agronomist%2C%20I%20need%20expert%20consultation%20for%20my%20crops.');
            try {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            } catch (_) {}
          },
        ),
        _footerLink(
          LanguageController.instance.tr('contact_support'),
          onTap: () async {
            final clean =
                AppConstants.helplineNumber.replaceAll(RegExp(r'[^0-9]'), '');
            final uri = Uri.parse('tel:$clean');
            try {
              await launchUrl(uri);
            } catch (_) {}
          },
        ),
      ],
    );
  }

  Widget _companyColumn(BuildContext context, {bool hideTitle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hideTitle) _columnTitle(LanguageController.instance.tr('company_heading')),
        _footerLink(
          LanguageController.instance.tr('nav_about_us'),
          onTap: () => _showPolicyDialog(
            context,
            'About ${AppConstants.appName}',
            'EBS Essential BioCrop Science is dedicated to pioneering agricultural biotechnology, high-yield crop nutrition, certified organic inputs, and verified hybrid seeds for farmers across India.',
          ),
        ),
        _footerLink(
          LanguageController.instance.tr('be_a_partner'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BeAPartnerView()),
            );
          },
        ),
        _footerLink(
          LanguageController.instance.tr('sell_with_us'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SellWithUsView()),
            );
          },
        ),
      ],
    );
  }

  Widget _supportColumn(BuildContext context, {bool compact = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        color: const Color(0xFF262322),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF35312F)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _columnTitle(LanguageController.instance.tr('get_in_touch')),
          _contactTile(
            iconBg: const Color(0xFF3A1F23),
            icon: const Icon(Icons.call_outlined,
                color: Color(0xFFF87171), size: 15),
            label: LanguageController.instance.tr('call_label'),
            value: AppConstants.helplineNumber,
            onTap: () async {
              final clean = AppConstants.helplineNumber
                  .replaceAll(RegExp(r'[^0-9]'), '');
              try {
                await launchUrl(Uri.parse('tel:$clean'));
              } catch (_) {}
            },
          ),
          const SizedBox(height: 12),
          _contactTile(
            iconBg: const Color(0xFF193224),
            icon: const CustomPaint(
              size: Size(15, 15),
              painter: WhatsAppIconPainter(color: Color(0xFF4ADE80)),
            ),
            label: LanguageController.instance.tr('whatsapp'),
            value: AppConstants.helplineNumber,
            onTap: () async {
              final clean = AppConstants.helplineNumber
                  .replaceAll(RegExp(r'[^0-9]'), '');
              final uri = Uri.parse(
                'https://wa.me/$clean?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20need%20support%20with%20my%20order%20or%20products.',
              );
              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {}
            },
          ),
          const SizedBox(height: 12),
          _contactTile(
            iconBg: const Color(0xFF2F2B29),
            icon: const Icon(Icons.mail_outline_rounded,
                color: Color(0xFFD1D5DB), size: 15),
            label: 'Email',
            value: AppConstants.supportEmail,
            onTap: () async {
              final uri = Uri.parse(
                'mailto:${AppConstants.supportEmail}?subject=EBS%20Krishi%20Dukaan%20Inquiry',
              );
              try {
                await launchUrl(uri);
              } catch (_) {}
            },
          ),
        ],
      ),
    );
  }

  Widget _contactTile({
    required Color iconBg,
    required Widget icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
          ),
          child: Center(child: icon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.mukta(
                  color: const Color(0xFF9CA3AF),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: content,
    );
  }

  Widget _buildSocialMediaRow(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: const [
        SocialIconButton(platform: SocialPlatform.whatsapp),
        SocialIconButton(platform: SocialPlatform.facebook),
        SocialIconButton(platform: SocialPlatform.instagram),
        SocialIconButton(platform: SocialPlatform.youtube),
      ],
    );
  }

  void _showPolicyDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        actionsPadding: const EdgeInsets.all(16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.shield_outlined, color: AppColors.primaryGreen, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(
            content,
            style: GoogleFonts.mukta(
              color: const Color(0xFFCBD5E1),
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Close',
              style: GoogleFonts.mukta(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _columnTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.mukta(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: 20,
            height: 2,
            color: const Color(0xFFC81E1E),
          ),
        ],
      ),
    );
  }

  Widget _footerLink(String label, {VoidCallback? onTap}) {
    return _FooterLinkWidget(label: label, onTap: onTap);
  }
}

class _FooterLinkWidget extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;

  const _FooterLinkWidget({required this.label, this.onTap});

  @override
  State<_FooterLinkWidget> createState() => _FooterLinkWidgetState();
}

class _FooterLinkWidgetState extends State<_FooterLinkWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 160),
            style: GoogleFonts.mukta(
              color: _isHovered ? Colors.white : const Color(0xFF9CA3AF),
              fontSize: 13,
              fontWeight: _isHovered ? FontWeight.w600 : FontWeight.w400,
            ),
            child: TrText(widget.label),
          ),
        ),
      ),
    );
  }
}

enum SocialPlatform {
  whatsapp(
    name: 'WhatsApp',
    tooltip: 'Chat with BioCrop on WhatsApp',
    url: 'https://wa.me/919098544263?text=Hello%20EBS%20BioCrop%20Science%2C%20I%20have%20an%20inquiry%20about%20your%20products.',
    color: Color(0xFF25D366),
  ),
  facebook(
    name: 'Facebook',
    tooltip: 'Follow BioCrop on Facebook',
    url: AppConstants.facebookUrl,
    color: Color(0xFF1877F2),
  ),
  instagram(
    name: 'Instagram',
    tooltip: 'Follow BioCrop on Instagram',
    url: AppConstants.instagramUrl,
    gradient: LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [
        Color(0xFFFCAF45),
        Color(0xFFF77737),
        Color(0xFFF04B46),
        Color(0xFFDD2A7B),
        Color(0xFF833AB4),
      ],
    ),
  ),
  youtube(
    name: 'YouTube',
    tooltip: 'Subscribe to BioCrop on YouTube',
    url: AppConstants.youtubeUrl,
    color: Color(0xFFFF0000),
  );

  final String name;
  final String tooltip;
  final String url;
  final Color? color;
  final Gradient? gradient;

  const SocialPlatform({
    required this.name,
    required this.tooltip,
    required this.url,
    this.color,
    this.gradient,
  });
}

class SocialIconButton extends StatefulWidget {
  final SocialPlatform platform;
  final VoidCallback? onTap;

  const SocialIconButton({
    super.key,
    required this.platform,
    this.onTap,
  });

  @override
  State<SocialIconButton> createState() => _SocialIconButtonState();
}

class _SocialIconButtonState extends State<SocialIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Widget iconWidget;
    switch (widget.platform) {
      case SocialPlatform.whatsapp:
        iconWidget = const CustomPaint(
          size: Size(18, 18),
          painter: WhatsAppIconPainter(color: Colors.white),
        );
        break;
      case SocialPlatform.facebook:
        iconWidget = const CustomPaint(
          size: Size(18, 18),
          painter: FacebookLogoPainter(),
        );
        break;
      case SocialPlatform.instagram:
        iconWidget = const CustomPaint(
          size: Size(18, 18),
          painter: InstagramLogoPainter(),
        );
        break;
      case SocialPlatform.youtube:
        iconWidget = const CustomPaint(
          size: Size(18, 18),
          painter: YouTubeLogoPainter(),
        );
        break;
    }

    return Tooltip(
      message: widget.platform.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap ??
              () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Opening ${widget.platform.name}...',
                      style: GoogleFonts.mukta(fontSize: 12.5),
                    ),
                    backgroundColor: AppColors.primaryDarkGreen,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    duration: const Duration(seconds: 2),
                  ),
                );
                final uri = Uri.parse(widget.platform.url);
                try {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } catch (_) {}
              },
          child: AnimatedScale(
            scale: _isHovered ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: widget.platform.color,
                gradient: widget.platform.gradient,
                shape: BoxShape.circle,
                boxShadow: _isHovered
                    ? [
                        BoxShadow(
                          color: (widget.platform.color ?? const Color(0xFFDD2A7B)).withValues(alpha: 0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              alignment: Alignment.center,
              child: iconWidget,
            ),
          ),
        ),
      ),
    );
  }
}

class FacebookLogoPainter extends CustomPainter {
  final Color color;
  const FacebookLogoPainter({this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final path = Path();
    path.moveTo(14.0, 13.5);
    path.lineTo(16.5, 13.5);
    path.lineTo(17.5, 9.5);
    path.lineTo(14.0, 9.5);
    path.lineTo(14.0, 7.5);
    path.cubicTo(14.0, 6.45, 14.75, 6.0, 15.8, 6.0);
    path.lineTo(17.5, 6.0);
    path.lineTo(17.5, 2.3);
    path.cubicTo(16.8, 2.15, 15.5, 2.0, 13.8, 2.0);
    path.cubicTo(9.9, 2.0, 7.5, 4.35, 7.5, 8.6);
    path.lineTo(7.5, 9.5);
    path.lineTo(5.0, 9.5);
    path.lineTo(5.0, 13.5);
    path.lineTo(7.5, 13.5);
    path.lineTo(7.5, 22.0);
    path.lineTo(14.0, 22.0);
    path.close();

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class InstagramLogoPainter extends CustomPainter {
  final Color color;
  const InstagramLogoPainter({this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final outerRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.2, 3.2, 17.6, 17.6),
      const Radius.circular(5.2),
    );
    canvas.drawRRect(outerRRect, strokePaint);
    canvas.drawCircle(const Offset(12.0, 12.0), 4.3, strokePaint);
    canvas.drawCircle(const Offset(16.8, 7.2), 1.25, fillPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class YouTubeLogoPainter extends CustomPainter {
  final Color color;
  const YouTubeLogoPainter({this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path();
    path.moveTo(9.5, 7.2);
    path.lineTo(16.8, 12.0);
    path.lineTo(9.5, 16.8);
    path.close();

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MobileFooterAccordion extends StatefulWidget {
  final String title;
  final Widget child;

  const _MobileFooterAccordion({
    required this.title,
    required this.child,
  });

  @override
  State<_MobileFooterAccordion> createState() => _MobileFooterAccordionState();
}

class _MobileFooterAccordionState extends State<_MobileFooterAccordion> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: GoogleFonts.mukta(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Color(0xFFC62828),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _expanded ? Icons.remove_rounded : Icons.add_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          widget.child,
          const SizedBox(height: 8),
        ],
        const Divider(height: 1, color: Color(0xFF2D2A28)),
      ],
    );
  }
}

