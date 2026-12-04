import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';

enum PolicyType {
  privacyPolicy(
    route: '/privacy-policy',
    title: 'Privacy Policy',
    subtitle: 'How Essential BioCrop Science collects, uses, and safeguards your personal information.',
    icon: Icons.privacy_tip_outlined,
  ),
  termsAndConditions(
    route: '/terms-and-conditions',
    title: 'Terms & Conditions',
    subtitle: 'Terms governing the use of EBS Krishi Dukaan, product purchases, and agricultural guidance.',
    icon: Icons.gavel_outlined,
  ),
  shippingPolicy(
    route: '/shipping-policy',
    title: 'Shipping Policy',
    subtitle: 'Pan-India dispatch timelines, delivery charges, and live order tracking.',
    icon: Icons.local_shipping_outlined,
  ),
  returnAndExchangePolicy(
    route: '/return-and-exchange-policy',
    title: 'Return & Exchange Policy',
    subtitle: '7-day easy replacement, return, and refund terms for damaged or incorrect deliveries.',
    icon: Icons.assignment_return_outlined,
  );

  final String route;
  final String title;
  final String subtitle;
  final IconData icon;

  const PolicyType({
    required this.route,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _PolicySection {
  final String heading;
  final String body;
  const _PolicySection(this.heading, this.body);
}

/// Dedicated legal & policy screen.
/// Note: Policy text intentionally remains in fixed English regardless of the
/// storefront language setting so legal terms stay exact and unaltered.
class PolicyPageView extends StatefulWidget {
  final PolicyType policyType;

  const PolicyPageView({super.key, required this.policyType});

  @override
  State<PolicyPageView> createState() => _PolicyPageViewState();
}

class _PolicyPageViewState extends State<PolicyPageView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute(widget.policyType.route);
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute(widget.policyType.route);
    super.dispose();
  }

  List<_PolicySection> _sectionsFor(PolicyType type) {
    switch (type) {
      case PolicyType.privacyPolicy:
        return [
          const _PolicySection(
            '1. Information We Collect',
            'When you browse, place an order, or contact support on ${AppConstants.appName}, we collect only the details required to fulfill your agricultural orders—such as your name, mobile number, delivery address, PIN code, and order history.',
          ),
          const _PolicySection(
            '2. How We Use Your Information',
            'Your information is used strictly to process orders, coordinate doorstep delivery via verified logistics partners, send order/tracking updates via SMS or WhatsApp, and provide crop-care support.',
          ),
          const _PolicySection(
            '3. Payment Security',
            'All online payments (UPI, cards, net banking, wallets) are processed through PCI-DSS compliant payment gateways (such as Shiprocket Fastrr / Razorpay). We never store your card numbers, CVV, or UPI PIN on our servers.',
          ),
          const _PolicySection(
            '4. Data Sharing & Confidentiality',
            'We never sell, rent, or trade your personal information to third-party marketers. Data is shared solely with authorized logistics carriers and payment processors strictly to complete your delivery.',
          ),
          _PolicySection(
            '5. Contact & Data Requests',
            'For any privacy questions or data removal requests, please contact our support team at ${AppConstants.supportEmail} or call ${AppConstants.helplineNumber}.',
          ),
        ];
      case PolicyType.termsAndConditions:
        return [
          const _PolicySection(
            '1. Acceptance of Terms',
            'By accessing or placing an order on ${AppConstants.appName}, you agree to be bound by these Terms & Conditions and all applicable Indian agricultural and e-commerce regulations.',
          ),
          const _PolicySection(
            '2. Authentic Agricultural Products',
            'All pesticides, bio-fertilizers, micronutrients, seeds, and farm inputs listed on ${AppConstants.appName} are 100% genuine and sourced directly from verified manufacturers and authorized distributors.',
          ),
          const _PolicySection(
            '3. Dosage & Agronomic Guidance',
            'Product descriptions, dosages, and crop recommendations provided on the website or by our support team are for general guidance. Farmers are advised to read the manufacturer label and adjust usage according to local soil, weather, and crop conditions.',
          ),
          const _PolicySection(
            '4. Pricing, Stock & Order Acceptance',
            'All prices are listed in Indian Rupees (INR) inclusive of applicable GST unless stated otherwise. Orders are subject to stock availability and pincode serviceability at the time of dispatch.',
          ),
          const _PolicySection(
            '5. Governing Law',
            'These terms are governed by the laws of India, and any disputes shall be subject to the jurisdiction of the courts where Essential BioCrop Science operates.',
          ),
        ];
      case PolicyType.shippingPolicy:
        return [
          const _PolicySection(
            '1. Pan-India Delivery Coverage',
            'We deliver across India to serviceable agricultural and residential PIN codes through trusted logistics partners including Shiprocket, Delhivery, and regional agri-carriers.',
          ),
          const _PolicySection(
            '2. Dispatch & Processing Time',
            'Orders placed on ${AppConstants.appName} are typically verified and dispatched from our partner warehouses within 24–48 business hours (excluding Sundays and public holidays).',
          ),
          const _PolicySection(
            '3. Delivery Timeline',
            'Standard delivery takes 3–7 business days depending on your PIN code and distance from the origin warehouse. Remote or rural locations may take an additional 1–2 days.',
          ),
          const _PolicySection(
            '4. Shipping Charges',
            'We offer Free Pan-India Delivery on eligible orders above ₹500. Any applicable delivery fee for smaller orders is shown transparently before checkout.',
          ),
          _PolicySection(
            '5. Live Order Tracking',
            'Once dispatched, you will receive an AWB tracking number and live shipment updates in the My Orders section. For delivery assistance, call ${AppConstants.helplineNumber}.',
          ),
        ];
      case PolicyType.returnAndExchangePolicy:
        return [
          const _PolicySection(
            '1. 7-Day Easy Return & Exchange Guarantee',
            '${AppConstants.appName} offers a 7-day Return & Exchange guarantee from the date of delivery if you receive a damaged, leaked, expired, or incorrect product.',
          ),
          const _PolicySection(
            '2. Eligibility Conditions',
            'To be eligible for a return or exchange, the item must be unused, in its original sealed packaging with batch number intact, and accompanied by unboxing photos/video in case of transit damage or missing items.',
          ),
          const _PolicySection(
            '3. Non-Returnable Items',
            'Products that have been opened, partially used, or damaged due to improper storage after delivery are not eligible for return or exchange unless a manufacturing defect is verified.',
          ),
          const _PolicySection(
            '4. Refund & Replacement Process',
            'Once your return request is verified, a replacement shipment is dispatched within 24–48 hours, or a full refund is initiated to your original payment method (or bank/UPI account for COD orders) within 5–7 business days.',
          ),
          _PolicySection(
            '5. How to Request a Return or Exchange',
            'To initiate a return or exchange, call or WhatsApp our support team at ${AppConstants.helplineNumber} or email ${AppConstants.supportEmail} with your Order ID.',
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 768;
    final sections = _sectionsFor(widget.policyType);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      endDrawer: const QuickCartDrawer(),
      body: Column(
        children: [
          const TopInfoBar(),
          MainNavHeader(
            onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
          if (!isMobile) const CategoryRibbon(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 36,
                      vertical: 12,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).maybePop(),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.primaryGreen.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 15,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Back',
                                      style: GoogleFonts.mukta(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                              child: Text(
                                'Home',
                                style: GoogleFonts.mukta(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                widget.policyType.title,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.mukta(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 14 : 36,
                      vertical: isMobile ? 20 : 32,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(isMobile ? 18 : 28),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF14532D), Color(0xFF166534)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1814532D),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      widget.policyType.icon,
                                      size: isMobile ? 24 : 30,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'OFFICIAL STORE POLICY',
                                          style: GoogleFonts.mukta(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                            color: const Color(0xFFBBF7D0),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.policyType.title,
                                          style: GoogleFonts.mukta(
                                            fontSize: isMobile ? 22 : 28,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          widget.policyType.subtitle,
                                          style: GoogleFonts.mukta(
                                            fontSize: isMobile ? 12.5 : 14,
                                            color: Colors.white.withValues(alpha: 0.9),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            ...sections.map(
                              (s) => Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: EdgeInsets.all(isMobile ? 16 : 22),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.heading,
                                      style: GoogleFonts.mukta(
                                        fontSize: isMobile ? 15.5 : 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      s.body,
                                      style: GoogleFonts.mukta(
                                        fontSize: isMobile ? 13.5 : 14.5,
                                        color: AppColors.textSecondary,
                                        height: 1.6,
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
                  ),
                  const WebFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
