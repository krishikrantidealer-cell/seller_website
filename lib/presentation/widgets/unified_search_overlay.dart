import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/voice_search_helper.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/category_api_service.dart';
import '../../data/services/search_service.dart';
import '../category/category_detail_view.dart';
import '../product_detail/product_detail_view.dart';
import '../search/search_results_view.dart';
import 'app_product_image.dart';
import 'partner_brands_section.dart';

/// Full-screen mobile search experience matching Figma design (`media_1797078850073_9f55a91f.png`).
class MobileSearchScreen extends StatefulWidget {
  final List<ProductItem> allProducts;
  final String initialQuery;
  final bool initialTechnicalMode;
  final ValueChanged<String>? onSubmitQuery;

  const MobileSearchScreen({
    super.key,
    required this.allProducts,
    this.initialQuery = '',
    this.initialTechnicalMode = false,
    this.onSubmitQuery,
  });

  @override
  State<MobileSearchScreen> createState() => _MobileSearchScreenState();
}

class _MobileSearchScreenState extends State<MobileSearchScreen> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _creamBg = Color(0xFFFAF7F2);
  static const Color _darkTop = Color(0xFF18191B);

  late final TextEditingController _ctrl;
  final FocusNode _focusNode = FocusNode();
  late bool _isTechnical;
  List<String> _recentSearches = const [];
  Timer? _debounce;
  List<ProductItem>? _remoteMatches;
  String _lastRemoteQuery = '';

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialQuery);
    _isTechnical = widget.initialTechnicalMode;
    _loadRecent();
    _ctrl.addListener(_scheduleRemoteSearch);
    if (widget.initialQuery.trim().length >= 2) {
      _scheduleRemoteSearch();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.removeListener(_scheduleRemoteSearch);
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scheduleRemoteSearch() {
    final q = _ctrl.text.trim();
    final key = '$q|$_isTechnical';
    if (key == _lastRemoteQuery) return;
    _debounce?.cancel();
    if (q.length < 2) {
      _lastRemoteQuery = key;
      if (_remoteMatches != null && mounted) {
        setState(() => _remoteMatches = null);
      }
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 220), () async {
      _lastRemoteQuery = key;
      final res = await ProductSearchService.searchRemote(q, technicalOnly: _isTechnical, size: 12);
      if (!mounted || _lastRemoteQuery != key) return;
      setState(() => _remoteMatches = res);
    });
  }

  Future<void> _loadRecent() async {
    final list = await ProductSearchService.getRecentSearches();
    if (mounted) setState(() => _recentSearches = list);
  }

  Future<void> _submit(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    await ProductSearchService.addRecentSearch(q);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (widget.onSubmitQuery != null) {
      widget.onSubmitQuery!(q);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SearchResultsView(initialQuery: q)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _ctrl.text.trim();
    final localMatches = query.isEmpty
        ? const <ProductItem>[]
        : (_isTechnical
            ? ProductSearchService.searchByTechnical(widget.allProducts, query)
            : ProductSearchService.search(widget.allProducts, query));
    final matches = query.isEmpty
        ? const <ProductItem>[]
        : ProductSearchService.mergeResults(_remoteMatches, localMatches);

    return Scaffold(
      backgroundColor: _creamBg,
      body: SafeArea(
        child: Column(
          children: [
            // Dark Top Bar with Back Arrow + Search Input + Red Search Button
            Container(
              color: _darkTop,
              padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.fromLTRB(12, 4, 5, 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded,
                              color: _brandRed, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              focusNode: _focusNode,
                              onChanged: (_) => setState(() {}),
                              onSubmitted: _submit,
                              style: GoogleFonts.mukta(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                isCollapsed: true,
                                filled: true,
                                fillColor: Colors.transparent,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                hintText: _isTechnical
                                    ? 'Search active ingredient, e.g. Imidacloprid...'
                                    : 'Search products, crops, brands...',
                                hintStyle: GoogleFonts.mukta(
                                  fontSize: 13,
                                  color: const Color(0xFF78716C),
                                ),
                              ),
                            ),
                          ),
                          if (query.isNotEmpty)
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 28, minHeight: 32),
                              icon: const Icon(Icons.close_rounded,
                                  size: 17, color: Color(0xFF78716C)),
                              onPressed: () => setState(() => _ctrl.clear()),
                            ),
                          Material(
                            color: _brandRed,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () async {
                                final spoken =
                                    await showVoiceSearchDialog(context);
                                if (spoken != null &&
                                    spoken.isNotEmpty &&
                                    mounted) {
                                  setState(() => _ctrl.text = spoken);
                                }
                              },
                              child: const Tooltip(
                                message: 'Voice Search',
                                child: SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(
                                    Icons.mic_none_rounded,
                                    size: 19,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  // Search Mode Tabs: Product Name vs Technical Name
                  Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          label: 'Search by Product Name',
                          selected: !_isTechnical,
                          onTap: () => setState(() => _isTechnical = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeTabButton(
                          label: 'Search by Technical Name',
                          selected: _isTechnical,
                          onTap: () => setState(() => _isTechnical = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  if (query.isEmpty && _isTechnical) ...[
                    _TechnicalNamesAZList(
                      allProducts: widget.allProducts,
                      onSelectTechnicalName: (tech) {
                        setState(() => _ctrl.text = tech);
                      },
                    ),
                  ] else if (query.isEmpty) ...[
                    if (_recentSearches.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.history_rounded,
                                  size: 16, color: Color(0xFF57534E)),
                              const SizedBox(width: 6),
                              Text(
                                'Recent Searches',
                                style: GoogleFonts.mukta(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1C1917),
                                ),
                              ),
                            ],
                          ),
                          InkWell(
                            onTap: () async {
                              await ProductSearchService.clearRecentSearches();
                              if (mounted) {
                                setState(() => _recentSearches = const []);
                              }
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Clear all',
                                style: GoogleFonts.mukta(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: _brandRed,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFECE6DE)),
                        ),
                        child: Column(
                          children: List.generate(_recentSearches.length, (i) {
                            final term = _recentSearches[i];
                            return Column(
                              children: [
                                ListTile(
                                  dense: true,
                                  leading: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3EF),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.history_rounded,
                                        size: 16, color: Color(0xFF78716C)),
                                  ),
                                  title: Text(
                                    term,
                                    style: GoogleFonts.mukta(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1C1917),
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.north_east_rounded,
                                      size: 16,
                                      color: Color(0xFF78716C),
                                    ),
                                    tooltip: 'Fill search',
                                    onPressed: () {
                                      setState(() => _ctrl.text = term);
                                    },
                                  ),
                                  onTap: () => _submit(term),
                                ),
                                if (i < _recentSearches.length - 1)
                                  const Divider(
                                      height: 1, color: Color(0xFFF3EFE9)),
                              ],
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Popular Searches
                    Row(
                      children: [
                        const Icon(Icons.trending_up_rounded,
                            size: 16, color: _brandRed),
                        const SizedBox(width: 6),
                        Text(
                          'Popular Searches',
                          style: GoogleFonts.mukta(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1C1917),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ProductSearchService.popularSearches.map((t) {
                        return InkWell(
                          onTap: () => _submit(t),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: const Color(0xFFE7E2DA)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.trending_up_rounded,
                                    size: 13, color: _brandRed),
                                const SizedBox(width: 5),
                                Text(
                                  t,
                                  style: GoogleFonts.mukta(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1C1917),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ] else ...[
                    Text(
                      '${matches.length} ${matches.length == 1 ? 'result' : 'results'} for "$query"',
                      style: GoogleFonts.mukta(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF57534E),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (matches.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFECE6DE)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.search_off_rounded,
                                size: 36, color: Color(0xFFA8A29E)),
                            const SizedBox(height: 8),
                            Text(
                              'No matching products found',
                              style: GoogleFonts.mukta(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1C1917),
                              ),
                            ),
                            Text(
                              'Try switching between Product Name & Technical Name.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.mukta(
                                fontSize: 12.5,
                                color: const Color(0xFF78716C),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      ...matches.take(10).map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _SearchProductTile(
                              product: p,
                              onTap: () {
                                ProductSearchService.addRecentSearch(query);
                                Navigator.of(context).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProductDetailView(product: p),
                                  ),
                                );
                              },
                            ),
                          )),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _submit(query),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _brandRed,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'View All Results for "$query"',
                            style: GoogleFonts.mukta(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width Desktop Search Overlay matching Figma design (`media_1797078870498_f5b36ee0.jpg`).
class DesktopSearchOverlay extends StatefulWidget {
  final List<ProductItem> allProducts;
  final String initialQuery;
  final bool initialTechnicalMode;
  final Widget logoWidget;
  final ValueChanged<String>? onSubmitQuery;

  const DesktopSearchOverlay({
    super.key,
    required this.allProducts,
    required this.logoWidget,
    this.initialQuery = '',
    this.initialTechnicalMode = false,
    this.onSubmitQuery,
  });

  @override
  State<DesktopSearchOverlay> createState() => _DesktopSearchOverlayState();
}

class _DesktopSearchOverlayState extends State<DesktopSearchOverlay> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _creamBg = Color(0xFFFAF7F2);

  late final TextEditingController _ctrl;
  final FocusNode _focusNode = FocusNode();
  late bool _isTechnical;
  List<String> _recentSearches = const [];
  Timer? _debounce;
  List<ProductItem>? _remoteMatches;
  String _lastRemoteQuery = '';

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialQuery);
    _isTechnical = widget.initialTechnicalMode;
    _loadRecent();
    _ctrl.addListener(_scheduleRemoteSearch);
    if (widget.initialQuery.trim().length >= 2) {
      _scheduleRemoteSearch();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.removeListener(_scheduleRemoteSearch);
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scheduleRemoteSearch() {
    final q = _ctrl.text.trim();
    final key = '$q|$_isTechnical';
    if (key == _lastRemoteQuery) return;
    _debounce?.cancel();
    if (q.length < 2) {
      _lastRemoteQuery = key;
      if (_remoteMatches != null && mounted) {
        setState(() => _remoteMatches = null);
      }
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 220), () async {
      _lastRemoteQuery = key;
      final res = await ProductSearchService.searchRemote(q, technicalOnly: _isTechnical, size: 12);
      if (!mounted || _lastRemoteQuery != key) return;
      setState(() => _remoteMatches = res);
    });
  }

  Future<void> _loadRecent() async {
    final list = await ProductSearchService.getRecentSearches();
    if (mounted) setState(() => _recentSearches = list);
  }

  Future<void> _submit(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    await ProductSearchService.addRecentSearch(q);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (widget.onSubmitQuery != null) {
      widget.onSubmitQuery!(q);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SearchResultsView(initialQuery: q)),
      );
    }
  }

  List<String> _extractTopBrands() {
    PartnerBrandController.instance.ensureLoaded();
    final merged = PartnerBrandController.instance
        .buildMergedBrands(widget.allProducts);
    if (merged.isNotEmpty) {
      return merged.take(8).map((b) => b.displayName).toList();
    }
    final byKey = <String, ({String display, int count})>{};
    for (final p in widget.allProducts) {
      final b = (p.brandName.isNotEmpty ? p.brandName : p.vendor).trim();
      if (b.isEmpty) continue;
      if (!PartnerBrandController.instance.isBrandVisible(b)) continue;
      final key = b.toLowerCase();
      final prev = byKey[key];
      if (prev == null) {
        byKey[key] = (display: b, count: 1);
      } else {
        // Prefer mixed-case display over ALL-CAPS (e.g., "Anand Agro Care" over "ANAND AGRO CARE")
        final prevIsUpper = prev.display == prev.display.toUpperCase();
        final currIsUpper = b == b.toUpperCase();
        final bestDisplay =
            (prevIsUpper && !currIsUpper) ? b : prev.display;
        byKey[key] = (display: bestDisplay, count: prev.count + 1);
      }
    }
    final sorted = byKey.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    return sorted.take(8).map((e) => e.display).toList();
  }

  ({IconData icon, Color fg, Color bg}) _categoryStyle(String name) {
    final n = name.toLowerCase();
    if (n.contains('protection')) {
      return (
        icon: Icons.shield_outlined,
        fg: _brandRed,
        bg: const Color(0xFFFEE2E2),
      );
    }
    if (n.contains('nutrition')) {
      return (
        icon: Icons.spa_outlined,
        fg: const Color(0xFFB45309),
        bg: const Color(0xFFFEF3C7),
      );
    }
    if (n.contains('fertilizer')) {
      return (
        icon: Icons.water_drop_outlined,
        fg: const Color(0xFF1D4ED8),
        bg: const Color(0xFFDBEAFE),
      );
    }
    return (
      icon: Icons.eco_outlined,
      fg: const Color(0xFF15803D),
      bg: const Color(0xFFDCFCE7),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _ctrl.text.trim();
    final localMatches = query.isEmpty
        ? widget.allProducts.take(6).toList()
        : (_isTechnical
            ? ProductSearchService.searchByTechnical(widget.allProducts, query)
            : ProductSearchService.search(widget.allProducts, query));
    final matches = query.isEmpty
        ? localMatches
        : ProductSearchService.mergeResults(_remoteMatches, localMatches);
    final topBrands = _extractTopBrands();
    final rootCategories = CategoryController.instance.categories.take(4).toList();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Material(
        color: Colors.black.withValues(alpha: 0.42),
        child: Column(
          children: [
            // White Top Search Header
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1220),
                  child: Row(
                    children: [
                      widget.logoWidget,
                      const SizedBox(width: 28),
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFE5E1DA),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              const Icon(Icons.search_rounded,
                                  color: _brandRed, size: 21),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _ctrl,
                                  focusNode: _focusNode,
                                  onChanged: (_) => setState(() {}),
                                  onSubmitted: _submit,
                                  style: GoogleFonts.mukta(
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    isCollapsed: true,
                                    filled: true,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    hintText: _isTechnical
                                        ? 'Search active ingredient, e.g. Imidacloprid, Buprofezin...'
                                        : 'Search products, brands or crop problems...',
                                    hintStyle: GoogleFonts.mukta(
                                      fontSize: 14.5,
                                      color: const Color(0xFF78716C),
                                    ),
                                  ),
                                ),
                              ),
                              if (query.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18, color: Color(0xFF78716C)),
                                  onPressed: () =>
                                      setState(() => _ctrl.clear()),
                                ),
                              IconButton(
                                tooltip: 'Voice Search',
                                icon: const Icon(Icons.mic_none_rounded,
                                    size: 20, color: _brandRed),
                                onPressed: () async {
                                  final spoken =
                                      await showVoiceSearchDialog(context);
                                  if (spoken != null &&
                                      spoken.isNotEmpty &&
                                      mounted) {
                                    setState(() => _ctrl.text = spoken);
                                  }
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: ElevatedButton(
                                  onPressed: () => _submit(_ctrl.text),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _brandRed,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                  ),
                                  child: Text(
                                    'Search',
                                    style: GoogleFonts.mukta(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3EF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFE7E2DA)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                      color: const Color(0xFFE2DDD5)),
                                ),
                                child: Text(
                                  'Esc',
                                  style: GoogleFonts.mukta(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF57534E),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Close',
                                style: GoogleFonts.mukta(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1C1917),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.close_rounded,
                                  size: 16, color: Color(0xFF57534E)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Cream Body Container
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height - 110,
              ),
              decoration: const BoxDecoration(
                color: _creamBg,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1220),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 2-Tab Segmented Switcher
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0ECE4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _DesktopModeTab(
                                icon: Icons.inventory_2_outlined,
                                title: 'Search by Product Name',
                                subtitle: 'Brand or product, e.g. Azolex',
                                selected: !_isTechnical,
                                onTap: () =>
                                    setState(() => _isTechnical = false),
                              ),
                              const SizedBox(width: 6),
                              _DesktopModeTab(
                                icon: Icons.science_outlined,
                                title: 'Search by Technical Name',
                                subtitle: 'Active ingredient, e.g. Imidacloprid',
                                selected: _isTechnical,
                                onTap: () =>
                                    setState(() => _isTechnical = true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // 2-Column Content: Left (Recent/Trending/Products), Right (Brands/Categories/Help)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 7,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (query.isEmpty && _isTechnical) ...[
                                    _TechnicalNamesAZList(
                                      allProducts: widget.allProducts,
                                      onSelectTechnicalName: (tech) {
                                        setState(() => _ctrl.text = tech);
                                      },
                                    ),
                                  ] else ...[
                                  if (query.isEmpty &&
                                      _recentSearches.isNotEmpty) ...[
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Recent ',
                                                style: GoogleFonts.mukta(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color:
                                                      const Color(0xFF1C1917),
                                                ),
                                              ),
                                              TextSpan(
                                                text: 'Searches',
                                                style: GoogleFonts.mukta(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: _brandRed,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () async {
                                            await ProductSearchService
                                                .clearRecentSearches();
                                            if (mounted) {
                                              setState(() =>
                                                  _recentSearches = const []);
                                            }
                                          },
                                          child: Text(
                                            'Clear history',
                                            style: GoogleFonts.mukta(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: _brandRed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _recentSearches.map((term) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                                color: const Color(0xFFE7E2DA)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              InkWell(
                                                onTap: () => _submit(term),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                        Icons.history_rounded,
                                                        size: 14,
                                                        color:
                                                            Color(0xFF78716C)),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      term,
                                                      style: GoogleFonts.mukta(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: const Color(
                                                            0xFF1C1917),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              InkWell(
                                                onTap: () async {
                                                  await ProductSearchService
                                                      .removeRecentSearch(term);
                                                  await _loadRecent();
                                                },
                                                child: const Icon(
                                                    Icons.close_rounded,
                                                    size: 14,
                                                    color: Color(0xFFA8A29E)),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 20),
                                  ],

                                  if (query.isEmpty && _isTechnical) ...[
                    _TechnicalNamesAZList(
                      allProducts: widget.allProducts,
                      onSelectTechnicalName: (tech) {
                        setState(() => _ctrl.text = tech);
                      },
                    ),
                  ] else if (query.isEmpty) ...[
                                    RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Trending ',
                                            style: GoogleFonts.mukta(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF1C1917),
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Searches',
                                            style: GoogleFonts.mukta(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: _brandRed,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: ProductSearchService
                                          .popularSearches
                                          .map((term) {
                                        return InkWell(
                                          onTap: () => _submit(term),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFE7E2DA)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                    Icons.trending_up_rounded,
                                                    size: 14,
                                                    color: _brandRed),
                                                const SizedBox(width: 6),
                                                Text(
                                                  term,
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        const Color(0xFF1C1917),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 20),
                                  ],

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          children: [
                                            TextSpan(
                                              text: query.isEmpty
                                                  ? 'Suggested '
                                                  : 'Matching ',
                                              style: GoogleFonts.mukta(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF1C1917),
                                              ),
                                            ),
                                            TextSpan(
                                              text: 'Products',
                                              style: GoogleFonts.mukta(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: _brandRed,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (query.isNotEmpty &&
                                          matches.isNotEmpty)
                                        TextButton(
                                          onPressed: () => _submit(query),
                                          child: Text(
                                            'View all (${matches.length}) →',
                                            style: GoogleFonts.mukta(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: _brandRed,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  if (matches.isEmpty)
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                            color: const Color(0xFFECE6DE)),
                                      ),
                                      child: Text(
                                        'No products matched "$query". Try switching to ${_isTechnical ? "Search by Product Name" : "Search by Technical Name"}.',
                                        style: GoogleFonts.mukta(
                                          fontSize: 13.5,
                                          color: const Color(0xFF57534E),
                                        ),
                                      ),
                                    )
                                  else
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 12,
                                        mainAxisExtent: 76,
                                      ),
                                      itemCount: matches.take(6).length,
                                      itemBuilder: (ctx, i) {
                                        final p = matches[i];
                                        return _SearchProductTile(
                                          product: p,
                                          onTap: () {
                                            if (query.isNotEmpty) {
                                              ProductSearchService
                                                  .addRecentSearch(query);
                                            }
                                            Navigator.of(context).pop();
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ProductDetailView(
                                                        product: p),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),

                            // Right Sidebar Column
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  if (topBrands.isNotEmpty) ...[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: const Color(0xFFECE6DE)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          RichText(
                                            text: TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: 'Shop by ',
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        const Color(0xFF1C1917),
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: 'Brand',
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: _brandRed,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: topBrands.map((b) {
                                              return _HoverPillChip(
                                                label: b,
                                                onTap: () => _submit(b),
                                              );
                                            }).toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  if (rootCategories.isNotEmpty) ...[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: const Color(0xFFECE6DE)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          RichText(
                                            text: TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: 'Popular ',
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        const Color(0xFF1C1917),
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: 'Categories',
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: _brandRed,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          ...rootCategories.map((cat) {
                                            final style =
                                                _categoryStyle(cat.name);
                                            return _HoverCategoryRow(
                                              title: cat.name,
                                              icon: style.icon,
                                              iconColor: style.fg,
                                              iconBg: style.bg,
                                              onTap: () {
                                                Navigator.of(context).pop();
                                                Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        CategoryDetailView(
                                                      initialCategoryId: cat.id,
                                                    ),
                                                  ),
                                                );
                                              },
                                            );
                                          }),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  InkWell(
                                    onTap: () => launchUrl(
                                      Uri.parse(
                                          'tel:${AppConstants.helplineNumber}'),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF4F1EA),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: const Color(0xFFE7E2DA)),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFDCFCE7),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Icon(
                                              Icons.headset_mic_outlined,
                                              size: 18,
                                              color: Color(0xFF15803D),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "Can't find a product?",
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        const Color(0xFF1C1917),
                                                  ),
                                                ),
                                                Text(
                                                  'Our crop experts can help: ${AppConstants.helplineNumber}',
                                                  style: GoogleFonts.mukta(
                                                    fontSize: 12,
                                                    color:
                                                        const Color(0xFF57534E),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TechnicalNamesAZList extends StatefulWidget {
  final List<ProductItem> allProducts;
  final ValueChanged<String> onSelectTechnicalName;

  const _TechnicalNamesAZList({
    required this.allProducts,
    required this.onSelectTechnicalName,
  });

  @override
  State<_TechnicalNamesAZList> createState() => _TechnicalNamesAZListState();
}

class _TechnicalNamesAZListState extends State<_TechnicalNamesAZList> {
  static const Color _brandRed = Color(0xFFC81E1E);
  String? _expandedLetter;

  Map<String, List<({String techName, List<String> productTitles})>>
      _buildGrouped() {
    final byTech = <String, ({String display, List<String> titles})>{};
    for (final p in widget.allProducts) {
      final tech = p.technicalName.trim();
      if (tech.isEmpty) continue;
      final key = tech.toLowerCase();
      final entry = byTech.putIfAbsent(
        key,
        () => (display: tech, titles: <String>[]),
      );
      if (p.title.trim().isNotEmpty &&
          !entry.titles.contains(p.title.trim())) {
        entry.titles.add(p.title.trim());
      }
    }

    final grouped =
        <String, List<({String techName, List<String> productTitles})>>{};
    for (final item in byTech.values) {
      final first = item.display[0].toUpperCase();
      final letter = RegExp(r'[A-Z]').hasMatch(first) ? first : '#';
      grouped
          .putIfAbsent(letter, () => [])
          .add((techName: item.display, productTitles: item.titles));
    }

    final sortedKeys = grouped.keys.toList()..sort();
    final result =
        <String, List<({String techName, List<String> productTitles})>>{};
    for (final k in sortedKeys) {
      final list = grouped[k]!
        ..sort((a, b) =>
            a.techName.toLowerCase().compareTo(b.techName.toLowerCase()));
      result[k] = list;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _buildGrouped();
    final letters = grouped.keys.toList();
    if (letters.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFECE6DE)),
        ),
        child: Text(
          'No technical names available yet.',
          style: GoogleFonts.mukta(
            fontSize: 13.5,
            color: const Color(0xFF57534E),
          ),
        ),
      );
    }

    final activeLetter =
        (_expandedLetter != null && grouped.containsKey(_expandedLetter))
            ? _expandedLetter
            : (_expandedLetter == '' ? null : letters.first);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Technical names A–Z',
          style: GoogleFonts.mukta(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1C1917),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Tap a letter to see matching technical names.',
          style: GoogleFonts.mukta(
            fontSize: 12.5,
            color: const Color(0xFF78716C),
          ),
        ),
        const SizedBox(height: 12),
        ...letters.map((letter) {
          final items = grouped[letter]!;
          final isExpanded = activeLetter == letter;
          final countLabel = items.length == 1
              ? '1 technical name'
              : '${items.length} technical names';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isExpanded
                    ? _brandRed.withValues(alpha: 0.28)
                    : const Color(0xFFECE6DE),
              ),
            ),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() {
                      _expandedLetter = isExpanded ? '' : letter;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isExpanded
                                ? _brandRed
                                : const Color(0xFFF3F0EA),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            letter,
                            style: GoogleFonts.mukta(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isExpanded
                                  ? Colors.white
                                  : const Color(0xFF1C1917),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            countLabel,
                            style: GoogleFonts.mukta(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1C1917),
                            ),
                          ),
                        ),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: isExpanded
                              ? _brandRed
                              : const Color(0xFF78716C),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isExpanded) ...[
                  const Divider(height: 1, color: Color(0xFFF3EFE9)),
                  ...List.generate(items.length, (idx) {
                    final item = items[idx];
                    final subtitle = item.productTitles.length == 1
                        ? item.productTitles.first
                        : '${item.productTitles.take(2).join(', ')}${item.productTitles.length > 2 ? ' +${item.productTitles.length - 2} more' : ''}';
                    return Column(
                      children: [
                        InkWell(
                          onTap: () =>
                              widget.onSelectTechnicalName(item.techName),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.techName,
                                        style: GoogleFonts.mukta(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1C1917),
                                          height: 1.2,
                                        ),
                                      ),
                                      if (subtitle.isNotEmpty)
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.mukta(
                                            fontSize: 11.5,
                                            color: const Color(0xFF78716C),
                                            height: 1.2,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: Color(0xFF78716C),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (idx < items.length - 1)
                          const Divider(
                              height: 1, color: Color(0xFFF3EFE9)),
                      ],
                    );
                  }),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const Color _brandRed = Color(0xFFC81E1E);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _brandRed : const Color(0xFFE7E2DA),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: GoogleFonts.mukta(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? _brandRed : const Color(0xFF44403C),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopModeTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _DesktopModeTab({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  static const Color _brandRed = Color(0xFFC81E1E);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFE7E2DA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: selected ? _brandRed : const Color(0xFF57534E),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1C1917),
                    height: 1.15,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.mukta(
                    fontSize: 11,
                    color: const Color(0xFF78716C),
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HoverPillChip extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _HoverPillChip({required this.label, required this.onTap});

  @override
  State<_HoverPillChip> createState() => _HoverPillChipState();
}

class _HoverPillChipState extends State<_HoverPillChip> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _hovered ? const Color(0xFFFFF5F5) : const Color(0xFFFAF8F5),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFE7E2DA),
            ),
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.mukta(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _hovered ? _brandRed : const Color(0xFF1C1917),
            ),
          ),
        ),
      ),
    );
  }
}

class _HoverCategoryRow extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _HoverCategoryRow({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  State<_HoverCategoryRow> createState() => _HoverCategoryRowState();
}

class _HoverCategoryRowState extends State<_HoverCategoryRow> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered ? const Color(0xFFFAF7F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: widget.iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(widget.icon, size: 16, color: widget.iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _hovered ? _brandRed : const Color(0xFF1C1917),
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _hovered ? _brandRed : const Color(0xFF78716C),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchProductTile extends StatefulWidget {
  final ProductItem product;
  final VoidCallback onTap;

  const _SearchProductTile({
    required this.product,
    required this.onTap,
  });

  @override
  State<_SearchProductTile> createState() => _SearchProductTileState();
}

class _SearchProductTileState extends State<_SearchProductTile> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final brand = product.brandName.isNotEmpty
        ? product.brandName
        : (product.vendor.isNotEmpty ? product.vendor : product.category);
    final price = (product.variants.isNotEmpty
            ? product.variants.first.displayRate
            : product.displayRate)
        .round();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFECE6DE),
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF8F5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: AppProductImage(
                  imageUrl: product.imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.mukta(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: _hovered ? _brandRed : const Color(0xFF1C1917),
                        height: 1.15,
                      ),
                    ),
                    if (product.technicalName.isNotEmpty)
                      Text(
                        product.technicalName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF57534E),
                          height: 1.15,
                        ),
                      ),
                    if (brand.isNotEmpty)
                      Text(
                        brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: 11,
                          color: const Color(0xFF78716C),
                          height: 1.15,
                        ),
                      ),
                  ],
                ),
              ),
              if (price > 0) ...[
                const SizedBox(width: 8),
                Text(
                  '₹$price',
                  style: GoogleFonts.mukta(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1C1917),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _hovered ? _brandRed : const Color(0xFF78716C),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a browser Web Speech API voice search dialog and returns the spoken transcript.
Future<String?> showVoiceSearchDialog(BuildContext context) {
  final langCode = LanguageController.instance.current.code;
  final speechLang = langCode == 'hi' ? 'hi-IN' : 'en-IN';
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _VoiceListeningDialog(speechLang: speechLang),
  );
}

class _VoiceListeningDialog extends StatefulWidget {
  final String speechLang;

  const _VoiceListeningDialog({required this.speechLang});

  @override
  State<_VoiceListeningDialog> createState() => _VoiceListeningDialogState();
}

class _VoiceListeningDialogState extends State<_VoiceListeningDialog>
    with SingleTickerProviderStateMixin {
  static const Color _brandRed = Color(0xFFC81E1E);
  late final AnimationController _pulse;
  VoiceSearchSession? _session;
  String? _errorText;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _start();
  }

  void _start() {
    setState(() => _errorText = null);
    _session = VoiceSearchHelper.startListening(
      lang: widget.speechLang,
      onResult: (transcript) {
        if (!mounted || _closed) return;
        _closed = true;
        Navigator.of(context).pop(transcript);
      },
      onError: (msg) {
        if (!mounted || _closed) return;
        setState(() => _errorText = msg);
      },
    );
  }

  @override
  void dispose() {
    _closed = true;
    _session?.stop();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final s = _errorText == null ? (1.0 + _pulse.value * 0.16) : 1.0;
                  return Transform.scale(
                    scale: s,
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: _errorText == null
                            ? _brandRed
                            : const Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                        boxShadow: _errorText == null
                            ? [
                                BoxShadow(
                                  color: _brandRed.withValues(alpha: 0.32),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        _errorText == null
                            ? Icons.mic_rounded
                            : Icons.mic_off_rounded,
                        color: _errorText == null ? Colors.white : _brandRed,
                        size: 32,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                _errorText == null ? 'Listening...' : 'Voice Search',
                style: GoogleFonts.mukta(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1C1917),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _errorText ??
                    'Speak a product, brand, crop, or technical name (e.g. "Azolex" or "Imidacloprid")',
                textAlign: TextAlign.center,
                style: GoogleFonts.mukta(
                  fontSize: 13,
                  color: const Color(0xFF57534E),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      _closed = true;
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.mukta(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF57534E),
                      ),
                    ),
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _start,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        'Try Again',
                        style: GoogleFonts.mukta(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
