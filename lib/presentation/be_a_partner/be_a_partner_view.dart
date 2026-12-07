import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_endpoints.dart';
import '../../core/tracking/attribution_service.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/india_location_helper.dart';
import '../../core/utils/web_url_helper.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/category_ribbon.dart';
import '../widgets/web_footer.dart';

class BeAPartnerView extends StatefulWidget {
  const BeAPartnerView({super.key});

  @override
  State<BeAPartnerView> createState() => _BeAPartnerViewState();
}

class _BeAPartnerViewState extends State<BeAPartnerView> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _webAddressController = TextEditingController();
  final _productCategoriesController = TextEditingController();
  final _approxSkuCountController = TextEditingController();
  final _gstNumberController = TextEditingController();

  String? _selectedSellerType;
  String? _selectedLicenseType;

  static const List<String> _sellerTypes = [
    'Manufacturer',
    'Distributor / Wholesaler',
    'Retailer / Agri-Dealer',
    'FPO / Cooperative',
    'Importer / Brand Owner',
  ];

  static const List<String> _licenseTypes = [
    'Pesticide License',
    'Fertilizer License',
    'Seed License',
    'Multiple Agri Licenses (Pesticide + Fertilizer + Seed)',
    'Not Applicable (Agri Equipment / Hardware)',
  ];

  List<String> _states = IndiaLocationHelper.states;
  List<String> _cities = const [];
  String? _selectedState;
  String? _selectedCity;
  bool _loadingCities = false;

  bool _isSubmitting = false;
  bool _isSubmitted = false;

  @override
  void initState() {
    super.initState();
    WebUrlHelper.pushRoute('/be-a-partner');
    _loadStates();
    _pincodeController.addListener(_onPincodeChanged);
  }

  Future<void> _loadStates() async {
    final loaded = await IndiaLocationHelper.fetchStates();
    if (!mounted) return;
    setState(() => _states = loaded);
  }

  Future<void> _onStateChanged(String? nextState) async {
    if (nextState == null) return;
    setState(() {
      _selectedState = nextState;
      _selectedCity = null;
      _cities = const [];
      _loadingCities = true;
    });
    final loadedCities = await IndiaLocationHelper.fetchCitiesForState(nextState);
    if (!mounted) return;
    setState(() {
      _cities = loadedCities;
      _loadingCities = false;
    });
  }

  Future<void> _onPincodeChanged() async {
    final pin = _pincodeController.text.replaceAll(RegExp(r'\D'), '');
    if (pin.length != 6) return;
    final res = await IndiaLocationHelper.lookupPincode(pin);
    if (!mounted || res == null) return;
    setState(() {
      if (!_states.contains(res.state)) {
        _states = [..._states, res.state]..sort();
      }
      _selectedState = res.state;
      _cities = res.cities.isNotEmpty ? res.cities : [res.primaryCity];
      _selectedCity = _cities.contains(res.primaryCity) ? res.primaryCity : _cities.first;
    });
  }

  @override
  void dispose() {
    WebUrlHelper.popRoute('/be-a-partner');
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _pincodeController.removeListener(_onPincodeChanged);
    _pincodeController.dispose();
    _companyNameController.dispose();
    _webAddressController.dispose();
    _productCategoriesController.dispose();
    _approxSkuCountController.dispose();
    _gstNumberController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}/partner-leads');
      final response = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'name': _nameController.text.trim(),
              'phone': _phoneController.text.trim(),
              'email': _emailController.text.trim(),
              'state': _selectedState ?? '',
              'city': _selectedCity ?? '',
              'pincode': _pincodeController.text.trim(),
              'companyName': _companyNameController.text.trim(),
              'webAddress': _webAddressController.text.trim(),
              'sellerType': _selectedSellerType ?? '',
              'productCategories': _productCategoriesController.text.trim(),
              'approxSkuCount': _approxSkuCountController.text.trim(),
              'gstNumber': _gstNumberController.text.trim().toUpperCase(),
              'licenseType': _selectedLicenseType ?? '',
              'attribution': AttributionService.instance.getAttributionPayload(
                eventId: AttributionService.instance.generateEventId('lead'),
              ),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        setState(() {
          _isSubmitting = false;
          _isSubmitted = true;
        });
      } else {
        String errMsg = 'Could not submit inquiry. Please try again.';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errMsg = decoded['message'].toString();
          }
        } catch (_) {}
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppColors.primaryCrimson,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Network error while submitting: $e'),
          backgroundColor: AppColors.primaryCrimson,
        ),
      );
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
                        constraints: const BoxConstraints(maxWidth: 880),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: EdgeInsets.all(isMobile ? 20 : 36),
                          child: _isSubmitted
                              ? _buildSuccessView(isMobile)
                              : _buildFormView(isMobile),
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
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 32,
        vertical: 12,
      ),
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
            'Be a Partner',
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
          // Section Title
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
                'Be a Partner',
                style: GoogleFonts.mukta(
                  fontSize: isMobile ? 22 : 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Partner Welcome Letter
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF8E8E8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE7D8D5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  'Dear Partner,',
                  style: GoogleFonts.mukta(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF801417),
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  'Have a bright future ahead!!!',
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFA61E22),
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  "Thanks for visiting India's fast growing e-commerce website/application.",
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: const Color(0xFF801417),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  'If you are interested in partnering with EBS Krishi Dukaan, please fill in the business details below.',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: const Color(0xFF801417),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                TrText(
                  'Our onboarding team will call you within 24 hours.',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFA61E22),
                  ),
                ),
                const SizedBox(height: 12),
                TrText(
                  'Thanks again.',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    color: const Color(0xFF801417),
                  ),
                ),
                const SizedBox(height: 2),
                TrText(
                  'Team EBS Krishi Dukaan.',
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF801417),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Name
          _buildFieldLabel('Name', isRequired: true),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameController,
            decoration: _inputDecoration('Enter your Name', Icons.person_outline_rounded),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Please enter your name';
              return null;
            },
          ),
          const SizedBox(height: 18),

          // Phone & Email Row
          if (isMobile) ...[
            _buildFieldLabel('Phone Number', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration('Enter your Phone Number', Icons.phone_outlined),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter your phone number';
                final cleaned = val.replaceAll(RegExp(r'\D'), '');
                if (cleaned.length < 10) return 'Please enter a valid 10-digit phone number';
                return null;
              },
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('Email', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: _inputDecoration('Enter your Email Address', Icons.email_outlined),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter your email address';
                if (!val.contains('@') || !val.contains('.')) return 'Please enter a valid email address';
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
                      _buildFieldLabel('Phone Number', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDecoration('Enter your Phone Number', Icons.phone_outlined),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Please enter your phone number';
                          final cleaned = val.replaceAll(RegExp(r'\D'), '');
                          if (cleaned.length < 10) return 'Please enter a valid 10-digit phone number';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Email', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _inputDecoration('Enter your Email Address', Icons.email_outlined),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Please enter your email address';
                          if (!val.contains('@') || !val.contains('.')) return 'Please enter a valid email address';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),

          // State, City & Pin Code Dropdowns (no Country)
          if (isMobile) ...[
            _buildFieldLabel('Pin Code', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _pincodeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: _inputDecoration('Enter 6-digit Pin Code', Icons.pin_drop_outlined).copyWith(counterText: ''),
              validator: (val) {
                final pin = (val ?? '').replaceAll(RegExp(r'\D'), '');
                if (pin.length != 6) return 'Please enter a valid 6-digit pin code';
                return null;
              },
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('State', isRequired: true),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey('partner_state_mob_$_selectedState'),
              initialValue: _selectedState,
              isExpanded: true,
              decoration: _inputDecoration('Select State', Icons.map_outlined),
              items: _states
                  .map((s) => DropdownMenuItem<String>(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: _onStateChanged,
              validator: (val) => (val == null || val.isEmpty) ? 'Please select your state' : null,
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('City', isRequired: true),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey('partner_city_mob_${_selectedState}_$_selectedCity'),
              initialValue: _selectedCity,
              isExpanded: true,
              decoration: _inputDecoration(
                _loadingCities ? 'Loading cities...' : (_selectedState == null ? 'Select state first' : 'Select City'),
                Icons.location_city_rounded,
              ),
              items: _cities
                  .map((c) => DropdownMenuItem<String>(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: _cities.isEmpty ? null : (val) => setState(() => _selectedCity = val),
              validator: (val) => (val == null || val.isEmpty) ? 'Please select your city' : null,
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('State', isRequired: true),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        key: ValueKey('partner_state_desk_$_selectedState'),
                        initialValue: _selectedState,
                        isExpanded: true,
                        decoration: _inputDecoration('Select State', Icons.map_outlined),
                        items: _states
                            .map((s) => DropdownMenuItem<String>(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: _onStateChanged,
                        validator: (val) => (val == null || val.isEmpty) ? 'Please select your state' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('City', isRequired: true),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        key: ValueKey('partner_city_desk_${_selectedState}_$_selectedCity'),
                        initialValue: _selectedCity,
                        isExpanded: true,
                        decoration: _inputDecoration(
                          _loadingCities ? 'Loading cities...' : (_selectedState == null ? 'Select state first' : 'Select City'),
                          Icons.location_city_rounded,
                        ),
                        items: _cities
                            .map((c) => DropdownMenuItem<String>(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: _cities.isEmpty ? null : (val) => setState(() => _selectedCity = val),
                        validator: (val) => (val == null || val.isEmpty) ? 'Please select your city' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Pin Code', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _pincodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: _inputDecoration('6-digit Pin Code', Icons.pin_drop_outlined).copyWith(counterText: ''),
                        validator: (val) {
                          final pin = (val ?? '').replaceAll(RegExp(r'\D'), '');
                          if (pin.length != 6) return 'Enter 6-digit pin code';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),

          // Company Name & Web Address
          if (isMobile) ...[
            _buildFieldLabel('Company Name', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _companyNameController,
              decoration: _inputDecoration('Enter your Company Name', Icons.business_rounded),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter your company name';
                return null;
              },
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('Web Address', isRequired: false),
            const SizedBox(height: 6),
            TextFormField(
              controller: _webAddressController,
              keyboardType: TextInputType.url,
              decoration: _inputDecoration('Enter your Web Address', Icons.language_rounded),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Company Name', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _companyNameController,
                        decoration: _inputDecoration('Enter your Company Name', Icons.business_rounded),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Please enter your company name';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Web Address', isRequired: false),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _webAddressController,
                        keyboardType: TextInputType.url,
                        decoration: _inputDecoration('Enter your Web Address', Icons.language_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),

          // Seller Type & License Type
          if (isMobile) ...[
            _buildFieldLabel('Seller Type', isRequired: true),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedSellerType,
              isExpanded: true,
              decoration: _inputDecoration('Select Seller Type', Icons.storefront_outlined),
              items: _sellerTypes
                  .map((t) => DropdownMenuItem(value: t, child: TrText(t)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedSellerType = v),
              validator: (v) => (v == null || v.isEmpty) ? 'Please select seller type' : null,
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('License Type', isRequired: true),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedLicenseType,
              isExpanded: true,
              decoration: _inputDecoration('Select License Type', Icons.verified_outlined),
              items: _licenseTypes
                  .map((t) => DropdownMenuItem(value: t, child: TrText(t)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedLicenseType = v),
              validator: (v) => (v == null || v.isEmpty) ? 'Please select license type' : null,
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Seller Type', isRequired: true),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSellerType,
                        isExpanded: true,
                        decoration: _inputDecoration('Select Seller Type', Icons.storefront_outlined),
                        items: _sellerTypes
                            .map((t) => DropdownMenuItem(value: t, child: TrText(t)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedSellerType = v),
                        validator: (v) => (v == null || v.isEmpty) ? 'Please select seller type' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('License Type', isRequired: true),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedLicenseType,
                        isExpanded: true,
                        decoration: _inputDecoration('Select License Type', Icons.verified_outlined),
                        items: _licenseTypes
                            .map((t) => DropdownMenuItem(value: t, child: TrText(t)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedLicenseType = v),
                        validator: (v) => (v == null || v.isEmpty) ? 'Please select license type' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),

          // Product Categories, Approx SKU Count, GST Number
          _buildFieldLabel('Product Categories', isRequired: true),
          const SizedBox(height: 6),
          TextFormField(
            controller: _productCategoriesController,
            decoration: _inputDecoration(
              'e.g. Pesticides, Fertilizers, Seeds, Bio-Stimulants',
              Icons.category_outlined,
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Please enter your product categories';
              return null;
            },
          ),
          const SizedBox(height: 18),

          if (isMobile) ...[
            _buildFieldLabel('Approx. SKU Count', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _approxSkuCountController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration('e.g. 25', Icons.inventory_2_outlined),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter approximate SKU count';
                return null;
              },
            ),
            const SizedBox(height: 18),
            _buildFieldLabel('GST Number', isRequired: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _gstNumberController,
              textCapitalization: TextCapitalization.characters,
              decoration: _inputDecoration('Enter 15-digit GSTIN', Icons.receipt_long_outlined),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter your GST number';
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
                      _buildFieldLabel('Approx. SKU Count', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _approxSkuCountController,
                        keyboardType: TextInputType.number,
                        decoration: _inputDecoration('e.g. 25', Icons.inventory_2_outlined),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Please enter approximate SKU count';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('GST Number', isRequired: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _gstNumberController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: _inputDecoration('Enter 15-digit GSTIN', Icons.receipt_long_outlined),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Please enter your GST number';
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

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryCrimson,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : TrText(
                      'SUBMIT',
                      style: GoogleFonts.mukta(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(bool isMobile) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFF8E8E8),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded, size: 48, color: Color(0xFFA61E22)),
          ),
          const SizedBox(height: 20),
          TrText(
            'Partner Application Submitted!',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          TrText(
            'Thank you for your interest in partnering with EBS Krishi Dukaan.\nOur onboarding team will review your details and call you within 24 hours.',
            textAlign: TextAlign.center,
            style: GoogleFonts.mukta(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const TrText('Back to Home'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryCrimson,
              side: const BorderSide(color: AppColors.primaryCrimson),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, {required bool isRequired}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TrText(
          label,
          style: GoogleFonts.mukta(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (isRequired)
          const TrText(
            ' *',
            style: TextStyle(color: AppColors.primaryCrimson, fontWeight: FontWeight.bold),
          ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.mukta(fontSize: 13, color: AppColors.textMuted),
      prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryCrimson),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.8),
      ),
    );
  }
}
