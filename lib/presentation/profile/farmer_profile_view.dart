import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/india_location_helper.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/order_models.dart';
import '../../data/models/wishlist_state.dart';
import '../orders/my_orders_view.dart';
import '../shell/main_shell_view.dart';
import '../technical/technical_search_view.dart';
import '../wishlist/wishlist_view.dart';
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
        backgroundColor: err == null ? AppColors.primaryCrimson : const Color(0xFFDC2626),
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
      animation: Listenable.merge([
        AuthController.instance,
        OrdersController.instance,
        WishlistController.instance,
        LanguageController.instance,
      ]),
      builder: (context, _) {
        final user = AuthController.instance.currentUser;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFFBF9F5),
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
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePadding,
                          isMobile ? 14 : 26,
                          sidePadding,
                          isMobile ? 84 : 44,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1320),
                            child: isMobile
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      _buildMobileHeroCard(context, user),
                                      const SizedBox(height: 12),
                                      _buildMobileQuickActions(context),
                                      const SizedBox(height: 12),
                                      _buildLanguageSwitcherCard(isMobile: true),
                                      const SizedBox(height: 12),
                                      if (_isEditing)
                                        _buildProfileFormCard(user, isMobile)
                                      else
                                        _buildSavedSummaryCard(user, isMobile),
                                    ],
                                  )
                                : Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: _buildDesktopSidebarCard(context, user),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        flex: 8,
                                        child: _isEditing
                                            ? _buildProfileFormCard(user, isMobile)
                                            : _buildSavedSummaryCard(user, isMobile),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                      if (!isMobile) const WebFooter(),
                    ],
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
    final locationParts = [if (city.isNotEmpty) city, if (state.isNotEmpty) state].join(', ');
    final hasAddress = addr.isNotEmpty || locationParts.isNotEmpty || pin.isNotEmpty;

    void openEditor() {
      _syncFromUser(user, forceEditState: false);
      setState(() => _isEditing = true);
    }

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE7DE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact Header with non-colliding Edit pill
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  size: 17,
                  color: Color(0xFFC81E1E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TrText(
                      'Delivery & Contact Details',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        fontSize: isMobile ? 14.5 : 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111827),
                        height: 1.15,
                      ),
                    ),
                    TrText(
                      'Auto-filled at checkout for faster orders',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: openEditor,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit_outlined, size: 13.5, color: Color(0xFFC81E1E)),
                        const SizedBox(width: 4),
                        TrText(
                          'Edit',
                          style: GoogleFonts.mukta(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFC81E1E),
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Compact 2-Column Contact Strip
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFAF8F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEDE7DE)),
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _compactContactCell(
                          icon: Icons.person_outline_rounded,
                          label: 'FULL NAME',
                          value: fullName.isNotEmpty ? fullName : '—',
                        ),
                      ),
                      Container(width: 1, color: const Color(0xFFEDE7DE)),
                      Expanded(
                        child: _compactContactCell(
                          icon: Icons.phone_android_rounded,
                          label: 'MOBILE',
                          value: phone.isNotEmpty ? phone : '—',
                        ),
                      ),
                    ],
                  ),
                ),
                if (altPhone.isNotEmpty || email.isNotEmpty) ...[
                  const Divider(height: 1, thickness: 1, color: Color(0xFFEDE7DE)),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        if (altPhone.isNotEmpty)
                          Expanded(
                            child: _compactContactCell(
                              icon: Icons.phone_outlined,
                              label: 'ALT PHONE',
                              value: altPhone,
                            ),
                          ),
                        if (altPhone.isNotEmpty && email.isNotEmpty)
                          Container(width: 1, color: const Color(0xFFEDE7DE)),
                        if (email.isNotEmpty)
                          Expanded(
                            child: _compactContactCell(
                              icon: Icons.email_outlined,
                              label: 'EMAIL',
                              value: email,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Creative Shipping-Pass Style Delivery Address Card
          if (hasAddress)
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Subtle top ribbon
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8E8E8),
                      border: Border(bottom: BorderSide(color: Color(0xFFF8E8E8))),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primaryDarkCrimson),
                        const SizedBox(width: 5),
                        Expanded(
                          child: TrText(
                            'DEFAULT DELIVERY ADDRESS',
                            style: GoogleFonts.mukta(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDarkCrimson,
                              letterSpacing: 0.4,
                              height: 1.1,
                            ),
                          ),
                        ),
                        if (pin.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFE7D8D5)),
                            ),
                            child: Text(
                              'PIN $pin',
                              style: GoogleFonts.mukta(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDarkCrimson,
                                height: 1.1,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (addr.isNotEmpty)
                          Text(
                            addr,
                            style: GoogleFonts.mukta(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111827),
                              height: 1.3,
                            ),
                          ),
                        if (locationParts.isNotEmpty) ...[
                          if (addr.isNotEmpty) const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.near_me_outlined, size: 13, color: Color(0xFF6B7280)),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  locationParts,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.mukta(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF4B5563),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            InkWell(
              onTap: openEditor,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.add_location_alt_outlined, size: 18, color: Color(0xFFC81E1E)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TrText(
                        'Add your delivery address for faster checkout',
                        style: GoogleFonts.mukta(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF991B1B),
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFC81E1E)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _compactContactCell({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 15, color: const Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TrText(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                    letterSpacing: 0.35,
                    height: 1.1,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileAppBar(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEBE5DC))),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (!widget.embeddedInShell) ...[
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded, size: 22, color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 4),
                ],
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC81E1E),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TrText(
                    'My Account & Address',
                    style: GoogleFonts.mukta(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF111827),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView()));
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_shipping_outlined, size: 14, color: Color(0xFFC81E1E)),
                        const SizedBox(width: 5),
                        Text(
                          LanguageController.instance.tr('my_orders'),
                          style: GoogleFonts.mukta(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFC81E1E),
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
                  const Icon(Icons.arrow_back_rounded, size: 15, color: AppColors.primaryDarkCrimson),
                  const SizedBox(width: 5),
                  Text(LanguageController.instance.tr('back'), style: GoogleFonts.mukta(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDarkCrimson)),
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

  Widget _buildDesktopSidebarCard(BuildContext context, UserModel? user) {
    final displayName = (user?.name != null && user!.name!.trim().isNotEmpty)
        ? user.name!.trim()
        : 'Account';
    final displayPhone = user?.formattedPhone ?? '';
    final initial = user?.avatarInitial ?? 'A';
    final cityState = [
      if (user?.district != null && user!.district!.trim().isNotEmpty) user.district!.trim(),
      if (user?.state != null && user!.state!.trim().isNotEmpty) user.state!.trim(),
    ].join(', ');
    final orderCount = OrdersController.instance.allOrders.length;
    final wishlistCount = WishlistController.instance.items.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF801417), Color(0xFF2E7D32)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: GoogleFonts.mukta(
                          fontSize: 24,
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
                            style: GoogleFonts.mukta(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (displayPhone.isNotEmpty)
                            Text(
                              displayPhone,
                              style: GoogleFonts.mukta(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            'Verified Account',
                            style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    if (cityState.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              cityState,
                              style: GoogleFonts.mukta(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _sidebarNavTile(
            icon: Icons.local_shipping_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
            title: 'My Orders',
            subtitle: 'Track packages & order history',
            badgeCount: orderCount,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView())),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          _sidebarNavTile(
            icon: Icons.favorite_outline_rounded,
            iconBg: const Color(0xFFFEF2F2),
            iconColor: const Color(0xFFDC2626),
            title: 'My Wishlist',
            subtitle: 'Saved products for later',
            badgeCount: wishlistCount,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistView())),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          _sidebarNavTile(
            icon: Icons.logout_rounded,
            iconBg: const Color(0xFFFEF2F2),
            iconColor: const Color(0xFFDC2626),
            title: 'Sign Out',
            subtitle: 'Switch or disconnect mobile number',
            isDestructive: true,
            onTap: () async {
              final confirmed = await showSignOutConfirmationDialog(context);
              if (confirmed == true && context.mounted) {
                AuthController.instance.logout();
                if (!widget.embeddedInShell) {
                  Navigator.pop(context);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _sidebarNavTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    int? badgeCount,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      hoverColor: const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.mukta(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDestructive ? const Color(0xFFDC2626) : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.mukta(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            if (badgeCount != null && badgeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.mukta(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: isDestructive ? const Color(0xFFFCA5A5) : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSwitcherCard({bool isMobile = false}) {
    final langCtrl = LanguageController.instance;
    final current = langCtrl.current;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEBE5DC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.translate_rounded, size: 18, color: Color(0xFFC81E1E)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  langCtrl.tr('choose_language'),
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                    height: 1.15,
                  ),
                ),
                Text(
                  current.nativeName,
                  style: GoogleFonts.mukta(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F2EC),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFE5DFD5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: LanguageController.supportedLanguages.map((lang) {
                final selected = lang.code == current.code;
                return InkWell(
                  onTap: () => langCtrl.setLanguage(lang),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFC81E1E) : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      lang.nativeName,
                      style: GoogleFonts.mukta(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : const Color(0xFF374151),
                        height: 1.1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeroCard(BuildContext context, UserModel? user) {
    final displayName = (user?.name != null && user!.name!.trim().isNotEmpty)
        ? user.name!.trim()
        : LanguageController.instance.tr('account');
    final displayPhone = user?.formattedPhone ?? '';
    final initial = user?.avatarInitial ?? 'A';
    final cityState = [
      if (user?.district != null && user!.district!.trim().isNotEmpty) user.district!.trim(),
      if (user?.state != null && user!.state!.trim().isNotEmpty) user.state!.trim(),
    ].join(', ');

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFC81E1E), Color(0xFF881313)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28C81E1E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -28,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -36,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFDE68A).withValues(alpha: 0.85),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: GoogleFonts.mukta(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.mukta(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded, size: 15, color: Color(0xFFFDE68A)),
                            ],
                          ),
                          if (displayPhone.isNotEmpty)
                            Text(
                              displayPhone,
                              style: GoogleFonts.mukta(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.92),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () async {
                        final confirmed = await showSignOutConfirmationDialog(context);
                        if (confirmed == true && context.mounted) {
                          AuthController.instance.logout();
                          if (!widget.embeddedInShell) {
                            Navigator.pop(context);
                          }
                        }
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.logout_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 5),
                            TrText(
                              'Sign Out',
                              style: GoogleFonts.mukta(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (cityState.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 13, color: Color(0xFFFDE68A)),
                        const SizedBox(width: 4),
                        Text(
                          cityState,
                          style: GoogleFonts.mukta(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileQuickActions(BuildContext context) {
    final orderCount = OrdersController.instance.allOrders.length;
    final wishlistCount = WishlistController.instance.items.length;

    return Row(
      children: [
        Expanded(
          child: _mobileActionTile(
            icon: Icons.local_shipping_outlined,
            iconColor: const Color(0xFFC81E1E),
            iconBg: const Color(0xFFFEF2F2),
            title: LanguageController.instance.tr('my_orders'),
            subtitle: orderCount > 0 ? '$orderCount' : 'Track',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersView())),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _mobileActionTile(
            icon: Icons.favorite_outline_rounded,
            iconColor: const Color(0xFFDC2626),
            iconBg: const Color(0xFFFFF1F2),
            title: LanguageController.instance.tr('wishlist'),
            subtitle: wishlistCount > 0 ? '$wishlistCount' : 'Saved',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistView())),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _mobileActionTile(
            icon: Icons.science_outlined,
            iconColor: AppColors.primaryDarkCrimson,
            iconBg: const Color(0xFFF8E8E8),
            title: LanguageController.instance.tr('technical'),
            subtitle: 'Search',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TechnicalSearchView())),
          ),
        ),
      ],
    );
  }

  Widget _mobileActionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEBE5DC)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(height: 6),
            TrText(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.mukta(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF111827),
                height: 1.15,
              ),
            ),
            TrText(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.mukta(fontSize: 10.5, color: const Color(0xFF6B7280)),
            ),
          ],
        ),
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
                  backgroundColor: AppColors.primaryCrimson,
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
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCrimson),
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
                color: _pincodeStatusText!.contains('Select') ? const Color(0xFFD97706) : AppColors.primaryCrimson,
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
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCrimson),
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
        Icon(icon, size: 18, color: AppColors.primaryCrimson),
        const SizedBox(width: 7),
        Expanded(
          child: TrText(
            title,
            style: GoogleFonts.mukta(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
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
        borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.5),
      ),
    );
  }
}
