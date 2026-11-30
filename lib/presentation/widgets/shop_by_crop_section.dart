import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/services/collection_api_service.dart';
import 'app_product_image.dart';

class ShopByCropSection extends StatefulWidget {
  final StoreCollection collection;
  final bool isMobile;
  final void Function(StoreSubCollection sub) onSelectCrop;
  final VoidCallback? onViewAllCrops;

  const ShopByCropSection({
    super.key,
    required this.collection,
    required this.isMobile,
    required this.onSelectCrop,
    this.onViewAllCrops,
  });

  @override
  State<ShopByCropSection> createState() => _ShopByCropSectionState();
}

class _ShopByCropSectionState extends State<ShopByCropSection>
    with TickerProviderStateMixin {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _leafGreen = Color(0xFF3F6212);
  static const Color _accentGreen = Color(0xFF65A30D);
  static const String _gcsBase =
      'https://storage.googleapis.com/sellerhub-prod-media-us/shop-by-crop';
  static const String _farmHorizonUrl = '$_gcsBase/farm-horizon.jpg';

  late final AnimationController _entranceController;
  late final AnimationController _breezeController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _breezeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _breezeController.dispose();
    super.dispose();
  }

  Widget _staggeredReveal({required int index, required Widget child}) {
    final start = (index * 0.08).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  List<({StoreSubCollection sub, String label, String imageUrl})> _selectShowcaseCrops() {
    final source = widget.collection.subCollections
        .where((s) => s.isActive)
        .toList();
    final pool = source.isNotEmpty ? source : widget.collection.subCollections;
    if (pool.isEmpty) return const [];

    final slots = <({List<String> keywords, String label, String imageUrl})>[
      (keywords: ['paddy', 'rice'], label: 'Paddy', imageUrl: '$_gcsBase/paddy.jpg'),
      (keywords: ['cotton'], label: 'Cotton', imageUrl: '$_gcsBase/cotton.jpg'),
      (keywords: ['wheat'], label: 'Wheat', imageUrl: '$_gcsBase/wheat.jpg'),
      (keywords: ['chilli (red)', 'chilli'], label: 'Chilli', imageUrl: '$_gcsBase/chilli.jpg'),
      (keywords: ['vegetable', 'tomato', 'brinjal', 'okra'], label: 'Vegetables', imageUrl: '$_gcsBase/vegetables.jpg'),
      (keywords: ['sugarcane'], label: 'Sugarcane', imageUrl: '$_gcsBase/sugarcane.jpg'),
    ];

    final usedIds = <String>{};
    final result = <({StoreSubCollection sub, String label, String imageUrl})>[];

    for (final slot in slots) {
      StoreSubCollection? match;
      for (final kw in slot.keywords) {
        final idx = pool.indexWhere(
          (s) => !usedIds.contains(s.id) && s.name.toLowerCase().contains(kw),
        );
        if (idx >= 0) {
          match = pool[idx];
          break;
        }
      }
      if (match != null) {
        usedIds.add(match.id);
        result.add((
          sub: match,
          label: slot.label,
          imageUrl: slot.imageUrl,
        ));
      }
    }

    for (final s in pool) {
      if (result.length >= 6) break;
      if (usedIds.contains(s.id)) continue;
      usedIds.add(s.id);
      result.add((
        sub: s,
        label: s.name,
        imageUrl: s.image?.trim() ?? '',
      ));
    }

    return result.take(6).toList();
  }

  @override
  Widget build(BuildContext context) {
    final crops = _selectShowcaseCrops();
    if (crops.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFFDFBF7),
            Color(0xFFFAF1E4),
            Color(0xFFF6E7D3),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        children: [
          // Warm Sunlit Radial Glow uniting the sunrise horizon with the crop arc
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, 0.38),
                    radius: 0.78,
                    colors: [
                      const Color(0xFFFFF3C4).withValues(alpha: 0.55),
                      const Color(0xFFFAF1E4).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Background Layer: Sunny Farm Horizon anchored to bottom, fading up into cream
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: widget.isMobile ? 165 : 290,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Image.network(
                    _farmHorizonUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: widget.isMobile ? 95 : 165,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFAF1E4),
                          const Color(0xFFFAF1E4).withValues(alpha: 0.78),
                          const Color(0xFFFAF1E4).withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.42, 1.0],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Foreground Content: Centered maxWidth 1340 over the background
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1340),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  widget.isMobile ? 14 : 24,
                  widget.isMobile ? 28 : 44,
                  widget.isMobile ? 14 : 24,
                  widget.isMobile ? 84 : 132,
                ),
                child: Column(
                  children: [
          // Eyebrow: — SHOP BY CROP —
          _staggeredReveal(
            index: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 24, height: 1.8, color: _brandRed),
                const SizedBox(width: 10),
                Text(
                  'SHOP BY CROP',
                  style: GoogleFonts.mukta(
                    color: _brandRed,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(width: 10),
                Container(width: 24, height: 1.8, color: _brandRed),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Main Title: Find the Right Products for Your Crop (with green underline & leaves)
          _staggeredReveal(
            index: 0,
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Find the Right Products for ',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(
                    fontSize: widget.isMobile ? 22 : 34,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF111827),
                    height: 1.15,
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Your Crop',
                        style: GoogleFonts.mukta(
                          fontSize: widget.isMobile ? 22 : 34,
                          fontWeight: FontWeight.w800,
                          color: _brandRed,
                          height: 1.15,
                        ),
                      ),
                    ),
                    Positioned(
                      left: -2,
                      right: -4,
                      bottom: 0,
                      height: 8,
                      child: CustomPaint(
                        painter: _GreenUnderlinePainter(color: _accentGreen),
                      ),
                    ),
                    Positioned(
                      right: -30,
                      top: -12,
                      width: 32,
                      height: 26,
                      child: AnimatedBuilder(
                        animation: _breezeController,
                        builder: (_, child) {
                          final angle = (_breezeController.value - 0.5) * 0.08;
                          return Transform.rotate(
                            angle: angle,
                            alignment: Alignment.bottomLeft,
                            child: child,
                          );
                        },
                        child: CustomPaint(
                          painter: _HeaderLeavesPainter(color: _accentGreen),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Subtitle
          _staggeredReveal(
            index: 0,
            child: Text(
              'Explore crop-care products for the crops you grow.',
              textAlign: TextAlign.center,
              style: GoogleFonts.mukta(
                fontSize: widget.isMobile ? 13 : 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF57534E),
              ),
            ),
          ),
          SizedBox(height: widget.isMobile ? 22 : 34),

          // Crops Row (Desktop staggered with vine) vs Mobile/Tablet grid
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 860;
              if (!isWide) {
                final circleSize = constraints.maxWidth < 460 ? 96.0 : 114.0;
                return Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 18,
                  runSpacing: 26,
                  children: crops.asMap().entries.map((entry) {
                    final item = entry.value;
                    return _staggeredReveal(
                      index: entry.key + 1,
                      child: _AnimatedCropCircleCard(
                        label: item.label,
                        imageUrl: item.imageUrl,
                        circleSize: circleSize,
                        onTap: () => widget.onSelectCrop(item.sub),
                      ),
                    );
                  }).toList(),
                );
              }

              // Desktop: 6 staggered circles with generous gaps for organic vine & leaves
              final double stageW = constraints.maxWidth.clamp(860.0, 1300.0);
              final double circleSize =
                  ((stageW - 240) / 6).clamp(116.0, 150.0);
              const offsets = <double>[0.0, 28.0, 0.0, 28.0, 4.0, 12.0];

              return Center(
                child: SizedBox(
                  width: stageW,
                  height: circleSize + 62,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Connecting green vine & leaves behind circles (with gentle breeze)
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _breezeController,
                          builder: (_, _) => CustomPaint(
                            painter: _CropVinePainter(
                              count: crops.length,
                              circleSize: circleSize,
                              offsets: offsets,
                              stemColor: _leafGreen,
                              leafColor: _accentGreen,
                              sway: (_breezeController.value - 0.5) * 0.06,
                            ),
                          ),
                        ),
                      ),
                      // Foreground 6 staggered circles
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: crops.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final item = entry.value;
                          final topOffset = offsets[idx % offsets.length];
                          return Padding(
                            padding: EdgeInsets.only(top: topOffset),
                            child: _staggeredReveal(
                              index: idx + 1,
                              child: _AnimatedCropCircleCard(
                                label: item.label,
                                imageUrl: item.imageUrl,
                                circleSize: circleSize,
                                onTap: () => widget.onSelectCrop(item.sub),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
                    if (widget.onViewAllCrops != null) ...[
                      SizedBox(height: widget.isMobile ? 24 : 32),
                      _staggeredReveal(
                        index: 7,
                        child: _ViewAllCropsButton(
                          isMobile: widget.isMobile,
                          onTap: widget.onViewAllCrops!,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ),
          ],
        ),
      );
  }
}

class _ViewAllCropsButton extends StatefulWidget {
  final bool isMobile;
  final VoidCallback onTap;

  const _ViewAllCropsButton({required this.isMobile, required this.onTap});

  @override
  State<_ViewAllCropsButton> createState() => _ViewAllCropsButtonState();
}

class _ViewAllCropsButtonState extends State<_ViewAllCropsButton> {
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
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _isHovered ? -2 : 0, 0),
          padding: EdgeInsets.symmetric(
            horizontal: widget.isMobile ? 22 : 28,
            vertical: widget.isMobile ? 11 : 13,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? const Color(0xFFB91C1C) : _brandRed,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: _brandRed.withValues(alpha: _isHovered ? 0.36 : 0.24),
                blurRadius: _isHovered ? 16 : 10,
                offset: Offset(0, _isHovered ? 6 : 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All Crops',
                style: GoogleFonts.mukta(
                  color: Colors.white,
                  fontSize: widget.isMobile ? 13.5 : 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSlide(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                offset: _isHovered ? const Offset(0.18, 0) : Offset.zero,
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedCropCircleCard extends StatefulWidget {
  final String label;
  final String imageUrl;
  final double circleSize;
  final VoidCallback onTap;

  const _AnimatedCropCircleCard({
    required this.label,
    required this.imageUrl,
    required this.circleSize,
    required this.onTap,
  });

  @override
  State<_AnimatedCropCircleCard> createState() =>
      _AnimatedCropCircleCardState();
}

class _AnimatedCropCircleCardState extends State<_AnimatedCropCircleCard> {
  static const Color _brandRed = Color(0xFFC81E1E);
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.imageUrl.trim().isNotEmpty;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: SizedBox(
            width: widget.circleSize + 12,
            height: widget.circleSize + 26,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                // Hover Red Top Arc (matches Figma hover state)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: _isHovered ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, _) {
                    if (t <= 0.01) return const SizedBox.shrink();
                    return Positioned(
                      top: -6,
                      child: SizedBox(
                        width: widget.circleSize + 12,
                        height: widget.circleSize + 12,
                        child: CustomPaint(
                          painter: _HoverTopArcPainter(
                            progress: t,
                            color: _brandRed,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Main Circular Crop Photo
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: widget.circleSize,
                  height: widget.circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEFF6EA),
                    border: Border.all(
                      color: Colors.white,
                      width: 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: _isHovered ? 0.14 : 0.08),
                        blurRadius: _isHovered ? 20 : 12,
                        offset: Offset(0, _isHovered ? 8 : 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? AppProductImage(
                            imageUrl: widget.imageUrl,
                            width: widget.circleSize,
                            height: widget.circleSize,
                            fit: BoxFit.cover,
                            fallbackIcon: Icons.eco_rounded,
                            fallbackIconSize: 38,
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFE7F5DF), Color(0xFFD2EBC4)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.grass_rounded,
                                size: widget.circleSize * 0.42,
                                color: const Color(0xFF3F6212),
                              ),
                            ),
                          ),
                  ),
                ),

                // Overlapping White Pill with Crop Name + Red Arrow Circle
                Positioned(
                  bottom: 0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _isHovered
                            ? _brandRed.withValues(alpha: 0.25)
                            : const Color(0xFFF1ECE3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: _isHovered ? 0.12 : 0.07),
                          blurRadius: _isHovered ? 12 : 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: widget.circleSize - 16,
                          ),
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              height: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedSlide(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          offset:
                              _isHovered ? const Offset(0.15, 0) : Offset.zero,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: _brandRed,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: Colors.white,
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
        ),
      ),
    );
  }
}

class _HoverTopArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _HoverTopArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    const fullSweep = math.pi * 0.62;
    final currentSweep = fullSweep * progress;
    final startAngle = -math.pi / 2 - (currentSweep / 2);
    canvas.drawArc(rect, startAngle, currentSweep, false, paint);
  }

  @override
  bool shouldRepaint(covariant _HoverTopArcPainter old) =>
      old.progress != progress || old.color != color;
}

class _GreenUnderlinePainter extends CustomPainter {
  final Color color;
  const _GreenUnderlinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF84CC16), Color(0xFF16A34A)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.08,
        size.width,
        size.height * 0.48,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GreenUnderlinePainter old) => old.color != color;
}

