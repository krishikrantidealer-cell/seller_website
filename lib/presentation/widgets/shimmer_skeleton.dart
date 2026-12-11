import 'package:flutter/material.dart';

/// Shared single-controller scope so dozens of [ShimmerBox] widgets animate
/// in lockstep with a single 60fps Ticker instead of spawning 40+ controllers.
class ShimmerScope extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerScope({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1350),
  });

  static Animation<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ShimmerScopeInherited>()
        ?.animation;
  }

  @override
  State<ShimmerScope> createState() => _ShimmerScopeState();
}

class _ShimmerScopeState extends State<ShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: _ShimmerScopeInherited(
        animation: _controller,
        child: widget.child,
      ),
    );
  }
}

class _ShimmerScopeInherited extends InheritedWidget {
  final Animation<double> animation;

  const _ShimmerScopeInherited({
    required this.animation,
    required super.child,
  });

  @override
  bool updateShouldNotify(covariant _ShimmerScopeInherited oldWidget) =>
      oldWidget.animation != animation;
}

/// Smooth animated shimmer placeholder used across loading states on the
/// storefront (hero banners, product cards, brand strip, and category bento).
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final Color baseColor;
  final Color highlightColor;

  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.baseColor = const Color(0xFFF1ECE4),
    this.highlightColor = const Color(0xFFFFFCF7),
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _localController;

  Animation<double> _resolveAnimation(BuildContext context) {
    final shared = ShimmerScope.maybeOf(context);
    if (shared != null) return shared;
    _localController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
    return _localController!;
  }

  @override
  void dispose() {
    _localController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = _resolveAnimation(context);
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        final t = anim.value;
        final beginX = -1.5 + (t * 3.0);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: const [0.15, 0.5, 0.85],
              begin: Alignment(beginX, -0.2),
              end: Alignment(beginX + 1.2, 0.2),
            ),
          ),
        );
      },
    );
  }
}

/// Reusable shimmer product grid for search, category, and sub-collection views.
class ProductGridSkeleton extends StatelessWidget {
  final int crossAxisCount;
  final double mainAxisExtent;
  final double? childAspectRatio;
  final int itemCount;
  final double spacing;

  const ProductGridSkeleton({
    super.key,
    required this.crossAxisCount,
    this.mainAxisExtent = 340,
    this.childAspectRatio,
    this.itemCount = 8,
    this.spacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: childAspectRatio ?? 1.0,
          mainAxisExtent: childAspectRatio != null ? null : mainAxisExtent,
        ),
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAE6DF)),
          ),
          padding: const EdgeInsets.all(10),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ShimmerBox(borderRadius: 10)),
              SizedBox(height: 10),
              ShimmerBox(width: 72, height: 10, borderRadius: 5),
              SizedBox(height: 6),
              ShimmerBox(height: 14, borderRadius: 6),
              SizedBox(height: 6),
              ShimmerBox(width: 96, height: 16, borderRadius: 6),
              SizedBox(height: 10),
              ShimmerBox(height: 32, borderRadius: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-page storefront loading skeleton shown while catalog & categories load.
class HomeLoadingSkeleton extends StatelessWidget {
  final bool isMobile;

  const HomeLoadingSkeleton({
    super.key,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final cardCount = isMobile ? 2 : 5;
    return ShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        // Section Header Skeleton
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(
                  width: isMobile ? 90 : 120,
                  height: 12,
                  borderRadius: 6,
                ),
                const SizedBox(height: 8),
                ShimmerBox(
                  width: isMobile ? 190 : 280,
                  height: isMobile ? 22 : 28,
                  borderRadius: 8,
                ),
              ],
            ),
            ShimmerBox(
              width: isMobile ? 76 : 108,
              height: isMobile ? 30 : 36,
              borderRadius: 20,
            ),
          ],
        ),
        SizedBox(height: isMobile ? 14 : 20),

        // Product Cards Row Skeleton
        Row(
          children: [
            for (int i = 0; i < cardCount; i++) ...[
              if (i > 0) SizedBox(width: isMobile ? 10 : 14),
              Expanded(
                child: _ProductCardSkeleton(isCompact: isMobile),
              ),
            ],
          ],
        ),
        SizedBox(height: isMobile ? 26 : 40),

        // Category Bento Skeleton
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ShimmerBox(
              width: isMobile ? 160 : 240,
              height: isMobile ? 22 : 28,
              borderRadius: 8,
            ),
            ShimmerBox(
              width: isMobile ? 76 : 112,
              height: isMobile ? 30 : 36,
              borderRadius: 20,
            ),
          ],
        ),
        SizedBox(height: isMobile ? 14 : 20),
        if (isMobile)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: List.generate(
              4,
              (_) => const ShimmerBox(borderRadius: 16),
            ),
          )
        else
          SizedBox(
            height: 280,
            child: Row(
              children: const [
                Expanded(flex: 4, child: ShimmerBox(borderRadius: 18)),
                SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      Expanded(child: ShimmerBox(borderRadius: 16)),
                      SizedBox(height: 16),
                      Expanded(child: ShimmerBox(borderRadius: 16)),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      Expanded(child: ShimmerBox(borderRadius: 16)),
                      SizedBox(height: 16),
                      Expanded(child: ShimmerBox(borderRadius: 16)),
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
}

class _ProductCardSkeleton extends StatelessWidget {
  final bool isCompact;

  const _ProductCardSkeleton({required this.isCompact});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 8 : 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE6DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(
            height: isCompact ? 130 : 175,
            borderRadius: 14,
            baseColor: const Color(0xFFFDF0EE),
            highlightColor: const Color(0xFFFFFAFA),
          ),
          const SizedBox(height: 10),
          const ShimmerBox(width: 80, height: 10, borderRadius: 4),
          const SizedBox(height: 6),
          const ShimmerBox(height: 14, borderRadius: 5),
          const SizedBox(height: 8),
          const ShimmerBox(width: 110, height: 16, borderRadius: 5),
          const SizedBox(height: 10),
          const ShimmerBox(height: 36, borderRadius: 8),
          const SizedBox(height: 8),
          Row(
            children: const [
              Expanded(child: ShimmerBox(height: 34, borderRadius: 8)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 34, borderRadius: 8)),
            ],
          ),
        ],
      ),
    );
  }
}
