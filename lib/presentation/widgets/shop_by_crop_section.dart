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
    with SingleTickerProviderStateMixin {
  static const Color _brandRed = Color(0xFFC81E1E);
  static const Color _leafGreen = Color(0xFF4D7C0F);
  static const Color _accentGreen = Color(0xFF65A30D);
  static const String _gcsBase =
      'https://storage.googleapis.com/sellerhub-prod-media-us/shop-by-crop';
  static const String _farmHorizonUrl = '$_gcsBase/farm-horizon.jpg';

  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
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

          // Foreground Content: Centered maxWidth 1180 over the background
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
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
                      right: -24,
                      top: -10,
                      width: 26,
                      height: 22,
                      child: CustomPaint(
                        painter: _HeaderLeavesPainter(color: _accentGreen),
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

              // Desktop: 6 staggered circles with organic vine & leaves behind them
              final double stageW = constraints.maxWidth.clamp(860.0, 1140.0);
              final double circleSize =
                  ((stageW - 90) / 6).clamp(124.0, 162.0);
              const offsets = <double>[0.0, 28.0, 0.0, 28.0, 4.0, 12.0];

              return Center(
                child: SizedBox(
                  width: stageW,
                  height: circleSize + 62,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Connecting green vine & leaves behind circles
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CropVinePainter(
                            count: crops.length,
                            circleSize: circleSize,
                            offsets: offsets,
                            stemColor: _leafGreen,
                            leafColor: _accentGreen,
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
            width: widget.circleSize + 24,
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
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.15,
        size.width,
        size.height * 0.45,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GreenUnderlinePainter old) => old.color != color;
}

class _HeaderLeavesPainter extends CustomPainter {
  final Color color;
  const _HeaderLeavesPainter({required this.color});

  void _drawLeaf(Canvas canvas, Offset base, double angle, double len, Paint fill, Paint stroke) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.45, -len * 0.45, len, 0)
      ..quadraticBezierTo(len * 0.45, len * 0.45, 0, 0);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    canvas.drawLine(Offset.zero, Offset(len * 0.85, 0), stroke);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color.withValues(alpha: 0.75);
    final stroke = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    _drawLeaf(canvas, Offset(2, size.height - 2), -0.65, 16, fill, stroke);
    _drawLeaf(canvas, Offset(4, size.height - 2), -0.15, 19, fill, stroke);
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

  const _CropVinePainter({
    required this.count,
    required this.circleSize,
    required this.offsets,
    required this.stemColor,
    required this.leafColor,
  });

  void _drawLeafPair(Canvas canvas, Offset pos, double tilt) {
    final fill = Paint()..color = leafColor.withValues(alpha: 0.85);
    final outline = Paint()
      ..color = const Color(0xFF365314)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    void leaf(double angle, double len) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.45, -len * 0.42, len, 0)
        ..quadraticBezierTo(len * 0.45, len * 0.42, 0, 0);
      canvas.drawPath(p, fill);
      canvas.drawPath(p, outline);
      canvas.drawLine(Offset.zero, Offset(len * 0.8, 0), outline);
      canvas.restore();
    }

    leaf(tilt - 0.85, 15);
    leaf(tilt + 0.35, 13);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (count < 2) return;
    final stemPaint = Paint()
      ..color = stemColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final step = size.width / (count + 0.4);
    final startX = (size.width - step * (count - 1)) / 2;

    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final cx = startX + i * step;
      final cy = offsets[i % offsets.length] + circleSize * 0.62;
      points.add(Offset(cx, cy));
    }

    final path = Path();
    final leftTail = Offset((points.first.dx - circleSize * 0.72).clamp(6.0, size.width), points.first.dy + 12);
    path.moveTo(leftTail.dx, leftTail.dy);
    path.quadraticBezierTo(
      (leftTail.dx + points.first.dx) / 2,
      leftTail.dy + 18,
      points.first.dx,
      points.first.dy,
    );

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final midX = (p1.dx + p2.dx) / 2;
      final dipY = math.max(p1.dy, p2.dy) + 18;
      path.quadraticBezierTo(midX, dipY, p2.dx, p2.dy);
      _drawLeafPair(canvas, Offset(midX, dipY - 8), i.isEven ? -0.3 : 0.2);
    }

    final rightTail = Offset(
      (points.last.dx + circleSize * 0.72).clamp(0.0, size.width - 6),
      points.last.dy + 10,
    );
    path.quadraticBezierTo(
      (points.last.dx + rightTail.dx) / 2,
      rightTail.dy + 16,
      rightTail.dx,
      rightTail.dy,
    );

    canvas.drawPath(path, stemPaint);
    _drawLeafPair(canvas, Offset(leftTail.dx + 6, leftTail.dy - 2), -2.4);
    _drawLeafPair(canvas, Offset(rightTail.dx - 6, rightTail.dy - 2), -0.5);
  }

  @override
  bool shouldRepaint(covariant _CropVinePainter old) =>
      old.count != count || old.circleSize != circleSize;
}
