import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/india_location_helper.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/auth_state.dart';
import '../orders/my_orders_view.dart';
import '../shell/main_shell_view.dart';
import '../widgets/auth_modal.dart';
import '../widgets/cart_drawer.dart';
import '../widgets/main_nav_header.dart';
import '../widgets/top_info_bar.dart';
import '../widgets/web_footer.dart';

/// Clean Account & Delivery Address screen with View/Edit mode toggle,
/// cross-device backend persistence (`/api/v1/user/profile`), PIN auto-fetch,
/// and State & City dropdowns.
class FarmerProfileView extends StatefulWidget {
  final bool embeddedInShell;

  const FarmerProfileView({super.key, this.embeddedInShell = false});

  @override
  State<FarmerProfileView> createState() => _FarmerProfileViewState();
}

class _FarmerProfileViewState extends State<FarmerProfileView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _altPhoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _pinCodeController;

  List<String> _states = List<String>.from(IndiaLocationHelper.fallbackStates);
  List<String> _cities = [];
  String? _selectedState;
  String? _selectedCity;

  bool _isEditing = true;
  bool _isLoadingCities = false;
  bool _isLookingUpPin = false;
  String? _pincodeStatusText;
  bool _isSaving = false;

  bool _hasCompleteProfile(UserModel? user) {
    if (user == null) return false;
    final hasName = user.name != null && user.name!.trim().isNotEmpty;
    final hasAddr = user.addressLine1 != null && user.addressLine1!.trim().isNotEmpty;
    final hasPin = user.pinCode != null && user.pinCode!.trim().isNotEmpty;
    final hasState = user.state != null && user.state!.trim().isNotEmpty;
    return hasName && hasAddr && hasPin && hasState;
  }

  @override
  void initState() {
    super.initState();
    if (!widget.embeddedInShell) {
      WebUrlHelper.pushRoute('/profile');
    }
    final user = AuthController.instance.currentUser;
    _nameController = TextEditingController();
    _altPhoneController = TextEditingController();
    _emailController = TextEditingController();
    _addressController = TextEditingController();
    _pinCodeController = TextEditingController();

    _syncFromUser(user, forceEditState: true);
    AuthController.instance.addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AuthController.instance.fetchRemoteProfile();
    });
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final user = AuthController.instance.currentUser;
    if (!_isEditing || (_nameController.text.isEmpty && _addressController.text.isEmpty)) {
      _syncFromUser(user, forceEditState: _nameController.text.isEmpty);
    }
    setState(() {});
  }

  void _syncFromUser(UserModel? user, {bool forceEditState = false}) {
    _nameController.text = user?.name ?? '';
    _altPhoneController.text = user?.alternatePhone ?? '';
    _emailController.text = user?.email ?? '';
    _addressController.text = user?.addressLine1 ?? '';
    _pinCodeController.text = user?.pinCode ?? '';

    final initialState = IndiaLocationHelper.normalizeState(user?.state ?? '');
    final initialCity = (user?.district?.trim().isNotEmpty == true)
        ? user!.district!.trim()
        : (user?.villageOrTown?.trim() ?? '');

    _selectedState = initialState.isNotEmpty ? initialState : null;
    _selectedCity = initialCity.isNotEmpty ? initialCity : null;
    if (forceEditState) {
      _isEditing = !_hasCompleteProfile(user);
    }
    _initLocationData(initialState: _selectedState, initialCity: _selectedCity);
  }

  Future<void> _initLocationData({String? initialState, String? initialCity}) async {
    final loadedStates = await IndiaLocationHelper.fetchStates();
    if (!mounted) return;
    setState(() {
      _states = loadedStates;
      if (initialState != null && initialState.isNotEmpty) {
        final norm = IndiaLocationHelper.normalizeState(initialState);
        if (_states.contains(norm)) {
          _selectedState = norm;
        }
      }
    });
    if (_selectedState != null && _selectedState!.isNotEmpty) {
      await _loadCitiesForState(_selectedState!, preserveCity: initialCity);
    }
  }

  Future<void> _loadCitiesForState(String state, {String? preserveCity}) async {
    setState(() => _isLoadingCities = true);
    final loaded = await IndiaLocationHelper.fetchCitiesForState(
      state,
      extraCities: preserveCity != null && preserveCity.isNotEmpty ? [preserveCity] : const [],
    );
    if (!mounted) return;
    setState(() {
      _cities = loaded;
      _isLoadingCities = false;
      if (preserveCity != null && loaded.contains(preserveCity)) {
        _selectedCity = preserveCity;
      } else if (_selectedCity != null && !loaded.contains(_selectedCity)) {
        _selectedCity = null;
      }
    });
  }

  Future<void> _onPinCodeChanged(String raw) async {
    final clean = raw.trim();
    if (clean.length != 6 || !RegExp(r'^[1-9][0-9]{5}$').hasMatch(clean)) {
      if (_pincodeStatusText != null) {
        setState(() => _pincodeStatusText = null);
      }
      return;
    }
    setState(() {
      _isLookingUpPin = true;
      _pincodeStatusText = 'Looking up PIN...';
    });
    try {
      final result = await IndiaLocationHelper.lookupPincode(clean);
      if (!mounted) return;
      if (result == null) {
        setState(() {
          _isLookingUpPin = false;
          _pincodeStatusText = 'Select State & City below';
        });
        return;
      }
      final mergedStates = _states.contains(result.state) ? _states : [..._states, result.state]..sort();
      setState(() {
        _states = mergedStates;
        _selectedState = result.state;
        _cities = result.cities;
        _selectedCity = result.primaryCity.isNotEmpty ? result.primaryCity : null;
        _isLookingUpPin = false;
        _pincodeStatusText = '${result.primaryCity}, ${result.state}';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLookingUpPin = false;
          _pincodeStatusText = 'Select State & City below';
        });
      }
    }
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onAuthChanged);
    if (!widget.embeddedInShell) {
      WebUrlHelper.popRoute('/profile');
    }
    _nameController.dispose();
    _altPhoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _pinCodeController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill all required fields correctly.', style: GoogleFonts.mukta(fontSize: 13)),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final err = await AuthController.instance.updateProfile(
      name: _nameController.text.trim(),
      alternatePhone: _altPhoneController.text.trim(),
      email: _emailController.text.trim(),
      addressLine1: _addressController.text.trim(),
      villageOrTown: _selectedCity ?? '',
      district: _selectedCity ?? '',
      state: _selectedState ?? '',
      pinCode: _pinCodeController.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (err == null) {
        _isEditing = false;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              err == null ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                err ?? 'Profile and delivery address saved!',
                style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: err == null ? AppColors.primaryGreen : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 860;
    final sidePadding = isMobile ? 12.0 : 28.0;

    return AnimatedBuilder(
      animation: AuthController.instance,
      builder: (context, _) {
        final user = AuthController.instance.currentUser;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF6F8F7),
          endDrawer: const QuickCartDrawer(),
          body: Column(
            children: [
              if (isMobile)
                _buildMobileAppBar(context)
              else ...[
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Color(0x10000000), blurRadius: 6, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TopInfoBar(),
                      MainNavHeader(
                        onCartTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                      ),
                    ],
                  ),
                ),
                _buildDesktopBreadcrumb(context, sidePadding),
              ],

              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(sidePadding, isMobile ? 12 : 18, sidePadding, isMobile ? 84 : 36),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildAccountQuickStrip(context, user, isMobile),
                          const SizedBox(height: 14),
                          if (_isEditing)
                            _buildProfileFormCard(user, isMobile)
                          else
                            _buildSavedSummaryCard(user, isMobile),
                          if (!isMobile) ...[
                            const SizedBox(height: 36),
                            const WebFooter(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedSummaryCard(UserModel? user, bool isMobile) {
    final fullName = (user?.name ?? '').trim();
    final phone = user?.formattedPhone ?? '';
    final altPhone = (user?.alternatePhone ?? '').trim();
    final email = (user?.email ?? '').trim();
    final addr = (user?.addressLine1 ?? '').trim();
    final city = (user?.district?.trim().isNotEmpty == true)
        ? user!.district!.trim()
        : (user?.villageOrTown ?? '').trim();
    final state = (user?.state ?? '').trim();
    final pin = (user?.pinCode ?? '').trim();

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle(Icons.verified_user_outlined, 'Saved Profile & Address'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  _syncFromUser(user, forceEditState: false);
                  setState(() => _isEditing = true);
                },
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: Text('Edit', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDarkGreen,
                  side: const BorderSide(color: Color(0xFFBBF7D0)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFE2E8F0), height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 28,
            runSpacing: 14,
            children: [
              _summaryItem('FULL NAME', fullName.isNotEmpty ? fullName : '—'),
              _summaryItem('MOBILE NUMBER', phone.isNotEmpty ? phone : '—'),
              if (altPhone.isNotEmpty) _summaryItem('ALTERNATE PHONE', altPhone),
              if (email.isNotEmpty) _summaryItem('EMAIL', email),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.location_on_rounded, size: 18, color: AppColors.primaryDarkGreen),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DELIVERY ADDRESS',
                        style: GoogleFonts.mukta(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        addr.isNotEmpty ? addr : '—',
                        style: GoogleFonts.mukta(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [city, state, if (pin.isNotEmpty) 'PIN - $pin'].where((s) => s.isNotEmpty).join(', '),
                        style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryDarkGreen),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.mukta(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.mukta(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _buildMobileAppBar(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                if (!widget.embeddedInShell)
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded, size: 22, color: AppColors.textPrimary),
                  ),
                Expanded(
                  child: Text(
                    'My Account & Address',
                    style: GoogleFonts.mukta(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView()));
                  },
                  icon: const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.primaryGreen),
                  label: Text(
                    'My Orders',
                    style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primaryGreen),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopBreadcrumb(BuildContext context, double sidePadding) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: sidePadding, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (widget.embeddedInShell) {
                MainShellController.instance.selectTab(0);
              } else {
                Navigator.maybePop(context);
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 15, color: AppColors.primaryDarkGreen),
                  const SizedBox(width: 5),
                  Text('Back', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDarkGreen)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text('Home', style: GoogleFonts.mukta(fontSize: 12, color: AppColors.textMuted)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.textMuted),
          ),
          Text(
            'My Account & Delivery Address',
            style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountQuickStrip(BuildContext context, UserModel? user, bool isMobile) {
    final displayName = (user?.name != null && user!.name!.trim().isNotEmpty)
        ? user.name!.trim()
        : 'Account';
    final displayPhone = user?.formattedPhone ?? '';
    final initial = user?.avatarInitial ?? 'A';

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: isMobile ? 46 : 50,
            height: isMobile ? 46 : 50,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2F7D32), Color(0xFF1B5E20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: GoogleFonts.mukta(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                if (displayPhone.isNotEmpty)
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayPhone,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'VERIFIED',
                          style: GoogleFonts.mukta(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDarkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (!isMobile) ...[
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView()));
              },
              icon: const Icon(Icons.local_shipping_outlined, size: 15),
              label: Text('My Orders', style: GoogleFonts.mukta(fontSize: 12.5, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDarkGreen,
                side: const BorderSide(color: Color(0xFFBBF7D0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(width: 8),
          ],
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showSignOutConfirmationDialog(context);
              if (confirmed == true && context.mounted) {
                AuthController.instance.logout();
                if (!widget.embeddedInShell) {
                  Navigator.pop(context);
                }
              }
            },
            icon: const Icon(Icons.logout_rounded, size: 15),
            label: Text('Sign Out', style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileFormCard(UserModel? user, bool isMobile) {
    final canCancelEdit = _hasCompleteProfile(user);
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionTitle(Icons.person_outline_rounded, 'Personal Details'),
                if (canCancelEdit)
                  TextButton(
                    onPressed: () {
                      _syncFromUser(user, forceEditState: false);
                      setState(() => _isEditing = false);
                    },
                    child: Text('Cancel', style: GoogleFonts.mukta(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _nameController,
              label: 'Full Name *',
              hint: 'Enter your full name',
              icon: Icons.badge_outlined,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null,
            ),
            const SizedBox(height: 12),
            if (isMobile) ...[
              _buildReadOnlyField(
                label: 'Mobile Number',
                value: user?.formattedPhone ?? '',
                icon: Icons.phone_android_rounded,
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _altPhoneController,
                label: 'Alternate Phone (Optional)',
                hint: '10-digit mobile number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _emailController,
                label: 'Email (Optional)',
                hint: 'you@example.com',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: _buildReadOnlyField(
                      label: 'Mobile Number',
                      value: user?.formattedPhone ?? '',
                      icon: Icons.phone_android_rounded,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildTextField(
                      controller: _altPhoneController,
                      label: 'Alternate Phone (Optional)',
                      hint: '10-digit mobile number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildTextField(
                      controller: _emailController,
                      label: 'Email (Optional)',
                      hint: 'you@example.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),
            const Divider(color: Color(0xFFE2E8F0), height: 1),
            const SizedBox(height: 18),

            _sectionTitle(Icons.location_on_outlined, 'Delivery Address'),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _addressController,
              label: 'Address *',
              hint: 'House / Flat No., Street, Area, Landmark',
              icon: Icons.home_outlined,
              maxLines: 2,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your delivery address' : null,
            ),
            const SizedBox(height: 12),

            if (isMobile) ...[
              _buildPinCodeField(),
              const SizedBox(height: 12),
              _buildStateDropdown(),
              const SizedBox(height: 12),
              _buildCityDropdown(),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 26, child: _buildPinCodeField()),
                  const SizedBox(width: 14),
                  Expanded(flex: 37, child: _buildStateDropdown()),
                  const SizedBox(width: 14),
                  Expanded(flex: 37, child: _buildCityDropdown()),
                ],
              ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveProfile,
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  _isSaving ? 'Saving...' : 'Save Profile & Address',
                  style: GoogleFonts.mukta(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinCodeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          controller: _pinCodeController,
          label: 'PIN Code *',
          hint: '6-digit PIN',
          icon: Icons.pin_drop_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          onChanged: _onPinCodeChanged,
          suffix: _isLookingUpPin
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen),
                  ),
                )
              : null,
          validator: (v) {
            if (v == null || !RegExp(r'^[1-9][0-9]{5}$').hasMatch(v.trim())) {
              return 'Enter valid 6-digit PIN';
            }
            return null;
          },
        ),
        if (_pincodeStatusText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              _pincodeStatusText!,
              style: GoogleFonts.mukta(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _pincodeStatusText!.contains('Select') ? const Color(0xFFD97706) : AppColors.primaryGreen,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStateDropdown() {
    final effectiveValue = (_selectedState != null && _states.contains(_selectedState)) ? _selectedState : null;
    return DropdownButtonFormField<String>(
      initialValue: effectiveValue,
      isExpanded: true,
      decoration: _inputDecoration(label: 'State *', icon: Icons.map_outlined),
      hint: Text('-- Select State --', style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textMuted)),
      items: _states
          .map((s) => DropdownMenuItem(
                value: s,
                child: Text(s, overflow: TextOverflow.ellipsis, style: GoogleFonts.mukta(fontSize: 13)),
              ))
          .toList(),
      onChanged: (val) {
        if (val == null || val == _selectedState) return;
        setState(() {
          _selectedState = val;
          _selectedCity = null;
          _cities = [];
        });
        _loadCitiesForState(val);
      },
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Please select state' : null,
    );
  }

  Widget _buildCityDropdown() {
    final effectiveCity = (_selectedCity != null && _cities.contains(_selectedCity)) ? _selectedCity : null;
    return DropdownButtonFormField<String>(
      initialValue: effectiveCity,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'City *',
        icon: Icons.location_city_outlined,
        suffix: _isLoadingCities
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen),
                ),
              )
            : null,
      ),
      hint: Text(
        _isLoadingCities
            ? 'Loading cities...'
            : (_selectedState == null ? 'Select State first' : '-- Select City --'),
        style: GoogleFonts.mukta(fontSize: 13, color: AppColors.textMuted),
      ),
      items: _cities
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c, overflow: TextOverflow.ellipsis, style: GoogleFonts.mukta(fontSize: 13)),
              ))
          .toList(),
      onChanged: _selectedState == null
          ? null
          : (val) => setState(() => _selectedCity = val),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Please select city' : null,
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primaryGreen),
        const SizedBox(width: 7),
        Text(
          title,
          style: GoogleFonts.mukta(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      onChanged: onChanged,
      validator: validator,
      style: GoogleFonts.mukta(fontSize: 13.5, color: AppColors.textPrimary),
      decoration: _inputDecoration(label: label, hint: hint, icon: icon, suffix: suffix),
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return TextFormField(
      key: ValueKey('readonly_${label}_$value'),
      initialValue: value,
      readOnly: true,
      style: GoogleFonts.mukta(fontSize: 13.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
      decoration: _inputDecoration(label: label, icon: icon, fillColor: Colors.white),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    required IconData icon,
    Widget? suffix,
    Color fillColor = Colors.white,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
      hintStyle: GoogleFonts.mukta(fontSize: 12.5, color: AppColors.textMuted),
      prefixIcon: Icon(icon, size: 18, color: AppColors.textMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
      ),
    );
  }
}
