import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/catalog_models.dart';

/// Represents a normalized partner brand derived from the live product catalog.
class PartnerBrandEntry {
  final String displayName;
  final String searchQuery;
  final int productCount;
  final String? previewImageUrl;
  final bool isOurBrand;

  const PartnerBrandEntry({
    required this.displayName,
    required this.searchQuery,
    required this.productCount,
    required this.previewImageUrl,
    required this.isOurBrand,
  });
}

/// Auto-scrolling "Explore Our Partner Brands" section with the EBS "OUR BRAND"
/// card highlighted in brand red, matching the Krishi Dukaan design system.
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
  static const Color _sectionBg = Colors.white;

  final ScrollController _scrollController = ScrollController();
  Timer? _autoScrollTimer;
  bool _isUserInteracting = false;
  int _activeDotIndex = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startAutoScroll());
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      if (!mounted || _isUserInteracting || !_scrollController.hasClients) {
        return;
      }
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;

      final next = _scrollController.offset + 0.85;
      // Loop seamlessly when reaching the halfway mark of the duplicated track
      final half = max / 2;
      if (next >= half && half > 0) {
        _scrollController.jumpTo(next - half);
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final cardStep = widget.isMobile ? 176.0 : 244.0;
    final brands = _extractBrands();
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
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  List<PartnerBrandEntry> _extractBrands() {
    final counts = <String, int>{};
    final images = <String, String>{};
    final displayMap = <String, String>{};

    String normalizeKey(String raw) {
      final compact = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (compact == 'essential bio crop science' ||
          compact == 'ebs essential bio crop science') {
        return 'ebs essential bio crop science';
      }
      if (compact == 'bayer cropscience ltd' ||
          compact == 'bayer crop science ltd') {
        return 'bayer cropscience ltd';
      }
      return compact;
    }

    String preferredLabel(String raw, String key) {
      if (key == 'ebs essential bio crop science') {
        return 'EBS Crop Care';
      }
      if (key == 'bayer cropscience ltd') {
        return 'Bayer CropScience Ltd';
      }
      return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    for (final p in widget.allProducts) {
      final rawBrand = p.brandName.trim().isNotEmpty
          ? p.brandName.trim()
          : p.vendor.trim();
      if (rawBrand.isEmpty) continue;
      final key = normalizeKey(rawBrand);
      final label = displayMap.putIfAbsent(
        key,
        () => preferredLabel(rawBrand, key),
      );
      counts[label] = (counts[label] ?? 0) + 1;
      if (!images.containsKey(label) && p.imageUrl.trim().isNotEmpty) {
        images[label] = p.imageUrl.trim();
      }
    }

    final entries = counts.keys.map((label) {
      final lower = label.toLowerCase();
      final isEbs = lower.contains('ebs');
      return PartnerBrandEntry(
        displayName: label,
        searchQuery: isEbs ? 'EBS' : label,
        productCount: counts[label] ?? 0,
        previewImageUrl: images[label],
        isOurBrand: isEbs,
      );
    }).toList();

    // Sort by product count descending, then place EBS ("OUR BRAND") prominently
    // at index 1 (or 0 if only 1 brand) so it stands out immediately in view.
    entries.sort((a, b) {
      final cmp = b.productCount.compareTo(a.productCount);
      return cmp != 0 ? cmp : a.displayName.compareTo(b.displayName);
    });

    final ebsIdx = entries.indexWhere((e) => e.isOurBrand);
    if (ebsIdx > 1 && entries.length > 2) {
      final ebs = entries.removeAt(ebsIdx);
      entries.insert(1, ebs);
    }

    return entries;
  }

  void _showAllBrandsDialog(List<PartnerBrandEntry> brands) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 540),
          child: Padding(
            padding: const EdgeInsets.all(24),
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
                          Text(
                            'OUR TRUSTED BRANDS',
                            style: GoogleFonts.mukta(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: _brandRed,
                            ),
                          ),
                          Text(
                            'All Partner Brands',
                            style: GoogleFonts.mukta(
                              fontSize: 22,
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
                const SizedBox(height: 16),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: widget.isMobile ? 2 : 3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.05,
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
    final brands = _extractBrands();
    if (brands.isEmpty) return const SizedBox.shrink();

    // Repeat enough copies so the horizontal auto-scroll track always loops smoothly.
    final trackBrands = <PartnerBrandEntry>[];
    final repeatCount = brands.length < 4 ? 6 : 2;
    for (int i = 0; i < repeatCount; i++) {
      trackBrands.addAll(brands);
    }

    final horizontalPad = widget.isMobile ? 12.0 : 32.0;

    return Container(
      width: double.infinity,
      color: _sectionBg,
      padding: EdgeInsets.symmetric(
        vertical: widget.isMobile ? 22 : 40,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 18,
                                height: 2,
                                color: _brandRed,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'OUR TRUSTED BRANDS',
                                style: GoogleFonts.mukta(
                                  fontSize: widget.isMobile ? 10.5 : 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                  color: _brandRed,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: widget.isMobile ? 2 : 4),
                          RichText(
                            text: TextSpan(
                              style: GoogleFonts.mukta(
                                fontSize: widget.isMobile ? 22 : 32,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                color: const Color(0xFF111827),
                              ),
                              children: const [
                                TextSpan(text: 'Explore Our '),
                                TextSpan(
                                  text: 'Partner Brands',
                                  style: TextStyle(color: _brandRed),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Discover crop-care brands. Find the right products for your farm.',
                            style: GoogleFonts.mukta(
                              fontSize: widget.isMobile ? 12.5 : 14.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _ViewAllBrandsButton(
                      isMobile: widget.isMobile,
                      onTap: () => _showAllBrandsDialog(brands),
                    ),
                  ],
                ),
              ),
              SizedBox(height: widget.isMobile ? 16 : 26),

              // Auto-Scrolling Horizontal Carousel
              MouseRegion(
                onEnter: (_) => _isUserInteracting = true,
                onExit: (_) => _isUserInteracting = false,
                child: Listener(
                  onPointerDown: (_) => _isUserInteracting = true,
                  onPointerUp: (_) => _isUserInteracting = false,
                  onPointerCancel: (_) => _isUserInteracting = false,
                  child: SizedBox(
                    height: widget.isMobile ? 198 : 232,
                    child: ListView.separated(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      itemCount: trackBrands.length,
                      separatorBuilder: (_, _) =>
                          SizedBox(width: widget.isMobile ? 12 : 18),
                      itemBuilder: (_, index) {
                        final brand = trackBrands[index];
                        return SizedBox(
                          width: widget.isMobile ? 164 : 226,
                          child: _BrandCard(
                            brand: brand,
                            isMobile: widget.isMobile,
                            onTap: () => widget.onSelectBrand(brand.searchQuery),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              SizedBox(height: widget.isMobile ? 14 : 20),

              // Bottom Dots + Manual Prev/Next Controls
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Indicator dots
                    Row(
                      children: List.generate(brands.length, (idx) {
                        final active = idx == _activeDotIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 6),
                          width: active ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: active
                                ? _brandRed
                                : const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                    // Prev / Next arrow buttons
                    Row(
                      children: [
                        _CarouselNavButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: () =>
                              _scrollBy(widget.isMobile ? -180 : -260),
                        ),
                        const SizedBox(width: 8),
                        _CarouselNavButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () =>
                              _scrollBy(widget.isMobile ? 180 : 260),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    final isOurBrand = widget.brand.isOurBrand;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: _isHovered
              ? Matrix4.translationValues(0, -3, 0)
              : Matrix4.identity(),
          padding: EdgeInsets.all(widget.isMobile ? 10 : 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: isOurBrand
                ? const LinearGradient(
                    colors: [Color(0xFFD61F26), Color(0xFFA81218)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isOurBrand ? null : Colors.white,
            border: Border.all(
              color: isOurBrand
                  ? const Color(0xFFB91C1C)
                  : (_isHovered
                      ? _brandRed.withValues(alpha: 0.6)
                      : const Color(0xFFE5E7EB)),
              width: isOurBrand ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isOurBrand
                    ? _brandRed.withValues(alpha: _isHovered ? 0.28 : 0.18)
                    : Colors.black.withValues(alpha: _isHovered ? 0.08 : 0.03),
                blurRadius: _isHovered ? 16 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top logo / product preview box
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isOurBrand
                        ? Colors.white
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(11),
                    border: isOurBrand
                        ? null
                        : Border.all(color: const Color(0xFFF1F5F9)),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(widget.isMobile ? 10 : 14),
                          child: isOurBrand
                              ? Image.asset(
                                  'assets/images/ebs_logo.png',
                                  fit: BoxFit.contain,
                                )
                              : (widget.brand.previewImageUrl != null
                                  ? Image.network(
                                      widget.brand.previewImageUrl!,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) =>
                                          _BrandMonogram(
                                        name: widget.brand.displayName,
                                      ),
                                    )
                                  : _BrandMonogram(
                                      name: widget.brand.displayName,
                                    )),
                        ),
                      ),
                      if (isOurBrand)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _brandRed,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'OUR BRAND',
                              style: GoogleFonts.mukta(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: widget.isMobile ? 8 : 11),

              // Brand Title
              Text(
                widget.brand.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.mukta(
                  fontSize: widget.isMobile ? 13.5 : 15,
                  fontWeight: FontWeight.w800,
                  color: isOurBrand ? Colors.white : const Color(0xFF111827),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),

              // Shop Brand footer row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Shop Brand',
                    style: GoogleFonts.mukta(
                      fontSize: widget.isMobile ? 11.5 : 12.5,
                      fontWeight: FontWeight.w700,
                      color: isOurBrand ? Colors.white : _brandRed,
                    ),
                  ),
                  Container(
                    width: widget.isMobile ? 24 : 26,
                    height: widget.isMobile ? 24 : 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOurBrand
                          ? Colors.white.withValues(alpha: 0.22)
                          : (_isHovered ? _brandRed : Colors.white),
                      border: Border.all(
                        color: isOurBrand
                            ? Colors.white.withValues(alpha: 0.55)
                            : _brandRed.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: isOurBrand
                          ? Colors.white
                          : (_isHovered ? Colors.white : _brandRed),
                    ),
                  ),
                ],
              ),
            ],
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        initials.isEmpty ? 'B' : initials,
        style: GoogleFonts.mukta(
          fontSize: 20,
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
            horizontal: widget.isMobile ? 10 : 16,
            vertical: widget.isMobile ? 5 : 9,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? _brandRed : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isHovered ? _brandRed : _brandRed.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isMobile ? 'View All' : 'View All Brands',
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
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8F0)),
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
