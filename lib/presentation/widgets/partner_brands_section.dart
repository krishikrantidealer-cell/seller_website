import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/app_constants.dart';
import '../../core/network/websocket_service.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../data/models/catalog_models.dart';
import '../../data/services/merchandising_service.dart';
import 'shimmer_skeleton.dart';
import 'view_all_pill_button.dart';

/// Represents a partner brand merged from the Seller Directory (logos) and
/// live product catalog (product counts & fallback imagery).
class PartnerBrandEntry {
  final String displayName;
  final String searchQuery;
  final int productCount;
  final String? logoUrl;
  final String? fallbackImageUrl;
  final bool isOurBrand;

  const PartnerBrandEntry({
    required this.displayName,
    required this.searchQuery,
    required this.productCount,
    required this.logoUrl,
    required this.fallbackImageUrl,
    required this.isOurBrand,
  });
}

/// Shared controller that fetches and caches Seller Directory brand logos
/// from `GET /api/v1/products/brands` for both the home carousel and nav menu.
class PartnerBrandController extends ChangeNotifier {
  static final PartnerBrandController instance = PartnerBrandController._();
  PartnerBrandController._() {
    WebSocketService().brandUpdates.listen((_) => refresh());
    WebSocketService().productUpdates.listen((_) => refresh());
  }

  List<_ApiBrandRecord> _apiBrands = const [];
  bool _isLoading = false;
  bool _loaded = false;

  bool get isLoading => _isLoading || !_loaded;

  Future<void> refresh() async {
    _loaded = false;
    await ensureLoaded();
  }

  Future<void> ensureLoaded() async {
    if (_loaded || _isLoading) return;
    _isLoading = true;
    try {
      final uri = Uri.parse(
        '${AppConstants.apiBaseUrl}/products/brands?_t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        final rawList = decoded is Map ? decoded['data'] : decoded;
        if (rawList is List) {
          final parsed = rawList
              .whereType<Map>()
              .map(
                (m) => _ApiBrandRecord(
                  name: (m['name'] ?? '').toString().trim(),
                  logoUrl: (m['logoUrl'] ?? '').toString().trim(),
                  isOurBrand: m['isOurBrand'] == true,
                ),
              )
              .where((b) => b.name.isNotEmpty)
              .toList();
          _apiBrands = parsed;
          _loaded = true;
          notifyListeners();
        }
      }
    } catch (_) {
      // Ignore network errors; callers handle empty list gracefully.
    } finally {
      _isLoading = false;
    }
  }

  bool isBrandVisible(String rawBrand) {
    if (!_loaded) return true;
    final key = _normalizeKey(rawBrand);
    return _apiBrands.any((b) => _normalizeKey(b.name) == key);
  }

