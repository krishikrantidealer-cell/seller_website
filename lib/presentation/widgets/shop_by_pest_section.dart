import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/dynamic_translation_service.dart';
import '../../core/localization/language_controller.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';
import 'view_all_pill_button.dart';

/// Dynamic "Identify the Pest. Protect Your Crops." section powered by the
/// live `Shop by Pests` collection (`slug: shop-by-pests`).
/// Features an interactive Magnifier Spotlight card on the left and a curved-wave
/// pest card carousel on the right.
class ShopByPestSection extends StatefulWidget {
  final StoreCollection collection;
  final bool isMobile;
  final ValueChanged<StoreSubCollection> onSelectPest;
  final VoidCallback onViewAllPests;

  const ShopByPestSection({
    super.key,
    required this.collection,
    required this.isMobile,
    required this.onSelectPest,
    required this.onViewAllPests,
  });

  @override
  State<ShopByPestSection> createState() => _ShopByPestSectionState();
}

class _ShopByPestSectionState extends State<ShopByPestSection> {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _sectionBg = Color(0xFFFDFBF7);

  final ScrollController _scrollController = ScrollController();
  Timer? _spotlightTimer;
  int _activePestIndex = 0;
  int _currentPage = 0;
  bool _isHoveringSection = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (!widget.isMobile) {
      _spotlightTimer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
        if (!mounted || _isHoveringSection) return;
        final subs = _activeSubs;
        if (subs.length <= 1) return;
        setState(() {
          _activePestIndex = (_activePestIndex + 1) % subs.length;
        });
      });
    }
  }

  @override
  void dispose() {
    _spotlightTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  List<StoreSubCollection> get _activeSubs =>
      widget.collection.subCollections.where((s) => s.isActive).toList();

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final totalPages = (_activeSubs.length / 2).ceil().clamp(1, 9);
    final ratio = (_scrollController.offset / max).clamp(0.0, 1.0);
    final page = (ratio * (totalPages - 1)).round();
    if (page != _currentPage && mounted) {
      setState(() => _currentPage = page);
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

  String _subtitleFor(StoreSubCollection sub) {
    final lower = sub.name.toLowerCase();
    if (lower.contains('miner')) return 'Leaf-mining larva';
    if (lower.contains('aphid')) return 'Sap-sucking colony';
    if (lower.contains('whitefl')) return 'Honeydew & virus vector';
    if (lower.contains('thrip')) return 'Rasping-sucking pest';
    if (lower.contains('borer')) return 'Fruit & pod boring larva';
    if (lower.contains('hopper') || lower.contains('bph')) {
      return 'Paddy stem hopper';
    }
    return 'Targeted crop pest control';
  }

  IconData _iconFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('miner')) return Icons.eco_outlined;
    if (lower.contains('aphid')) return Icons.bug_report_outlined;
    if (lower.contains('whitefl')) return Icons.flutter_dash_outlined;
    if (lower.contains('thrip')) return Icons.pest_control_outlined;
    if (lower.contains('borer')) return Icons.coronavirus_outlined;
    return Icons.pest_control_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final subs = _activeSubs;
    if (subs.isEmpty) return const SizedBox.shrink();

    final safeIdx = _activePestIndex.clamp(0, subs.length - 1);
    final activePest = subs[safeIdx];
    final horizontalPad = widget.isMobile ? 12.0 : 32.0;
    final totalPages = (subs.length / 2).ceil().clamp(1, 9);

    return MouseRegion(
      onEnter: (_) => _isHoveringSection = true,
      onExit: (_) => _isHoveringSection = false,
      child: Container(
        width: double.infinity,
        color: _sectionBg,
        padding: EdgeInsets.symmetric(
          vertical: widget.isMobile ? 20 : 42,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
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
                                Text(
                                  LanguageController.instance.tr('shop_by_pests_upper'),
                                  style: GoogleFonts.mukta(
                                    fontSize: widget.isMobile ? 10.5 : 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: _brandRed,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 22,
                                  height: 2,
                                  color: _brandRed,
                                ),
                              ],
                            ),
                            SizedBox(height: widget.isMobile ? 2 : 4),
                            Builder(
                              builder: (context) {
                                final words = LanguageController.instance
                                    .tr('spot_the_pest')
                                    .trim()
                                    .split(RegExp(r'\s+'));
                                final splitIdx = (words.length / 2).ceil();
                                final firstPart = words.length > 1
                                    ? '${words.sublist(0, splitIdx).join(' ')} '
                                    : '';
                                final lastPart = words.sublist(splitIdx).join(' ');
                                return RichText(
                                  text: TextSpan(
                                    style: GoogleFonts.mukta(
                                      fontSize: widget.isMobile ? 20 : 34,
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                      color: const Color(0xFF111827),
                                    ),
                                    children: [
                                      if (firstPart.isNotEmpty) TextSpan(text: firstPart),
                                      TextSpan(
                                        text: lastPart,
                                        style: const TextStyle(color: _brandRed),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      if (!widget.isMobile) ...[
                        const SizedBox(width: 12),
                        ViewAllPillButton(
                          label: LanguageController.instance.tr('view_all_pests'),
                          compact: true,
                          onTap: widget.onViewAllPests,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: widget.isMobile ? 14 : 24),

                // Main Content
                LayoutBuilder(
                  builder: (context, constraints) {
                    final showSpotlight =
                        !widget.isMobile && constraints.maxWidth >= 960;

                    if (!showSpotlight) {
                      if (widget.isMobile) {
                        final visibleSubs = subs.take(6).toList();
                        final rows = <Widget>[];
                        for (int i = 0; i < visibleSubs.length; i += 2) {
                          final first = visibleSubs[i];
                          final second = i + 1 < visibleSubs.length
                              ? visibleSubs[i + 1]
                              : null;
                          rows.add(
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 152,
                                    child: _PestWaveCard(
                                      sub: first,
                                      icon: _iconFor(first.name),
                                      isActive: i == safeIdx,
                                      isCompact: true,
                                      onHover: () {},
                                      onTap: () => widget.onSelectPest(first),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: second != null
                                      ? SizedBox(
                                          height: 152,
                                          child: _PestWaveCard(
                                            sub: second,
                                            icon: _iconFor(second.name),
                                            isActive: (i + 1) == safeIdx,
                                            isCompact: true,
                                            onHover: () {},
                                            onTap: () =>
                                                widget.onSelectPest(second),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          );
                          if (i + 2 < visibleSubs.length) {
                            rows.add(const SizedBox(height: 8));
                          }
                        }

                        return Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                          ),
                          child: Column(
                            children: [
                              ...rows,
                              const SizedBox(height: 14),
                              Center(
                                child: ViewAllPillButton(
                                  label: 'View All',
                                  isMobile: true,
                                  onTap: widget.onViewAllPests,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      // Narrow Tablet Horizontal Carousel
                      return Column(
                        children: [
                          SizedBox(
                            height: 250,
                            child: ListView.separated(
                              controller: _scrollController,
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalPad,
                                vertical: 4,
                              ),
                              itemCount: subs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (_, idx) {
                                final sub = subs[idx];
                                return SizedBox(
                                  width: 210,
                                  child: _PestWaveCard(
                                    sub: sub,
                                    icon: _iconFor(sub.name),
                                    isActive: idx == safeIdx,
                                    isCompact: false,
                                    onHover: () =>
                                        setState(() => _activePestIndex = idx),
                                    onTap: () => widget.onSelectPest(sub),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(totalPages, (idx) {
                              final active = idx == _currentPage;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.only(right: 5),
                                width: active ? 20 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: active
                                      ? _brandRed
                                      : const Color(0xFFCBD5E1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    }

                    // Desktop Layout: Left Magnifier Spotlight + Right Curved-Wave Carousel
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 280,
                            child: _buildSpotlightCard(
                              activePest: activePest,
                              activeIndex: safeIdx,
                              totalCount: subs.length,
                            ),
                          ),
                          const SizedBox(width: 22),
                          Expanded(
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 318,
                                  child: ListView.separated(
                                    controller: _scrollController,
                                    scrollDirection: Axis.horizontal,
                                    clipBehavior: Clip.hardEdge,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 2,
                                    ),
                                    itemCount: subs.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 18),
                                    itemBuilder: (_, idx) {
                                      final sub = subs[idx];
                                      return SizedBox(
                                        width: 238,
                                        child: _PestWaveCard(
                                          sub: sub,
                                          icon: _iconFor(sub.name),
                                          isActive: idx == safeIdx,
                                          isCompact: false,
                                          onHover: () => setState(
                                            () => _activePestIndex = idx,
                                          ),
                                          onTap: () => widget.onSelectPest(sub),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                // Bottom Progress Indicator + Prev/Next Buttons
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        ...List.generate(totalPages, (idx) {
                                          final active = idx == _currentPage;
                                          return AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            margin:
                                                const EdgeInsets.only(right: 6),
                                            width: active ? 26 : 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? _brandRed
                                                  : const Color(0xFFD6CFC5),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                          );
                                        }),
                                        const SizedBox(width: 10),
                                        Text(
                                          '${(_currentPage + 1).toString().padLeft(2, '0')} / ${totalPages.toString().padLeft(2, '0')}',
                                          style: GoogleFonts.mukta(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        _PestNavArrow(
                                          icon: Icons.arrow_back_rounded,
                                          onTap: () => _scrollBy(-280),
                                        ),
                                        const SizedBox(width: 8),
                                        _PestNavArrow(
                                          icon: Icons.arrow_forward_rounded,
                                          onTap: () => _scrollBy(280),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpotlightCard({
    required StoreSubCollection activePest,
    required int activeIndex,
    required int totalCount,
  }) {
    final imageUrl = activePest.image?.trim() ?? '';
    return Container(
      height: 368,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDE7DE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            'PEST IDENTIFICATION',
            style: GoogleFonts.mukta(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: _brandRed,
            ),
          ),
          const SizedBox(height: 4),
          TrText(
            'Spot the Pest.\nKnow the Damage.',
            style: GoogleFonts.mukta(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
              height: 1.15,
            ),
          ),
          const SizedBox(height: 14),

          // Magnifying Glass Live Preview
          Expanded(
            child: Center(
              child: SizedBox(
                width: 170,
                height: 126,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Soft stylized leaf silhouette behind lens
                    Positioned(
                      right: 6,
                      top: 14,
                      child: CustomPaint(
                        size: const Size(94, 72),
                        painter: _SoftLeafPainter(),
                      ),
                    ),
                    // Magnifier Handle
                    Positioned(
                      left: 102,
                      top: 86,
                      child: Transform.rotate(
                        angle: 0.78,
                        child: Container(
                          width: 44,
                          height: 11,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF991B1B), Color(0xFFDC2626)],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFF1F2937),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Circular Magnifying Lens with Animated Pest Image
                    Positioned(
                      left: 14,
                      top: 2,
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFF1F5F9),
                          border: Border.all(
                            color: const Color(0xFF1F2937),
                            width: 3.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: imageUrl.isNotEmpty
                                ? AppProductImage(
                                    key: ValueKey(activePest.id),
                                    imageUrl: imageUrl,
                                    width: 104,
                                    height: 104,
                                    fit: BoxFit.cover,
                                    fallbackIcon: _iconFor(activePest.name),
                                  )
                                : Icon(
                                    _iconFor(activePest.name),
                                    key: ValueKey(activePest.id),
                                    size: 40,
                                    color: _brandRed,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const Divider(color: Color(0xFFF1ECE4), height: 18),

          // Now Viewing Counter Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LanguageController.instance.tr('now_viewing'),
                style: GoogleFonts.mukta(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              Text(
                '${(activeIndex + 1).toString().padLeft(2, '0')} / ${totalCount.toString().padLeft(2, '0')} Pests',
                style: GoogleFonts.mukta(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          TrText(
            activePest.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111827),
              height: 1.15,
            ),
          ),
          TrText(
            _subtitleFor(activePest),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.mukta(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),

          // View Pest Details CTA
          InkWell(
            onTap: () => widget.onSelectPest(activePest),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  LanguageController.instance.tr('view_pest_details'),
                  style: GoogleFonts.mukta(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _brandRed,
                  ),
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: _brandRed,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PestWaveCard extends StatefulWidget {
  final StoreSubCollection sub;
  final IconData icon;
  final bool isActive;
  final bool isCompact;
  final VoidCallback onHover;
  final VoidCallback onTap;

  const _PestWaveCard({
    required this.sub,
    required this.icon,
    required this.isActive,
    required this.isCompact,
    required this.onHover,
    required this.onTap,
  });

  @override
  State<_PestWaveCard> createState() => _PestWaveCardState();
}

class _PestWaveCardState extends State<_PestWaveCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.sub.image?.trim() ?? '';
    final highlighted = _isHovered || widget.isActive;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (e) {
        if (e.kind == PointerDeviceKind.mouse) {
          setState(() => _isHovered = true);
          widget.onHover();
        }
      },
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: _isHovered
              ? Matrix4.translationValues(0, -5, 0)
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(widget.isCompact ? 16 : 20),
            border: Border.all(
              color: highlighted
                  ? _brandRed.withValues(alpha: 0.45)
                  : const Color(0xFFEDE7DE),
              width: highlighted ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isHovered ? 0.11 : 0.05),
                blurRadius: _isHovered ? 18 : 10,
                offset: Offset(0, _isHovered ? 7 : 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Top Macro Photo with Curved Wave Bottom Cutout
              Positioned.fill(
                bottom: widget.isCompact ? 42 : 56,
                child: ClipPath(
                  clipper: _BottomWaveClipper(),
                  child: imageUrl.isNotEmpty
                      ? AppProductImage(
                          imageUrl: imageUrl,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          fallbackIcon: widget.icon,
                        )
                      : Container(
                          color: const Color(0xFFE2E8F0),
                          child: Icon(widget.icon, size: 42, color: _brandRed),
                        ),
                ),
              ),
              // Thin Crimson Accent Arc Following the Wave
              Positioned(
                left: 0,
                right: 0,
                bottom: widget.isCompact ? 42 : 56,
                height: 28,
                child: IgnorePointer(
                  child: CustomPaint(painter: _WaveAccentPainter()),
                ),
              ),
              // Bottom Title + Icon + Crimson Arrow Row
              Positioned(
                left: widget.isCompact ? 10 : 14,
                right: widget.isCompact ? 10 : 14,
                bottom: widget.isCompact ? 10 : 14,
                child: Row(
                  children: [
                    Container(
                      width: widget.isCompact ? 24 : 30,
                      height: widget.isCompact ? 24 : 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF1F2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.icon,
                        size: widget.isCompact ? 13 : 15,
                        color: _brandRed,
                      ),
                    ),
                    SizedBox(width: widget.isCompact ? 6 : 9),
                    Expanded(
                      child: TrText(
                        widget.sub.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          fontSize: widget.isCompact ? 13 : 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: widget.isCompact ? 24 : 30,
                      height: widget.isCompact ? 24 : 30,
                      decoration: const BoxDecoration(
                        color: _brandRed,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: widget.isCompact ? 13 : 16,
                        color: Colors.white,
                      ),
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

class _BottomWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height - 24,
        size.width,
        size.height - 8,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WaveAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC81E1E).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height - 24,
        size.width,
        size.height - 8,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SoftLeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCEFD8).withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, size.height * 0.85)
      ..quadraticBezierTo(size.width * 0.25, 0, size.width, size.height * 0.12)
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.92,
        0,
        size.height * 0.85,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PestNavArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _PestNavArrow({required this.icon, required this.onTap});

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
        child: Icon(icon, size: 18, color: const Color(0xFF334155)),
      ),
    );
  }
}
