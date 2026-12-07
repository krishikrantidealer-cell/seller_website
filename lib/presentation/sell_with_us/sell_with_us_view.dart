import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/web_footer.dart';
import '../be_a_partner/be_a_partner_view.dart';

class SellWithUsView extends StatefulWidget {
  const SellWithUsView({super.key});

  @override
  State<SellWithUsView> createState() => _SellWithUsViewState();
}

class _SellWithUsViewState extends State<SellWithUsView> {
  final _scrollController = ScrollController();
  final Set<int> _expandedFaqIndices = {0};

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/sell-with-us');
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/sell-with-us');
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final clean = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    final clean = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$clean?text=Hello%20EBS,%20I%20want%20to%20register%20as%20a%20seller');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _sendEmail(String email) async {
    final uri = Uri.parse('mailto:$email?subject=Seller%20Partnership%20Inquiry%20-%20EBS');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // Sticky Top Info Bar & Navigation Header
          Container(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TopInfoBar(),
                MainNavHeader(),
              ],
            ),
          ),

          // Main Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  // Breadcrumb
                  _buildBreadcrumb(context, isMobile),

                  // Hero Banner
                  _buildHeroBanner(context, isMobile),

                  // Approved Stat Strip under Hero
                  _buildStatStripUnderHero(isMobile),

                  // Key Benefits (Why Sell with Us)
                  _buildWhySellSection(isMobile),

                  // How to Sell (4-Step Process)
                  _buildHowItWorksSection(isMobile),

                  // Guarantee Banner
                  _buildGuaranteeBanner(isMobile),

                  // Partner CTA Section
                  _buildPartnerCtaSection(context, isMobile),

                  // 24x7 Seller Support Card
                  _buildSupportSection(isMobile),

                  // FAQs Section
                  _buildFaqSection(isMobile),

                  const SizedBox(height: 48),

                  // Web Footer
                  const WebFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb(BuildContext context, bool isMobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Row(
            children: [
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8E8E8),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.primaryCrimson.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_rounded, size: 15, color: AppColors.primaryCrimson),
                      const SizedBox(width: 5),
                      TrText(
                        'Back',
                        style: GoogleFonts.mukta(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryCrimson,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                child: TrText(
                  'Home',
                  style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
              const SizedBox(width: 6),
              TrText(
                'Sell with Us',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDarkCrimson,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner(BuildContext context, bool isMobile) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF801417), Color(0xFFA61E22), Color(0xFFC81E1E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: isMobile ? 36 : 56,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded, color: Color(0xFFFDE68A), size: 16),
                    const SizedBox(width: 8),
                    TrText(
                      'EBS DIRECT SELLER & PARTNER NETWORK',
                      style: GoogleFonts.mukta(
                        color: Colors.white,
                        fontSize: isMobile ? 10.5 : 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Title
              TrText(
                'Grow Your Agri Business Across India',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 26 : 42,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 14),

              // Subtitle
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: TrText(
                  '2,00,000+ orders · 50,000+ farmers · 15,000+ pincodes · 10,000+ verified retailers · 25+ states. List your pesticides, fertilizers, bio-stimulants, and seeds on EBS Krishi Dukaan with zero upfront listing costs.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 13 : 16.5,
                    color: const Color(0xFFE2E8F0),
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // CTA Buttons
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BeAPartnerView()),
                      );
                    },
                    icon: const Icon(Icons.handshake_rounded, size: 20),
                    label: TrText(
                      'Be a Partner',
                      style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF801417),
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 4,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _makePhoneCall(AppConstants.helplineNumber),
                    icon: const Icon(Icons.phone_in_talk_rounded, size: 19, color: Colors.white),
                    label: TrText(
                      'Seller Support: ${AppConstants.helplineNumber}',
                      style: GoogleFonts.mukta(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white, width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),

              // Quick Metrics
              Wrap(
                alignment: WrapAlignment.center,
                spacing: isMobile ? 12 : 28,
                runSpacing: 12,
                children: [
                  _buildMetricBadge(Icons.groups_rounded, '50,000+ Farmers', 'Pan-India Farmer Base'),
                  _buildMetricBadge(Icons.local_shipping_outlined, 'Fast Logistics', 'Optional Doorstep Pickup'),
                  _buildMetricBadge(Icons.money_off_rounded, '₹0 Upfront Cost', 'Zero Listing Charges'),
                  _buildMetricBadge(Icons.account_balance_wallet_outlined, 'Direct Bank Payouts', '10-12 Working Days'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatStripUnderHero(bool isMobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 36,
        vertical: isMobile ? 16 : 22,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 28,
              vertical: isMobile ? 14 : 18,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8F6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF3D8D6)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: isMobile ? 18 : 32,
              runSpacing: 14,
              children: [
                _buildStatStripItem('2,00,000+', 'Orders Delivered'),
                _buildStatStripItem('50,000+', 'Active Farmers'),
                _buildStatStripItem('15,000+', 'Pincodes Covered'),
                _buildStatStripItem('10,000+', 'Verified Retailers • 25+ States'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatStripItem(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TrText(
          value,
          style: GoogleFonts.mukta(
            color: const Color(0xFFA61E22),
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        TrText(
          label,
          style: GoogleFonts.mukta(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricBadge(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFFDE68A), size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TrText(
                title,
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TrText(
                subtitle,
                style: GoogleFonts.mukta(
                  color: const Color(0xFFCBD5E1),
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWhySellSection(bool isMobile) {
    final benefits = [
      (
        icon: Icons.public_rounded,
        title: 'Pan-India Farmer & Retailer Reach',
        desc: '50,000+ farmers and 10,000+ verified retailers across 25+ states actively buying agri-inputs.',
        color: const Color(0xFFA61E22),
      ),
      (
        icon: Icons.verified_user_outlined,
        title: 'Prepaid + Partial COD Only',
        desc: 'Prepaid + Partial COD Only: no junk orders, lower RTO, and higher confirmed delivery success.',
        color: const Color(0xFFC81E1E),
      ),
      (
        icon: Icons.sell_outlined,
        title: 'List at Your Own Pricing',
        desc: 'Set your own MRP, selling price, pack-size variants, and dealer margins with full pricing control.',
        color: const Color(0xFF0284C7),
      ),
      (
        icon: Icons.person_pin_rounded,
        title: 'Dedicated Account Manager',
        desc: 'Dedicated Account Manager for early partners to assist with onboarding, catalog setup, and order growth.',
        color: const Color(0xFF7C3AED),
      ),
      (
        icon: Icons.local_shipping_outlined,
        title: 'Flexible Shipping & Pickup',
        desc: 'Use EBS Krishi Dukaan doorstep pickup or ship via your own preferred logistics partner.',
        color: const Color(0xFFD97706),
      ),
      (
        icon: Icons.account_balance_outlined,
        title: 'Secure & Timely Payments',
        desc: 'Payments are directly deposited into your verified bank account within 10-12 business days after delivery.',
        color: const Color(0xFFB91C1C),
      ),
      (
        icon: Icons.payments_outlined,
        title: 'Zero Fixed Listing Costs',
        desc: 'Zero listing charges and zero recurring monthly subscription costs to get started on EBS Krishi Dukaan.',
        color: const Color(0xFFDC2626),
      ),
      (
        icon: Icons.support_agent_rounded,
        title: 'Dedicated Seller Support (10 AM – 7 PM)',
        desc: 'Mon–Sat, 10:00 AM – 7:00 PM onboarding & catalog support via phone (+91 9098544263) and WhatsApp.',
        color: const Color(0xFFA61E22),
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            children: [
              TrText(
                'WHY SELL ON EBS KRISHI DUKAAN?',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryCrimson,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              TrText(
                'Built to Supercharge Your Agri-Business',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 22 : 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 36),
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth < 650
                      ? 1
                      : (constraints.maxWidth < 1100 ? 2 : 4);

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      mainAxisExtent: isMobile ? 180 : 190,
                    ),
                    itemCount: benefits.length,
                    itemBuilder: (context, index) {
                      final item = benefits[index];
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(item.icon, color: item.color, size: 24),
                            ),
                            const SizedBox(height: 14),
                            TrText(
                              item.title,
                              style: GoogleFonts.mukta(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: TrText(
                                item.desc,
                                style: GoogleFonts.mukta(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksSection(bool isMobile) {
    final steps = [
      (
        step: '1',
        title: 'Set up your Seller Account',
        desc: 'Submit your business details, bank account, and required documents: GST Certificate, PAN Card, and Pesticide / Fertilizer / Seed license.',
        icon: Icons.person_add_alt_1_rounded,
      ),
      (
        step: '2',
        title: 'List Your Products',
        desc: 'Add description, pack sizes, your own pricing, and formulation specs so farmers and retailers buy with confidence.',
        icon: Icons.playlist_add_check_rounded,
      ),
      (
        step: '3',
        title: 'Ship Orders (EBS Pickup Optional)',
        desc: 'Pack confirmed orders safely. EBS doorstep pickup is optional — you can opt for EBS logistics pickup or dispatch through your own courier.',
        icon: Icons.local_shipping_rounded,
      ),
      (
        step: '4',
        title: 'Get Paid on Time',
        desc: 'Your payment is directly deposited into your bank account within 10-12 working days with full accounting transparency.',
        icon: Icons.currency_rupee_rounded,
      ),
    ];

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            children: [
              TrText(
                'SIMPLE 4-STEP PROCESS',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryCrimson,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              TrText(
                'How to Sell on EBS Krishi Dukaan',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 22 : 32,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 36),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 900;
                  if (isNarrow) {
                    return Column(
                      children: steps.map((s) => _buildStepCard(s, isMobile: true)).toList(),
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: steps.map((s) => Expanded(child: _buildStepCard(s, isMobile: false))).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepCard(({String desc, IconData icon, String step, String title}) s, {required bool isMobile}) {
    return Container(
      margin: EdgeInsets.all(isMobile ? 8 : 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFF801417),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: TrText(
                  s.step,
                  style: GoogleFonts.mukta(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(s.icon, color: AppColors.primaryCrimson, size: 28),
            ],
          ),
          const SizedBox(height: 18),
          TrText(
            s.title,
            style: GoogleFonts.mukta(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
            s.desc,
            style: GoogleFonts.mukta(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuaranteeBanner(bool isMobile) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF801417),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              TrText(
                'WHAT WE GUARANTEE FOR EVERY SELLER',
                style: GoogleFonts.mukta(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFFDE68A),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              TrText(
                'Sell with EBS Krishi Dukaan',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 20 : 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  _buildGuaranteeChip('Prepaid + Partial COD'),
                  _buildGuaranteeChip('Own Pricing'),
                  _buildGuaranteeChip('Better Profit Margins'),
                  _buildGuaranteeChip('Zero Upfront Listing Cost'),
                  _buildGuaranteeChip('Hassle-Free Timely Payments'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuaranteeChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFFFDE68A), size: 16),
          const SizedBox(width: 8),
          TrText(
            label,
            style: GoogleFonts.mukta(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerCtaSection(BuildContext context, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 36, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Container(
            padding: EdgeInsets.all(isMobile ? 24 : 40),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFA61E22), Color(0xFF801417)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF801417).withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.handshake_rounded, color: Colors.white, size: 34),
                ),
                const SizedBox(height: 18),
                TrText(
                  'Ready to Partner with Us?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 22 : 30,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: TrText(
                    "Join India's fast-growing agricultural network on EBS Krishi Dukaan. Fill up our partner form and our team will call you within 24 hours.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.mukta(
                      fontSize: isMobile ? 13 : 15.5,
                      color: const Color(0xFFF8E8E8),
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BeAPartnerView()),
                        );
                      },
                      icon: const Icon(Icons.description_rounded, size: 19),
                      label: TrText(
                        'Be a Partner',
                        style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF801417),
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 3,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _makePhoneCall(AppConstants.helplineNumber),
                      icon: const Icon(Icons.phone_in_talk_rounded, size: 19, color: Colors.white),
                      label: TrText(
                        'Call: ${AppConstants.helplineNumber}',
                        style: GoogleFonts.mukta(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white, width: 1.5),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openWhatsApp(AppConstants.helplineNumber),
                      icon: const Icon(Icons.chat_rounded, size: 19),
                      label: TrText(
                        'WhatsApp',
                        style: GoogleFonts.mukta(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 3,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupportSection(bool isMobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 42),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Container(
            padding: EdgeInsets.all(isMobile ? 20 : 32),
            decoration: BoxDecoration(
              color: const Color(0xFFF8E8E8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7D8D5)),
            ),
            child: Column(
              children: [
                TrText(
                  'DEDICATED SELLER SUPPORT (MON–SAT, 10 AM – 7 PM)',
                  style: GoogleFonts.mukta(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF801417),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  'Have Questions About Partnering With Us?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: isMobile ? 18 : 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  'Our Seller Helpdesk is ready to assist you with registration, logistics, and account verification.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _makePhoneCall(AppConstants.helplineNumber),
                      icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
                      label: TrText(
                        AppConstants.helplineNumber,
                        style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF801417),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openWhatsApp(AppConstants.helplineNumber),
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: TrText(
                        'WhatsApp: ${AppConstants.helplineNumber}',
                        style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _sendEmail('sales@essentialbiocropscience.com'),
                      icon: const Icon(Icons.email_outlined, size: 18),
                      label: TrText(
                        'sales@essentialbiocropscience.com',
                        style: GoogleFonts.mukta(fontWeight: FontWeight.w600, color: const Color(0xFF801417)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF801417)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFaqSection(bool isMobile) {
    final faqs = [
      (
        q: 'How much does it cost to register and sell on EBS Krishi Dukaan?',
        a: 'Registration and product catalog listing on EBS Krishi Dukaan are 100% FREE. There are no upfront fees, setup costs, or monthly subscriptions.',
      ),
      (
        q: 'What payment modes do buyers use on EBS Krishi Dukaan?',
        a: 'Buyers on EBS Krishi Dukaan use Prepaid and Partial COD only. This eliminates junk orders, drastically reduces RTO rates, and ensures higher successful deliveries for sellers.',
      ),
      (
        q: 'Can I set my own prices on EBS Krishi Dukaan?',
        a: 'Yes, you have full control to list products at your own pricing, pack sizes, and margins.',
      ),
      (
        q: 'Which product categories can I sell on EBS Krishi Dukaan?',
        a: 'You can sell Pesticides, Insecticides, Fungicides, Herbicides, Fertilizers, Bio-Stimulants, Seeds, Micronutrients, and Agricultural Equipment (with valid regulatory licenses where required).',
      ),
      (
        q: 'Who manages shipping and customer order fulfillment on EBS Krishi Dukaan?',
        a: 'EBS Krishi Dukaan offers optional doorstep pickup from your manufacturing plant, warehouse, or store, or you can choose to dispatch orders via your own courier partner.',
      ),
      (
        q: 'When and how do I receive payments for my sales on EBS Krishi Dukaan?',
        a: 'Payments are directly transferred into your verified bank account via NEFT/RTGS within 10 to 12 working days after the order has been delivered, with complete invoice reconciliation.',
      ),
      (
        q: 'What documents are required to begin selling on EBS Krishi Dukaan?',
        a: 'To start selling, you need: (1) A valid Business PAN Card, (2) GST Registration Certificate, (3) Active Bank Account details / Cancelled Cheque, and (4) Valid Pesticide, Fertilizer, or Seed manufacturing/dealer license.',
      ),
      (
        q: 'Can I sell across all Indian states on EBS Krishi Dukaan?',
        a: 'Yes, you can sell across 25+ states and 15,000+ pin codes nationwide through EBS Krishi Dukaan.',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 36, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              TrText(
                'FREQUENTLY ASKED QUESTIONS',
                style: GoogleFonts.mukta(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryCrimson,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              TrText(
                'Everything You Need to Know About Selling',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 20 : 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 28),
              for (int i = 0; i < faqs.length; i++) ...[
                _buildFaqItem(i, faqs[i].q, faqs[i].a),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqItem(int index, String question, String answer) {
    final isExpanded = _expandedFaqIndices.contains(index);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExpanded ? AppColors.primaryCrimson.withValues(alpha: 0.4) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isExpanded ? 0.03 : 0.01),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedFaqIndices.remove(index);
                } else {
                  _expandedFaqIndices.add(index);
                }
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TrText(
                      question,
                      style: GoogleFonts.mukta(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isExpanded ? const Color(0xFF801417) : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: isExpanded ? AppColors.primaryCrimson : AppColors.textMuted,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(color: Color(0xFFF1F5F9), height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TrText(
                  answer,
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
