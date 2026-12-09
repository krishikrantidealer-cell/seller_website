import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_endpoints.dart';
import '../../core/tracking/attribution_service.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/web_url_helper.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/web_footer.dart';

class BulkEnquiryView extends StatefulWidget {
  const BulkEnquiryView({super.key});

  @override
  State<BulkEnquiryView> createState() => _BulkEnquiryViewState();
}

class _BulkEnquiryViewState extends State<BulkEnquiryView> {
  final _formKey = GlobalKey<FormState>();

  final _productNameController = TextEditingController();
  final _packSizeController = TextEditingController();
  final _quantityController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();

  bool _isSubmitting = false;
  bool _isSubmitted = false;

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/bulk-enquiry');
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/bulk-enquiry');
    _productNameController.dispose();
    _packSizeController.dispose();
    _quantityController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}/api/v1/bulk-enquiries');
      final response = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'productName': _productNameController.text.trim(),
              'packSize': _packSizeController.text.trim(),
              'quantity': _quantityController.text.trim(),
              'customerName': _customerNameController.text.trim(),
              'customerPhone': _customerPhoneController.text.trim(),
              'attribution': AttributionService.instance.getAttributionPayload(
                eventId: AttributionService.instance.generateEventId('lead'),
              ),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        AttributionService.instance.trackLead(
          leadType: 'BULK_ENQUIRY',
          contentName: _productNameController.text.trim(),
        );
        setState(() {
          _isSubmitting = false;
          _isSubmitted = true;
        });
      } else {
        String errMsg = 'Could not submit bulk enquiry. Please try again.';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errMsg = decoded['message'].toString();
          }
        } catch (_) {}
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errMsg), backgroundColor: AppColors.primaryCrimson),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Network error while submitting: $e'), backgroundColor: AppColors.primaryCrimson),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 768;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TopInfoBar(),
          const MainNavHeader(),
          const CategoryRibbon(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildBreadcrumb(context, isMobile),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 32,
                      vertical: isMobile ? 24 : 40,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(isMobile ? 20 : 32),
                          child: _isSubmitted ? _buildSuccessView() : _buildFormView(isMobile),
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

  Widget _buildBreadcrumb(BuildContext context, bool isMobile) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 32, vertical: 12),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.arrow_back_rounded, size: 16, color: AppColors.primaryCrimson),
                const SizedBox(width: 6),
                TrText(
                  'Home',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: AppColors.primaryCrimson,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const TrText('/', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(width: 8),
          TrText(
            'Bulk Enquiry',
            style: GoogleFonts.mukta(
              fontSize: 13,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormView(bool isMobile) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.primaryCrimson,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              TrText(
                'Bulk Order Enquiry',
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 20 : 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TrText(
            'Share your required product, pack size, and quantity for wholesale pricing.',
            style: GoogleFonts.mukta(fontSize: 13.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 22),

          // Section 1: Product Details
          _sectionHeader('Product Details', Icons.inventory_2_outlined),
          const SizedBox(height: 12),

          _fieldLabel('Product Name', isRequired: true),
          const SizedBox(height: 6),
          TextFormField(
            controller: _productNameController,
            decoration: _inputDecoration('Enter product name', Icons.shopping_bag_outlined),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter product name' : null,
          ),
          const SizedBox(height: 14),

          if (isMobile) ...[
            _fieldLabel('Pack Size', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _packSizeController,
              decoration: _inputDecoration('e.g. 1 Litre, 500 gm, 25 kg', Icons.scale_outlined),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter pack size' : null,
            ),
            const SizedBox(height: 14),
            _fieldLabel('Quantity', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('e.g. 50, 100', Icons.numbers_rounded),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter quantity' : null,
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Pack Size', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _packSizeController,
                        decoration: _inputDecoration('e.g. 1 Litre, 500 gm, 25 kg', Icons.scale_outlined),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter pack size' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Quantity', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        decoration: _inputDecoration('e.g. 50, 100', Icons.numbers_rounded),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter quantity' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Section 2: Customer Details
          _sectionHeader('Customer Details', Icons.person_outline_rounded),
          const SizedBox(height: 12),

          if (isMobile) ...[
            _fieldLabel('Customer Name', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _customerNameController,
              decoration: _inputDecoration('Enter your full name', Icons.person_outline_rounded),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null,
            ),
            const SizedBox(height: 14),
            _fieldLabel('Phone Number', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _customerPhoneController,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration('Enter 10-digit mobile number', Icons.phone_outlined),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Please enter your phone number';
                final digits = v.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10) return 'Please enter a valid 10-digit phone number';
                return null;
              },
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Customer Name', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _customerNameController,
                        decoration: _inputDecoration('Enter your full name', Icons.person_outline_rounded),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Phone Number', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _customerPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDecoration('Enter 10-digit mobile number', Icons.phone_outlined),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Please enter your phone number';
                          final digits = v.replaceAll(RegExp(r'\D'), '');
                          if (digits.length < 10) return 'Please enter a valid 10-digit phone number';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitForm,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _isSubmitting ? 'Submitting...' : 'Submit Bulk Enquiry',
                style: GoogleFonts.mukta(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryCrimson,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softRose,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryCrimson),
          const SizedBox(width: 6),
          Text(
            title,
            style: GoogleFonts.mukta(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkCrimson,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text, {bool isRequired = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TrText(
          text,
          style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        if (isRequired)
          const Text(' *', style: TextStyle(color: AppColors.primaryCrimson, fontWeight: FontWeight.w700)),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.mukta(fontSize: 13.5, color: AppColors.textMuted),
      prefixIcon: Icon(icon, size: 19, color: AppColors.textSecondary),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.5),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(color: AppColors.softRose, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, color: AppColors.primaryCrimson, size: 40),
          ),
          const SizedBox(height: 16),
          TrText(
            'Bulk Enquiry Submitted!',
            style: GoogleFonts.mukta(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          TrText(
            'Thank you ${_customerNameController.text.trim()}. Our wholesale team will reach out shortly on ${_customerPhoneController.text.trim()}.',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.textPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Back to Store'),
          ),
        ],
      ),
    );
  }
}
