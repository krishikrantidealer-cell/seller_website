import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';

class WhyShopWithEbsSection extends StatelessWidget {
  const WhyShopWithEbsSection({super.key});

  static const Color _brandRed = Color(0xFFC62828);

  static List<_WhyShopItem> get _items {
    final l = LanguageController.instance;
    return [
      _WhyShopItem(
        step: '01',
        icon: Icons.verified_user_outlined,
        title: l.tr('genuine_products'),
        description: l.tr('genuine_products_desc'),
      ),
      _WhyShopItem(
        step: '02',
        icon: Icons.forum_outlined,
        title: l.tr('expert_crop_guidance'),
        description: l.tr('expert_crop_guidance_desc'),
      ),
      _WhyShopItem(
        step: '03',
        icon: Icons.credit_card_outlined,
        title: l.tr('secure_payments'),
        description: l.tr('secure_payments_desc'),
      ),
      _WhyShopItem(
        step: '04',
        icon: Icons.local_shipping_outlined,
        title: l.tr('pan_india_delivery'),
        description: l.tr('pan_india_delivery_desc'),
      ),
    ];
  }

  Future<void> _launchExternal(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageController.instance,
      builder: (context, _) {
        return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < 680;
        final isTablet = width >= 680 && width < 1024;

        if (isMobile) {
          return _buildMobileSection();
        }

        return CustomPaint(
          painter: _RollingHillsBackgroundPainter(),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 28,
              vertical: isMobile ? 32 : 52,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    Text(
                      LanguageController.instance.tr('why_shop_with_us'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 11 : 12,
                        fontWeight: FontWeight.w800,
                        color: _brandRed,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: GoogleFonts.mukta(
                          fontSize: isMobile ? 24 : 32,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                        children: [
                          TextSpan(text: LanguageController.instance.tr('why_shop_with')),
                          const TextSpan(
                            text: 'EBS?',
                            style: TextStyle(color: _brandRed),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 18 : 38),

                    if (!isMobile && !isTablet)
                      _buildDesktopTimelineCards()
                    else
                      _buildGridCards(isMobile: isMobile),

                    SizedBox(height: isMobile ? 16 : 28),
                    _buildHelpBar(isMobile),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
      },
    );
  }

  Widget _buildMobileSection() {
    final l = LanguageController.instance;
    final mobileCards = [
      (
        icon: Icons.verified_user_outlined,
        iconBg: const Color(0xFFFEE2E2),
        iconColor: _brandRed,
        title: l.tr('product_confidence'),
        desc: l.tr('product_confidence_desc'),
      ),
      (
        icon: Icons.local_shipping_outlined,
        iconBg: const Color(0xFFFEE2E2),
        iconColor: _brandRed,
        title: l.tr('pan_india_reach'),
        desc: l.tr('pan_india_reach_desc'),
      ),
      (
        icon: Icons.headset_mic_outlined,
        iconBg: const Color(0xFFFEE2E2),
        iconColor: _brandRed,
        title: l.tr('expert_guidance'),
        desc: l.tr('expert_guidance_desc'),
      ),
      (
        icon: Icons.chat_bubble_outline_rounded,
        iconBg: const Color(0xFFF8E8E8),
        iconColor: const Color(0xFFA61E22),
        title: l.tr('dedicated_support'),
        desc: l.tr('dedicated_support_desc'),
      ),
    ];

    return Container(
      width: double.infinity,
      color: const Color(0xFFFDF8F4),
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 18, height: 2, color: _brandRed),
              const SizedBox(width: 8),
              Text(
                LanguageController.instance.tr('the_ebs_advantage'),
                style: GoogleFonts.mukta(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _brandRed,
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: GoogleFonts.mukta(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.15,
              ),
              children: [
                TextSpan(text: LanguageController.instance.tr('why_shop_with')),
                const TextSpan(text: 'EBS?', style: TextStyle(color: _brandRed)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (int row = 0; row < 2; row++) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int col = 0; col < 2; col++) ...[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF1ECE7)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x07000000),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: mobileCards[row * 2 + col].iconBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                mobileCards[row * 2 + col].icon,
                                size: 18,
                                color: mobileCards[row * 2 + col].iconColor,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              mobileCards[row * 2 + col].title,
                              style: GoogleFonts.mukta(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mobileCards[row * 2 + col].desc,
                              style: GoogleFonts.mukta(
                                fontSize: 11.5,
                                height: 1.35,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (col == 0) const SizedBox(width: 10),
                  ],
                ],
              ),
            ),
            if (row == 0) const SizedBox(height: 10),
          ],
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1F1D1B), Color(0xFF47161B)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LanguageController.instance.tr('need_help_choosing'),
                  style: GoogleFonts.mukta(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  LanguageController.instance.tr('need_help_choosing_desc'),
                  style: GoogleFonts.mukta(
                    fontSize: 12,
                    color: const Color(0xFFD1D5DB),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _launchExternal('tel:+919098544263'),
                        icon: const Icon(Icons.headset_mic_outlined, size: 15),
                        label: Text(
                          LanguageController.instance.tr('ask_expert'),
                          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _launchExternal(
                          'https://wa.me/919098544263?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20need%20help%20choosing%20a%20product.',
                        ),
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                        label: Text(
                          LanguageController.instance.tr('whatsapp'),
                          style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF43A047),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    );
  }

  Widget _buildDesktopTimelineCards() {
    return Column(
      children: [
        // Numbered step badges connected by a subtle horizontal line
        SizedBox(
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 130,
                right: 130,
                child: Container(
                  height: 1.5,
                  color: const Color(0xFFC5E1C5),
                ),
              ),
              Row(
                children: [
                  for (int i = 0; i < _items.length; i++) ...[
                    Expanded(
                      child: Center(child: _StepBadge(step: _items[i].step)),
                    ),
                    if (i < _items.length - 1) const SizedBox(width: 18),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < _items.length; i++) ...[
                Expanded(child: _WhyShopCard(item: _items[i])),
                if (i < _items.length - 1) const SizedBox(width: 18),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGridCards({required bool isMobile}) {
    final gap = isMobile ? 10.0 : 16.0;
    return Column(
      children: [
        for (int row = 0; row < 2; row++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int col = 0; col < 2; col++) ...[
                  Expanded(
                    child: isMobile
                        ? _WhyShopCard(
                            item: _items[row * 2 + col],
                            isCompact: true,
                          )
                        : Column(
                            children: [
                              _StepBadge(step: _items[row * 2 + col].step),
                              const SizedBox(height: 10),
                              Expanded(
                                child: _WhyShopCard(item: _items[row * 2 + col]),
                              ),
                            ],
                          ),
                  ),
                  if (col == 0) SizedBox(width: gap),
                ],
              ],
            ),
          ),
          if (row == 0) SizedBox(height: isMobile ? 10 : 18),
        ],
      ],
    );
  }

  Widget _buildHelpBar(bool isMobile) {
    final whatsappBtn = ElevatedButton.icon(
      onPressed: () => _launchExternal(
        'https://wa.me/919098544263?text=Hello%20EBS%20Krishi%20Dukaan%2C%20I%20need%20help%20choosing%20the%20right%20product.',
      ),
      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            LanguageController.instance.tr('whatsapp_us'),
            style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_rounded, size: 15),
        ],
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF43A047),
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    final expertBtn = OutlinedButton.icon(
      onPressed: () => _launchExternal('tel:+919098544263'),
      icon: const Icon(Icons.headset_mic_outlined, size: 16),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            LanguageController.instance.tr('ask_expert'),
            style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_rounded, size: 15),
        ],
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _brandRed,
        side: const BorderSide(color: _brandRed, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical: isMobile ? 16 : 18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEBF5EA),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.headset_mic_outlined,
                        color: AppColors.primaryDarkCrimson,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LanguageController.instance.tr('need_help_choosing'),
                            style: GoogleFonts.mukta(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            LanguageController.instance.tr('need_help_choosing_desc'),
                            style: GoogleFonts.mukta(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: whatsappBtn)),
                    const SizedBox(width: 8),
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: expertBtn)),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEBF5EA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.headset_mic_outlined,
                    color: AppColors.primaryDarkCrimson,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LanguageController.instance.tr('need_help_choosing'),
                        style: GoogleFonts.mukta(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        LanguageController.instance.tr('need_help_choosing_desc'),
                        style: GoogleFonts.mukta(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                whatsappBtn,
                const SizedBox(width: 10),
                expertBtn,
              ],
            ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String step;
  const _StepBadge({required this.step});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F1B5E20),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        step,
        style: GoogleFonts.mukta(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _WhyShopCard extends StatefulWidget {
  final _WhyShopItem item;
  final bool isCompact;

  const _WhyShopCard({required this.item, this.isCompact = false});

  @override
  State<_WhyShopCard> createState() => _WhyShopCardState();
}

class _WhyShopCardState extends State<_WhyShopCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered ? const Color(0xFF43A047) : const Color(0xFFE5E7EB),
            width: _hovered ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered ? const Color(0x161B5E20) : const Color(0x0A000000),
              blurRadius: _hovered ? 18 : 12,
              offset: Offset(0, _hovered ? 8 : 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: widget.isCompact ? 14 : 22,
              child: CustomPaint(
                painter: _CardBottomWavePainter(isHighlighted: _hovered),
              ),
            ),
            if (widget.isCompact)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.item.step,
                    style: GoogleFonts.mukta(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                widget.isCompact ? 12 : 18,
                widget.isCompact ? 18 : 28,
                widget.isCompact ? 12 : 18,
                widget.isCompact ? 22 : 38,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: widget.isCompact ? 44 : 60,
                    height: widget.isCompact ? 44 : 60,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEBF5EA),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.item.icon,
                      size: widget.isCompact ? 22 : 28,
                      color: AppColors.primaryDarkCrimson,
                    ),
                  ),
                  SizedBox(height: widget.isCompact ? 10 : 16),
                  Text(
                    widget.item.title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.mukta(
                      fontSize: widget.isCompact ? 13.5 : 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDarkCrimson,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: widget.isCompact ? 4 : 8),
                  Text(
                    widget.item.description,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.mukta(
                      fontSize: widget.isCompact ? 11.5 : 13,
                      height: 1.38,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBottomWavePainter extends CustomPainter {
  final bool isHighlighted;
  _CardBottomWavePainter({required this.isHighlighted});

  @override
  void paint(Canvas canvas, Size size) {
    final softWave = Path()
      ..moveTo(0, size.height * 0.45)
      ..quadraticBezierTo(size.width * 0.28, 0, size.width * 0.58, size.height * 0.48)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.85, size.width, size.height * 0.3)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      softWave,
      Paint()..color = const Color(0xFFDDF0DA),
    );

    final bottomRim = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.45, size.height * 0.45, size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      bottomRim,
      Paint()
        ..color = isHighlighted ? const Color(0xFF43A047) : const Color(0xFF7CB342).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _CardBottomWavePainter oldDelegate) =>
      oldDelegate.isHighlighted != isHighlighted;
}

class _RollingHillsBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFDF9F3),
    );

    final backHill = Path()
      ..moveTo(0, size.height * 0.74)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.67, size.width * 0.55, size.height * 0.74)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.80, size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backHill, Paint()..color = const Color(0xFFEAF2E4));

    final frontHill = Path()
      ..moveTo(0, size.height * 0.82)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.88, size.width * 0.7, size.height * 0.81)
      ..quadraticBezierTo(size.width * 0.88, size.height * 0.78, size.width, size.height * 0.83)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = const Color(0xFFDDEBD4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WhyShopItem {
  final String step;
  final IconData icon;
  final String title;
  final String description;

  const _WhyShopItem({
    required this.step,
    required this.icon,
    required this.title,
    required this.description,
  });
}