  String _normalizeKey(String raw) {
    final compact = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.contains('ebs') || compact.contains('essential bio')) {
      return 'ebs essential bio crop science';
    }
    if (compact == 'bayer' ||
        compact == 'bayer cropscience ltd' ||
        compact == 'bayer crop science ltd') {
      return 'bayer';
    }
    if (compact == 'syngenta' || compact == 'syngenta india ltd') {
      return 'syngenta';
    }
    return compact;
  }

  String _preferredLabel(String raw, String key) {
    return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  List<PartnerBrandEntry> buildMergedBrands(
    List<ProductItem> allProducts, {
    bool ebsFirst = false,
  }) {
    if (_apiBrands.isEmpty) return const [];

    final counts = <String, int>{};
    final logos = <String, String>{};
    final displayMap = <String, String>{};
    final ourBrandKeys = <String>{};

    for (final b in _apiBrands) {
      if (b.logoUrl.isEmpty) continue;
      final key = _normalizeKey(b.name);
      displayMap.putIfAbsent(key, () => _preferredLabel(b.name, key));
      logos.putIfAbsent(key, () => b.logoUrl);
      if (b.isOurBrand || key == 'ebs essential bio crop science') {
        ourBrandKeys.add(key);
      }
    }

    for (final p in allProducts) {
      final rawBrand = p.brandName.trim().isNotEmpty
          ? p.brandName.trim()
          : p.vendor.trim();
      if (rawBrand.isEmpty) continue;
      final key = _normalizeKey(rawBrand);
      if (displayMap.containsKey(key)) {
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }

    final entryBySlug = <String, PartnerBrandEntry>{};
    final entries = displayMap.entries.map((e) {
      final key = e.key;
      final label = e.value;
      final isEbs = ourBrandKeys.contains(key);
      final entry = PartnerBrandEntry(
        displayName: label,
        searchQuery: 'brand:$label',
        productCount: counts[key] ?? 0,
        logoUrl: logos[key],
        fallbackImageUrl: null,
        isOurBrand: isEbs,
      );
      entryBySlug[_canonicalBrandSlug(key)] = entry;
      return entry;
    }).toList();

    entries.sort((a, b) {
      final cmp = b.productCount.compareTo(a.productCount);
      return cmp != 0 ? cmp : a.displayName.compareTo(b.displayName);
    });

    final merchSurface = MerchandisingController.instance.surfaces['home:brands'];
    if (merchSurface != null && merchSurface.orderedProductIds.isNotEmpty) {
      final ordered = <PartnerBrandEntry>[];
      final seen = <String>{};
      for (final slug in merchSurface.orderedProductIds) {
        final match = entryBySlug[slug];
        if (match != null && seen.add(match.displayName)) {
          ordered.add(match);
        }
      }
      for (final fallback in entries) {
        if (seen.add(fallback.displayName)) {
          ordered.add(fallback);
        }
      }
      return ordered;
    }

    final ebsIdx = entries.indexWhere((e) => e.isOurBrand);
    final targetIdx = ebsFirst ? 0 : 1;
    if (ebsIdx >= 0 && entries.length > targetIdx && ebsIdx != targetIdx) {
      final ebs = entries.removeAt(ebsIdx);
      entries.insert(targetIdx, ebs);
    }

    return entries;
  }

  String _canonicalBrandSlug(String normalizedKey) {
    if (normalizedKey == 'ebs essential bio crop science') {
      return 'ebs-essential-bio-crop-science';
    }
    if (normalizedKey == 'bayer') return 'bayer';
    if (normalizedKey == 'syngenta') return 'syngenta';
    return MerchandisingController.normalizeBrandSlug(normalizedKey);
  }
}

/// Auto-scrolling "Explore Our Partner Brands" section with real seller logos
/// from `GET /api/v1/products/brands` and a flagship highlighted EBS card.
class PartnerBrandsSection extends StatefulWidget {
  final List<ProductItem> allProducts;
  final bool isMobile;
  final ValueChanged<String> onSelectBrand;

  const PartnerBrandsSection({
    super.key,
    required this.allProducts,
    required this.isMobile,
    required this.onSelectBrand,
  });

  @override
  State<PartnerBrandsSection> createState() => _PartnerBrandsSectionState();
}

class _PartnerBrandsSectionState extends State<PartnerBrandsSection> {
  static const Color _brandRed = Color(0xFFC81E1E);

  final ScrollController _scrollController = ScrollController();
  Timer? _autoScrollTimer;
  bool _isUserInteracting = false;
  int _activeDotIndex = 0;
  List<PartnerBrandEntry> _cachedBrands = const [];

  @override
  void initState() {
    super.initState();
    _cachedBrands = PartnerBrandController.instance
        .buildMergedBrands(widget.allProducts);
    _scrollController.addListener(_onScroll);
    PartnerBrandController.instance.addListener(_onBrandsUpdated);
    MerchandisingController.instance.addListener(_onBrandsUpdated);
    PartnerBrandController.instance.ensureLoaded();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startAutoScroll());
  }

  @override
  void didUpdateWidget(covariant PartnerBrandsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.allProducts, widget.allProducts) ||
        oldWidget.allProducts.length != widget.allProducts.length) {
      _cachedBrands = PartnerBrandController.instance
          .buildMergedBrands(widget.allProducts);
    }
  }

  @override
  void dispose() {
    PartnerBrandController.instance.removeListener(_onBrandsUpdated);
    MerchandisingController.instance.removeListener(_onBrandsUpdated);
    _autoScrollTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onBrandsUpdated() {
    _cachedBrands = PartnerBrandController.instance
        .buildMergedBrands(widget.allProducts);
    if (mounted) setState(() {});
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || _isUserInteracting || !_scrollController.hasClients) {
        return;
      }
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;

      final next = _scrollController.offset + 0.9;
      if (next >= max) {
        _scrollController.jumpTo(0.0);
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final cardStep = widget.isMobile ? 174.0 : 218.0;
    final brands = _cachedBrands;
    if (brands.isEmpty) return;
    final idx = ((_scrollController.offset / cardStep).round()) % brands.length;
    if (idx != _activeDotIndex && mounted) {
      setState(() => _activeDotIndex = idx);
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    final target = (_scrollController.offset + delta).clamp(0.0, max);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  List<PartnerBrandEntry> _buildMergedBrands() => _cachedBrands;

  void _showAllBrandsDialog(List<PartnerBrandEntry> brands) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(
          horizontal: widget.isMobile ? 12 : 40,
          vertical: 24,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 580),
          child: Padding(
            padding: EdgeInsets.all(widget.isMobile ? 16 : 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TrText(
                            'OUR TRUSTED BRANDS',
                            style: GoogleFonts.mukta(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: _brandRed,
                            ),
                          ),
                          TrText(
                            'All Partner Brands (${brands.length})',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 19 : 22,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                SizedBox(height: widget.isMobile ? 12 : 16),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: widget.isMobile ? 2 : 3,
                      crossAxisSpacing: widget.isMobile ? 10 : 14,
                      mainAxisSpacing: widget.isMobile ? 10 : 14,
                      childAspectRatio: widget.isMobile ? 1.25 : 1.35,
                    ),
                    itemCount: brands.length,
                    itemBuilder: (_, index) {
                      final brand = brands[index];
                      return _BrandCard(
                        brand: brand,
                        isMobile: true,
                        onTap: () {
                          Navigator.of(ctx).pop();
                          widget.onSelectBrand(brand.searchQuery);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brands = _buildMergedBrands();
    if (brands.isEmpty) {
      if (PartnerBrandController.instance.isLoading) {
        final pad = widget.isMobile ? 12.0 : 32.0;
        return Container(
          width: double.infinity,
          color: Colors.white,
          padding: EdgeInsets.symmetric(
            vertical: widget.isMobile ? 16 : 36,
            horizontal: pad,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(
                    width: widget.isMobile ? 130 : 190,
                    height: widget.isMobile ? 20 : 28,
                    borderRadius: 8,
                  ),
                  SizedBox(height: widget.isMobile ? 12 : 20),
                  SizedBox(
                    height: widget.isMobile ? 102 : 142,
                    child: Row(
                      children: List.generate(
                        widget.isMobile ? 3 : 6,
                        (i) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                            child: const ShimmerBox(borderRadius: 16),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    final trackBrands = brands;
    final horizontalPad = widget.isMobile ? 12.0 : 32.0;
    final cardW = widget.isMobile ? 162.0 : 200.0;
    final gapW = widget.isMobile ? 12.0 : 18.0;
    final totalTrackWidth = (brands.length * cardW) +
        ((brands.length - 1).clamp(0, 999) * gapW) +
        (horizontalPad * 2);
    final shouldScroll = totalTrackWidth > MediaQuery.sizeOf(context).width;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFFFFBF7)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          top: BorderSide(color: Color(0xFFF1E8DF)),
          bottom: BorderSide(color: Color(0xFFF1E8DF)),
        ),
      ),
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 16 : 44,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Editorial Header Row
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 20,
                                    height: 2.5,
                                    decoration: BoxDecoration(
                                      color: _brandRed,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'OUR TRUSTED BRANDS',
                                    style: GoogleFonts.mukta(
                                      fontSize: widget.isMobile ? 10.5 : 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: _brandRed,
                                    ),
                                  ),
                                ],
                              ),
                              if (!widget.isMobile)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 13,
                                        color: _brandRed,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${brands.length} ${LanguageController.instance.tr('verified_agri_brands')}',
                                        style: GoogleFonts.mukta(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF991B1B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: widget.isMobile ? 2 : 6),
                          Builder(
                            builder: (context) {
                              final words = LanguageController.instance
                                  .tr('shop_by_brands')
                                  .trim()
                                  .split(RegExp(r'\s+'));
                              final firstPart = words.length > 1
                                  ? '${words.sublist(0, words.length - 1).join(' ')} '
                                  : '';
                              final lastWord = words.isNotEmpty ? words.last : '';
                              return RichText(
                                text: TextSpan(
                                  style: GoogleFonts.mukta(
                                    fontSize: widget.isMobile ? 22 : 34,
                                    fontWeight: FontWeight.w800,
                                    height: 1.12,
                                    color: const Color(0xFF111827),
                                  ),
                                  children: [
                                    if (firstPart.isNotEmpty) TextSpan(text: firstPart),
                                    TextSpan(
                                      text: lastWord,
                                      style: const TextStyle(color: _brandRed),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          if (!widget.isMobile) ...[
                            const SizedBox(height: 4),
                            Text(
                              LanguageController.instance.tr('discover_crop_brands'),
                              style: GoogleFonts.mukta(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!widget.isMobile) ...[
                      const SizedBox(width: 12),
                      ViewAllPillButton(
                        label: LanguageController.instance.tr('view_all_brands'),
                        compact: true,
                        onTap: () => _showAllBrandsDialog(brands),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: widget.isMobile ? 14 : 28),

              // Auto-Scrolling Carousel with Subtle Edge Fades
              MouseRegion(
                onEnter: (_) => _isUserInteracting = true,
                onExit: (_) => _isUserInteracting = false,
                child: Listener(
                  onPointerDown: (_) => _isUserInteracting = true,
                  onPointerUp: (_) => _isUserInteracting = false,
                  onPointerCancel: (_) => _isUserInteracting = false,
                  child: SizedBox(
                    height: widget.isMobile ? 124 : 142,
                    child: Stack(
                      clipBehavior: widget.isMobile ? Clip.none : Clip.hardEdge,
                      children: [
                        ListView.separated(
                          controller: _scrollController,
                          scrollDirection: Axis.horizontal,
                          clipBehavior: widget.isMobile ? Clip.none : Clip.hardEdge,
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                            vertical: widget.isMobile ? 4 : 6,
                          ),
                          itemCount: trackBrands.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(width: widget.isMobile ? 12 : 18),
                          itemBuilder: (_, index) {
                            final brand = trackBrands[index];
                            return SizedBox(
                              width: widget.isMobile ? 162 : 200,
                              child: _BrandCard(
                                brand: brand,
                                isMobile: widget.isMobile,
                                onTap: () =>
                                    widget.onSelectBrand(brand.searchQuery),
                              ),
                            );
                          },
                        ),
                        if (!widget.isMobile && shouldScroll) ...[
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: 36,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFFFFFDF9),
                                      const Color(0xFFFFFDF9)
                                          .withValues(alpha: 0),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 0,
                            width: 36,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFFFFFDF9)
                                          .withValues(alpha: 0),
                                      const Color(0xFFFFFDF9),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (shouldScroll) ...[
                SizedBox(height: widget.isMobile ? 8 : 18),

                // Bottom Dots + Prev/Next Controls
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                  child: Row(
                    mainAxisAlignment: widget.isMobile
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(
                              brands.length > 12 ? 12 : brands.length,
                              (idx) {
                                final active = idx == (_activeDotIndex % 12);
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.only(right: 5),
                                  width: active
                                      ? (widget.isMobile ? 18 : 24)
                                      : (widget.isMobile ? 5.5 : 7),
                                  height: widget.isMobile ? 5.5 : 7,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? _brandRed
                                        : const Color(0xFFCBD5E1),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (!widget.isMobile) ...[
                        const SizedBox(width: 12),
                        Row(
                          children: [
                            _CarouselNavButton(
                              icon: Icons.chevron_left_rounded,
                              onTap: () => _scrollBy(-260),
                            ),
                            const SizedBox(width: 8),
                            _CarouselNavButton(
                              icon: Icons.chevron_right_rounded,
                              onTap: () => _scrollBy(260),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (widget.isMobile) ...[
                const SizedBox(height: 14),
                Center(
                  child: ViewAllPillButton(
                    label: LanguageController.instance.tr('view_all'),
                    isMobile: true,
                    onTap: () => _showAllBrandsDialog(brands),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ApiBrandRecord {
  final String name;
  final String logoUrl;
  final bool isOurBrand;

  const _ApiBrandRecord({
    required this.name,
    required this.logoUrl,
    required this.isOurBrand,
  });
}

class _BrandCard extends StatefulWidget {
  final PartnerBrandEntry brand;
  final bool isMobile;
  final VoidCallback onTap;

  const _BrandCard({
    required this.brand,
    required this.isMobile,
    required this.onTap,
  });

  @override
  State<_BrandCard> createState() => _BrandCardState();
}

class _BrandCardState extends State<_BrandCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final logoUrl = widget.brand.logoUrl;
    final fallbackUrl = widget.brand.fallbackImageUrl;
    final displayImage = (logoUrl != null && logoUrl.isNotEmpty)
        ? logoUrl
        : fallbackUrl;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: _isHovered
              ? Matrix4.translationValues(0, -5, 0)
              : Matrix4.identity(),
          padding: EdgeInsets.all(widget.isMobile ? 6 : 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.isMobile ? 14 : 18),
            color: Colors.white,
            border: Border.all(
              color: _isHovered
                  ? _brandRed.withValues(alpha: 0.7)
                  : const Color(0xFFE5E7EB),
              width: _isHovered ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isHovered ? 0.1 : 0.04),
                blurRadius: _isHovered ? 20 : 12,
                offset: Offset(0, _isHovered ? 8 : 4),
              ),
            ],
          ),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(widget.isMobile ? 10 : 16),
                child: (displayImage != null && displayImage.isNotEmpty)
                    ? Image.network(
                        displayImage,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.low,
                        gaplessPlayback: true,
                        webHtmlElementStrategy:
                            WebHtmlElementStrategy.fallback,
                        errorBuilder: (_, _, _) => _BrandMonogram(
                          name: widget.brand.displayName,
                        ),
                      )
                    : _BrandMonogram(
                        name: widget.brand.displayName,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandMonogram extends StatelessWidget {
  final String name;
  const _BrandMonogram({required this.name});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        initials.isEmpty ? 'B' : initials,
        style: GoogleFonts.mukta(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF334155),
        ),
      ),
    );
  }
}

class _ViewAllBrandsButton extends StatefulWidget {
  final bool isMobile;
  final VoidCallback onTap;

  const _ViewAllBrandsButton({
    required this.isMobile,
    required this.onTap,
  });

  @override
  State<_ViewAllBrandsButton> createState() => _ViewAllBrandsButtonState();
}

class _ViewAllBrandsButtonState extends State<_ViewAllBrandsButton> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: widget.isMobile ? 11 : 18,
            vertical: widget.isMobile ? 6 : 10,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? _brandRed : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isHovered ? _brandRed : _brandRed.withValues(alpha: 0.45),
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: _brandRed.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isMobile
                    ? LanguageController.instance.tr('view_all')
                    : LanguageController.instance.tr('view_all_brands'),
                style: GoogleFonts.mukta(
                  fontSize: widget.isMobile ? 11.5 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? Colors.white : const Color(0xFF111827),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: _isHovered ? Colors.white : _brandRed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarouselNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CarouselNavButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 20,
          color: const Color(0xFF334155),
        ),
      ),
    );
  }
}