void _drawBotanicalLeaf(
  Canvas canvas, {
  required Offset base,
  required double angle,
  required double length,
  required double width,
}) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.rotate(angle);

  final leafPath = Path()
    ..moveTo(0, 0)
    ..cubicTo(
      length * 0.25,
      -width * 0.72,
      length * 0.72,
      -width * 0.55,
      length,
      0,
    )
    ..cubicTo(
      length * 0.72,
      width * 0.55,
      length * 0.25,
      width * 0.72,
      0,
      0,
    );

  // Soft shadow
  canvas.drawShadow(leafPath, Colors.black.withValues(alpha: 0.25), 2.5, false);

  // Rich two-tone botanical gradient fill
  final fill = Paint()
    ..shader = const LinearGradient(
      colors: [Color(0xFF84CC16), Color(0xFF4D7C0F), Color(0xFF15803D)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(Rect.fromLTWH(0, -width * 0.6, length, width * 1.2));
  canvas.drawPath(leafPath, fill);

  // Crisp organic edge
  final edge = Paint()
    ..color = const Color(0xFF1E4620).withValues(alpha: 0.7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(leafPath, edge);

  // Midrib + delicate side veins
  final vein = Paint()
    ..color = const Color(0xFFECFCCB).withValues(alpha: 0.78)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(Offset(length * 0.06, 0), Offset(length * 0.88, 0), vein);
  canvas.drawLine(
    Offset(length * 0.34, 0),
    Offset(length * 0.52, -width * 0.26),
    vein..strokeWidth = 0.75,
  );
  canvas.drawLine(
    Offset(length * 0.48, 0),
    Offset(length * 0.65, width * 0.24),
    vein,
  );

  canvas.restore();
}

class _HeaderLeavesPainter extends CustomPainter {
  final Color color;
  const _HeaderLeavesPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBotanicalLeaf(
      canvas,
      base: Offset(2, size.height - 2),
      angle: -0.78,
      length: 20,
      width: 11,
    );
    _drawBotanicalLeaf(
      canvas,
      base: Offset(5, size.height - 1),
      angle: -0.22,
      length: 24,
      width: 13,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderLeavesPainter old) => old.color != color;
}

class _CropVinePainter extends CustomPainter {
  final int count;
  final double circleSize;
  final List<double> offsets;
  final Color stemColor;
  final Color leafColor;
  final double sway;

  const _CropVinePainter({
    required this.count,
    required this.circleSize,
    required this.offsets,
    required this.stemColor,
    required this.leafColor,
    this.sway = 0.0,
  });

  void _drawLeafCluster(Canvas canvas, Offset pos, double tilt, {bool mirror = false}) {
    final dir = mirror ? -1.0 : 1.0;
    _drawBotanicalLeaf(
      canvas,
      base: pos,
      angle: tilt - 0.85 * dir + sway,
      length: 23,
      width: 12.5,
    );
    _drawBotanicalLeaf(
      canvas,
      base: pos,
      angle: tilt + 0.32 * dir - sway * 0.8,
      length: 18,
      width: 10,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (count < 2) return;
    final stemPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          stemColor.withValues(alpha: 0.75),
          const Color(0xFF65A30D),
          stemColor.withValues(alpha: 0.75),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final tendrilPaint = Paint()
      ..color = leafColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    final cardW = circleSize + 12;
    final usableSpan = (size.width - cardW).clamp(1.0, size.width);
    final step = usableSpan / (count - 1);
    final startX = cardW / 2;

    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final cx = startX + i * step;
      final cy = offsets[i % offsets.length] + circleSize * 0.64;
      points.add(Offset(cx, cy));
    }

    final path = Path();
    final leftTail = Offset(
      (points.first.dx - circleSize * 0.72).clamp(4.0, size.width),
      points.first.dy + 14,
    );
    path.moveTo(leftTail.dx, leftTail.dy);
    path.quadraticBezierTo(
      (leftTail.dx + points.first.dx) / 2,
      leftTail.dy + 20,
      points.first.dx,
      points.first.dy,
    );

    final leafSpots = <(Offset, double, bool)>[];
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final midX = (p1.dx + p2.dx) / 2;
      final dipY = math.max(p1.dy, p2.dy) + 26;
      path.quadraticBezierTo(midX, dipY, p2.dx, p2.dy);
      final curveMidY = 0.25 * p1.dy + 0.5 * dipY + 0.25 * p2.dy;
      leafSpots.add((Offset(midX, curveMidY), i.isEven ? -0.35 : 0.25, i.isOdd));

      // Delicate curly tendril accent on alternating dips
      final tendril = Path()
        ..moveTo(midX, curveMidY)
        ..cubicTo(
          midX - 6,
          curveMidY + 12,
          midX + 10,
          curveMidY + 18,
          midX + 4,
          curveMidY + 8,
        );
      canvas.drawPath(tendril, tendrilPaint);
    }

    final rightTail = Offset(
      (points.last.dx + circleSize * 0.72).clamp(0.0, size.width - 4),
      points.last.dy + 12,
    );
    path.quadraticBezierTo(
      (points.last.dx + rightTail.dx) / 2,
      rightTail.dy + 18,
      rightTail.dx,
      rightTail.dy,
    );

    canvas.drawPath(path, stemPaint);

    // Draw lush leaf clusters on top of stem
    _drawLeafCluster(canvas, Offset(leftTail.dx + 4, leftTail.dy - 1), -2.45);
    for (final (pos, tilt, mirror) in leafSpots) {
      _drawLeafCluster(canvas, pos, tilt, mirror: mirror);
    }
    _drawLeafCluster(canvas, Offset(rightTail.dx - 4, rightTail.dy - 1), -0.45);
  }

  @override
  bool shouldRepaint(covariant _CropVinePainter old) =>
      old.count != count || old.circleSize != circleSize || old.sway != sway;
}
