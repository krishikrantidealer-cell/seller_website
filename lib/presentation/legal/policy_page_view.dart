import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
    subtitle:
        'Last Updated: 4 December 2026 • Welcome to EBS Krishi Dukaan (www.ebskrishidukaan.com), an online agricultural marketplace operated by Essential Bio Crop Science.',
    icon: Icons.privacy_tip_outlined,
  ),
  termsAndConditions(
    route: '/terms-and-conditions',
    title: 'Terms & Conditions',
    subtitle:
        'Last Updated: 4 December 2026 • These Terms & Conditions govern your access to and use of EBS Krishi Dukaan (www.ebskrishidukaan.com), operated by Essential Bio Crop Science.',
    icon: Icons.gavel_outlined,
  ),
  shippingPolicy(
    route: '/shipping-policy',
    title: 'Shipping & Delivery Policy',
    subtitle:
        'Last Updated: 4 December 2026 • Order processing, shipping, delivery timelines, and related procedures for EBS Krishi Dukaan.',
    icon: Icons.local_shipping_outlined,
  ),
  returnAndExchangePolicy(
    route: '/return-and-exchange-policy',
    title: 'Return & Refund Policy',
    subtitle:
        'Last Updated: 4 December 2026 • Conditions under which returns, replacements, cancellations, and refunds may be requested on EBS Krishi Dukaan.',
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

/// Dedicated legal & policy screen using the official EBS Krishi Dukaan policy text.
/// Policy text intentionally remains in fixed English regardless of storefront language.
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
        return const [
          _PolicySection(
            'Overview',
            'At EBS Krishi Dukaan, we respect your privacy and are committed to protecting the personal information of our customers, farmers, retailers, dealers and other website users.\n\nThis Privacy Policy explains how we collect, use, store, process and protect your information when you visit our website, create an account, place an order or use our services.',
          ),
          _PolicySection(
            '1. Information We Collect',
            'A. Personal Information\n• Full name\n• Mobile number\n• Email address\n• Billing and shipping address\n• City, district, state and PIN code\n\nB. Business Information\nFor dealers, retailers, wholesalers and business customers, we may collect:\n• Business or shop name\n• GSTIN, where applicable\n• Business registration details\n• Agricultural input trade licence details, where applicable\n• Business address and contact information\n\nC. Transaction Information\n• Order details and order history\n• Products purchased\n• Payment status\n• Transaction references\n• Cancellation and refund information\nWe do not store complete debit card, credit card or UPI credentials on our servers. Payments are processed through third-party payment service providers.\n\nD. Technical Information\nWe may automatically collect:\n• IP address\n• Browser and device information\n• Website browsing activity\n• Cookies and similar technologies\n• Referral sources\n• Website usage and interaction data',
          ),
          _PolicySection(
            '2. How We Use Your Information',
            'We use your information for the following purposes:\n• To create and manage customer accounts.\n• To process, confirm and deliver orders.\n• To communicate order and shipment updates.\n• To provide customer support.\n• To process cancellations, returns and refunds.\n• To verify dealer and seller information.\n• To improve website functionality and user experience.\n• To share relevant product information, offers and promotional communications, subject to applicable consent requirements.\n• To prevent fraudulent transactions and unauthorised activities.\n• To comply with applicable legal and regulatory requirements.',
          ),
          _PolicySection(
            '3. Sharing of Information',
            'We may share relevant information with trusted third parties when necessary to operate our marketplace and provide our services:\n• Sellers and Suppliers: To process and fulfil customer orders.\n• Logistics Partners: To arrange product pickup, transportation and delivery.\n• Payment Service Providers: To process online transactions securely.\n• Technology Partners: For website hosting, analytics, customer support and operational services.\n• Government and Regulatory Authorities: Where disclosure is required under applicable laws.\n\nWe do not sell customers\' personal information to third parties for their independent marketing purposes.',
          ),
          _PolicySection(
            '4. Cookies and Tracking Technologies',
            'Our website uses strictly necessary first-party cookies and local storage to preserve order/enquiry visit source details (UTM parameters, click identifiers, landing page URL, and referral source), IP address, and device details with orders and enquiries for order processing, fraud checks, and marketing measurement. Optional advertising and analytics cookies (_fbp, _fbc, _ga) are governed by your cookie consent preferences, which you can manage via our cookie banner or browser settings.',
          ),
          _PolicySection(
            '5. Data Security',
            'We implement reasonable technical and organisational security measures to protect personal information against unauthorised access, misuse, alteration, disclosure or loss. However, no electronic transmission or storage system can be guaranteed to be completely secure.',
          ),
          _PolicySection(
            '6. Data Retention',
            'We retain personal information only for as long as reasonably necessary to fulfil the purposes described in this policy, complete transactions, resolve disputes and comply with applicable legal and regulatory obligations, including India\'s Digital Personal Data Protection (DPDP) Act. Technical IP address and user-agent records stored for marketing attribution are automatically purged after 24 months while retaining non-identifying channel and campaign summary metrics.',
          ),
          _PolicySection(
            '7. Your Privacy Rights',
            'Subject to applicable laws, you may request access to your personal information; request correction of inaccurate or incomplete information; request deletion where legally permissible; withdraw consent for optional marketing communications; and raise concerns regarding the processing of your personal information. You may contact our support team for privacy-related requests.',
          ),
          _PolicySection(
            '8. Third-Party Websites',
            'Our website may contain links to third-party websites, payment gateways or other external services. EBS Krishi Dukaan is not responsible for the privacy practices or content of external websites. Customers are encouraged to review the respective privacy policies before sharing their information.',
          ),
          _PolicySection(
            '9. Children\'s Privacy',
            'Our services are intended for individuals who can legally enter into transactions under applicable Indian law. We do not knowingly collect personal information from children in violation of applicable laws.',
          ),
          _PolicySection(
            '10. Changes to This Privacy Policy',
            'We reserve the right to update this Privacy Policy from time to time. Any changes will be published on this page along with the revised effective date.',
          ),
          _PolicySection(
            '11. Contact Us',
            'EBS Krishi Dukaan\nParent Company: Essential Bio Crop Science\nWebsite: www.ebskrishidukaan.com\nEmail: sales@essentialbiocropscience.com\nPhone: +91 9098544263',
          ),
        ];

      case PolicyType.termsAndConditions:
        return const [
          _PolicySection(
            'Overview',
            'Welcome to EBS Krishi Dukaan (www.ebskrishidukaan.com), an online agricultural marketplace operated by Essential Bio Crop Science.\n\nThese Terms & Conditions govern your access to and use of our website, marketplace, products and related services. By accessing our website, registering an account or placing an order, you agree to comply with these Terms & Conditions. If you do not agree with these terms, please discontinue using our services.',
          ),
          _PolicySection(
            '1. About EBS Krishi Dukaan',
            'EBS Krishi Dukaan is an online agricultural marketplace that provides access to agricultural input products for farmers, retailers, dealers, wholesalers and other customers.\n\nThe platform may offer products through:\n• Products sold directly by EBS Krishi Dukaan.\n• Products listed and sold by independent third-party sellers, manufacturers or dealers.\nThe seller responsible for each product will be identified on the relevant product listing or order details, wherever applicable.',
          ),
          _PolicySection(
            '2. Eligibility',
            'By using this website, you confirm that:\n• You are legally competent to enter into a binding agreement under applicable Indian law.\n• The information provided by you is accurate and complete.\n• You will use the website for lawful purposes.\n• You will not misuse the platform or interfere with its operations.\nCustomers purchasing regulated agricultural inputs must fulfil all applicable legal requirements.',
          ),
          _PolicySection(
            '3. User Account and Registration',
            'Certain website features may require account registration. You are responsible for providing accurate registration details, maintaining the confidentiality of your account credentials, informing us of any unauthorised access to your account, and ensuring that activities carried out through your account are authorised. We reserve the right to suspend or restrict accounts involved in fraudulent, misleading or unlawful activities, subject to applicable law.',
          ),
          _PolicySection(
            '4. Product Information and Availability',
            'We make reasonable efforts to ensure that product descriptions, specifications, images, prices and availability information are accurate. However, product packaging and appearance may vary due to manufacturer updates; product availability may change without prior notice; prices and promotional offers may be revised; product-specific usage instructions and precautions must be followed; and customers should refer to the original product label and approved instructions before use.\n\nFor agricultural inputs, customers must follow applicable product labels, recommended dosages, crop suitability, safety instructions and regulatory restrictions.',
          ),
          _PolicySection(
            '5. Pricing and Payments',
            '• All product prices will be displayed on the respective product pages.\n• Applicable taxes and additional charges will be displayed during checkout.\n• Prepaid orders are subject to successful payment confirmation.\n• Cash on Delivery, if available, will be subject to serviceability and eligibility.\n• Promotional discounts and coupon codes will be governed by their respective terms.\n• We reserve the right to correct genuine pricing or listing errors, subject to applicable law and customer rights.',
          ),
          _PolicySection(
            '6. Order Confirmation and Cancellation',
            'Placing an order does not guarantee acceptance until the order is confirmed. We reserve the right to cancel or reject an order due to product unavailability, incorrect pricing or listing information, payment verification issues, suspected fraudulent transactions, or regulatory restrictions on the sale or delivery of a product. If payment has already been received for an order cancelled by us, an eligible refund will be processed through the applicable payment channel. Customers may request cancellation before dispatch, subject to order status and applicable cancellation policies.',
          ),
          _PolicySection(
            '7. Seller Responsibilities',
            'Third-party sellers using the marketplace are responsible for providing accurate product information; supplying genuine and legally compliant products; maintaining applicable licences and registrations; following relevant packaging and labelling requirements; providing accurate stock and availability information; fulfilling accepted orders; and complying with applicable agricultural input regulations. EBS Krishi Dukaan may take appropriate action against sellers who violate marketplace policies or applicable laws.',
          ),
          _PolicySection(
            '8. Agricultural Product Usage Disclaimer',
            'Agricultural inputs such as fertilizers, insecticides, fungicides, herbicides, plant growth regulators and biological products must be used responsibly. Customers are advised to read the product label before use, follow the recommended dosage and application method, check crop and pest suitability, observe safety precautions and waiting periods, and consult a qualified agricultural professional when necessary.\n\nAgricultural results may vary depending on soil conditions, weather, crop variety, application practices and other environmental factors. EBS Krishi Dukaan does not guarantee a specific crop yield, agricultural outcome or financial return from the use of any product.',
          ),
          _PolicySection(
            '9. Returns, Refunds and Shipping',
            'All returns, refunds, cancellations and delivery-related matters are governed by the respective policies published on our website: Return & Refund Policy and Shipping & Delivery Policy. Customers are requested to review these policies before placing an order.',
          ),
          _PolicySection(
            '10. Intellectual Property',
            'All website content, including text, graphics, logos, images, designs, trademarks and other materials, is protected under applicable intellectual property laws. Users may not reproduce, distribute, modify or commercially exploit website content without prior written permission.',
          ),
          _PolicySection(
            '11. Prohibited Activities',
            'Users must not submit false or misleading information; engage in fraudulent transactions; attempt unauthorised access to the website; upload malicious software or harmful content; misuse product listings or seller information; or violate applicable laws or regulations.',
          ),
          _PolicySection(
            '12. Limitation of Liability',
            'To the extent permitted by applicable law, EBS Krishi Dukaan shall not be responsible for indirect or consequential losses arising from website interruptions, third-party service failures or circumstances beyond its reasonable control. Nothing in these Terms & Conditions shall exclude or limit any consumer rights or legal obligations that cannot lawfully be excluded or limited.',
          ),
          _PolicySection(
            '13. Changes to Terms & Conditions',
            'We may revise these Terms & Conditions from time to time. Updated terms will be published on this page with the revised date. Continued use of the website after changes are published will be subject to the updated terms, to the extent permitted by applicable law.',
          ),
          _PolicySection(
            '14. Governing Law and Jurisdiction',
            'These Terms & Conditions shall be governed by the laws of India. Disputes shall be handled in accordance with applicable Indian laws and the jurisdictional requirements applicable to consumer transactions.',
          ),
          _PolicySection(
            '15. Contact Information',
            'EBS Krishi Dukaan\nParent Company: Essential Bio Crop Science\nWebsite: www.ebskrishidukaan.com\nEmail: sales@essentialbiocropscience.com\nPhone: +91 9098544263',
          ),
        ];

      case PolicyType.returnAndExchangePolicy:
        return const [
          _PolicySection(
            'Overview',
            'At EBS Krishi Dukaan, operated by Essential Bio Crop Science, we aim to provide customers with a reliable and transparent shopping experience. We understand the importance of receiving the correct agricultural products in proper condition. This policy explains the conditions under which returns, replacements, cancellations and refunds may be requested.',
          ),
          _PolicySection(
            '1. Return Eligibility',
            'Customers may request a return or replacement when the product received is damaged during transportation; is different from the product ordered; is missing from the delivered package; is defective or has a manufacturing-related issue; or has a material discrepancy from its listed description.\n\nReturn requests for damaged, incorrect or missing products must be submitted within 48 hours of delivery. For other product-related defects, customers should contact our support team promptly after discovering the issue.',
          ),
          _PolicySection(
            '2. Non-Returnable Products',
            'Due to the nature of agricultural inputs and applicable product safety requirements, certain products may not be eligible for return. These may include:\n• Opened or used fertilizers and agricultural chemicals.\n• Insecticides, fungicides and herbicides with broken seals or tampered packaging.\n• Biological products requiring specific storage conditions, once opened.\n• Products damaged due to improper storage or handling by the customer.\n• Products returned without original packaging, labels or batch information.\n• Products specifically identified as non-returnable before purchase, where legally permissible.\nProducts that are defective, incorrectly supplied or otherwise covered by applicable consumer rights will be assessed in accordance with applicable law.',
          ),
          _PolicySection(
            '3. Conditions for Accepting Returns',
            'To qualify for a return or replacement, the product should remain unused and in its original packaging; original labels, seals and batch details should be intact, wherever applicable; the customer must provide the order ID or purchase details; clear photographs or videos may be requested; and the return request must be submitted within the applicable return period. Products requiring investigation may be subject to verification by the seller or our support team.',
          ),
          _PolicySection(
            '4. How to Request a Return',
            'To initiate a return or replacement:\n1. Contact our customer support team using the official contact details.\n2. Share your order ID and registered mobile number.\n3. Explain the reason for your return request.\n4. Provide supporting photographs or videos, if applicable.\n5. Our team will review the request and communicate the next steps.\n\nApproved returns must be shipped or collected through the return process communicated by our support team. Please do not independently dispatch agricultural chemicals or other regulated products without receiving return instructions.',
          ),
          _PolicySection(
            '5. Refund Policy',
            'Refunds may be initiated when an order is cancelled before dispatch and payment has been received; an order is cancelled by the seller or marketplace due to product unavailability; a return is approved following verification; or a product is found to be damaged, defective or incorrectly supplied and a refund is the appropriate resolution.\n\nRefunds will generally be issued through the original payment method wherever possible. For Cash on Delivery orders, an alternative refund method may be requested, subject to verification.',
          ),
          _PolicySection(
            '6. Refund Processing Time',
            'Once a refund has been approved, we aim to initiate the refund within 5–7 business days. The actual time taken for the amount to reflect in your account may depend on your bank, payment gateway or financial institution. Any applicable refund status or transaction reference will be communicated to the customer.',
          ),
          _PolicySection(
            '7. Order Cancellation',
            'Customers may request cancellation before the order is dispatched. Once an order has been shipped or handed over to the logistics partner, cancellation may no longer be possible. If an order is cancelled by us after payment collection, the eligible refund will be processed in accordance with this policy and applicable laws.',
          ),
          _PolicySection(
            '8. Replacement Policy',
            'Depending on product availability and the nature of the issue, we may offer replacement of the incorrect product, replacement of the damaged product, or refund of the eligible order amount. The final resolution will depend on the issue, product availability and applicable consumer protection requirements.',
          ),
          _PolicySection(
            '9. Shipping Charges for Returns',
            'Where a return is approved because of an incorrect, damaged or defective product attributable to the seller or fulfilment process, the customer will not be required to bear reasonable return shipping costs. For other approved returns, shipping charges, if applicable, will be communicated before the return is arranged.',
          ),
          _PolicySection(
            '10. Marketplace Orders',
            'For products sold by independent third-party sellers, the relevant seller may be involved in verifying and processing the return or replacement request. EBS Krishi Dukaan will provide an appropriate customer support and grievance mechanism for marketplace transactions. The involvement of a third-party seller does not remove any rights or obligations applicable under consumer protection laws.',
          ),
          _PolicySection(
            '11. Contact Us',
            'EBS Krishi Dukaan\nParent Company: Essential Bio Crop Science\nWebsite: www.ebskrishidukaan.com\nEmail: sales@essentialbiocropscience.com\nPhone: +91 9098544263',
          ),
        ];

      case PolicyType.shippingPolicy:
        return const [
          _PolicySection(
            'Overview',
            'At EBS Krishi Dukaan, operated by Essential Bio Crop Science, we aim to ensure that agricultural products ordered through our marketplace are delivered safely and efficiently. This policy explains our order processing, shipping, delivery timelines and related procedures.',
          ),
          _PolicySection(
            '1. Order Processing',
            'Once an order is successfully placed on our website, customers will receive an order confirmation through the available communication channel; orders will undergo payment and availability verification, where applicable; products will be prepared for dispatch by the respective seller or fulfilment partner; and customers may receive shipping and tracking details once the order has been dispatched. Order processing time may vary depending on product availability, seller location and order volume.',
          ),
          _PolicySection(
            '2. Estimated Delivery Time',
            'The estimated delivery time depends on the customer\'s delivery location, seller location, product availability and logistics partner.\n• Order Processing: 1–3 business days.\n• Estimated Transit Time: 3–7 business days after dispatch.\n• Remote and Rural Locations: Delivery may take additional time.\nThese are indicative estimates and not guaranteed delivery commitments. The applicable estimated delivery information will be displayed during checkout or communicated through available order updates.',
          ),
          _PolicySection(
            '3. Shipping Charges',
            'Shipping charges, if applicable, will be displayed during checkout before the order is confirmed. Shipping costs may vary based on delivery PIN code, product weight and dimensions, shipping distance, logistics partner charges, and special handling or transportation requirements. Any additional shipping charges will be communicated to the customer before order confirmation.',
          ),
          _PolicySection(
            '4. Delivery Locations',
            'We aim to provide delivery services across serviceable PIN codes in India. Delivery availability depends on the logistics network and the nature of the product being ordered. Certain agricultural inputs may have transportation or delivery restrictions under applicable laws and regulations. Orders placed for non-serviceable locations may be cancelled, with eligible refunds processed accordingly.',
          ),
          _PolicySection(
            '5. Order Tracking',
            'Once your order has been dispatched, tracking information may be shared through SMS, email, WhatsApp or your registered customer account, depending on availability. Customers can use the provided tracking information to check shipment status. If tracking information is unavailable or not updated, customers may contact our support team.',
          ),
          _PolicySection(
            '6. Multiple Shipments',
            'As EBS Krishi Dukaan operates as a marketplace, products may be fulfilled by different sellers or fulfilment locations. Products from one order may arrive in separate shipments; different products may have different delivery timelines; and separate tracking details may be provided for different shipments. Customers will be informed of the relevant shipment details wherever available.',
          ),
          _PolicySection(
            '7. Delivery Verification',
            'Customers are advised to check the product name and quantity, packaging condition, visible signs of damage or tampering, and batch details and product labels, where applicable. If the package appears damaged or tampered with, customers should document the condition through photographs or videos and contact customer support promptly. Customers should not use products that appear damaged, contaminated or tampered with.',
          ),
          _PolicySection(
            '8. Delayed or Failed Deliveries',
            'Delivery delays may occur due to weather conditions or natural events; remote delivery locations; logistics partner delays; transportation restrictions; incorrect or incomplete delivery addresses; unavailability of the recipient; or other circumstances beyond our reasonable control. If a shipment is delayed or marked as undelivered, customers should contact our support team for assistance. Any undelivered shipment returned to the seller or fulfilment centre will be reviewed, and the customer will be informed of the available resolution.',
          ),
          _PolicySection(
            '9. Incorrect Address or Contact Information',
            'Customers are responsible for providing accurate delivery details, including recipient\'s full name, complete delivery address, PIN code and valid mobile number. If incorrect information is provided, delivery may be delayed or unsuccessful. Customers should contact support immediately if they identify an error in their delivery information. Address changes may not be possible after dispatch.',
          ),
          _PolicySection(
            '10. Agricultural Product Handling',
            'Certain agricultural inputs require specific storage and transportation conditions. We aim to ensure that products are packed and dispatched appropriately, considering their nature and applicable requirements. Customers should follow the storage instructions mentioned on the original product packaging and label after delivery.',
          ),
          _PolicySection(
            '11. Contact Us',
            'EBS Krishi Dukaan\nParent Company: Essential Bio Crop Science\nWebsite: www.ebskrishidukaan.com\nEmail: sales@essentialbiocropscience.com\nPhone: +91 9098544263',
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
                                  color: const Color(0xFFF8E8E8),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.primaryCrimson.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 15,
                                      color: AppColors.primaryCrimson,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Back',
                                      style: GoogleFonts.mukta(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryCrimson,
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
                                  colors: [Color(0xFF14532D), Color(0xFF801417)],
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
                                          'EBS KRISHI DUKAAN • WEBSITE POLICY',
                                          style: GoogleFonts.mukta(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                            color: const Color(0xFFE7D8D5),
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
