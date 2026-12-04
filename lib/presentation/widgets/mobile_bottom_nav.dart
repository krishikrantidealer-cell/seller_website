import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/language_controller.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/wishlist_state.dart';

/// Fixed animated mobile bottom navigation bar with 4 tabs:
/// 0: Home, 1: Cart, 2: Wishlist, 3: Profile.
class MobileBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  const MobileBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
  });

  static const Color _brandRed = Color(0xFFC81E1E);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        CartController.instance,
        WishlistController.instance,
        AuthController.instance,
        LanguageController.instance,
      ]),
      builder: (context, _) {
        final cartCount = CartController.instance.totalCount;
        final wishlistCount = WishlistController.instance.totalCount;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(
                color: Colors.grey.withValues(alpha: 0.14),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 62,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: _SnakeIndicator(
                      selectedIndex: currentIndex,
                      itemCount: 4,
                      color: _brandRed,
                    ),
                  ),
                  Row(
                    children: [
                      _buildTabItem(
                        index: 0,
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: LanguageController.instance.tr('nav_home'),
                      ),
                      _buildTabItem(
                        index: 1,
                        icon: Icons.shopping_cart_outlined,
                        activeIcon: Icons.shopping_cart_rounded,
                        label: LanguageController.instance.tr('cart'),
                        badgeCount: cartCount,
                      ),
                      _buildTabItem(
                        index: 2,
                        icon: Icons.favorite_border_rounded,
                        activeIcon: Icons.favorite_rounded,
                        label: LanguageController.instance.tr('wishlist'),
                        badgeCount: wishlistCount,
                      ),
                      _buildTabItem(
                        index: 3,
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: LanguageController.instance.tr('account'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = currentIndex == index;
    final color = isSelected ? _brandRed : const Color(0xFF64748B);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (currentIndex != index) {
            HapticFeedback.selectionClick();
          }
          onSelectTab(index);
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _AnimatedTabIcon(
              index: index,
              isSelected: isSelected,
              color: color,
              icon: icon,
              activeIcon: activeIcon,
              badgeCount: badgeCount,
              badgeColor: _brandRed,
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              style: GoogleFonts.mukta(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                height: 1.1,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedTabIcon extends StatefulWidget {
  final int index;
  final bool isSelected;
  final Color color;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
  final Color badgeColor;

  const _AnimatedTabIcon({
    required this.index,
    required this.isSelected,
    required this.color,
    required this.icon,
    required this.activeIcon,
    required this.badgeCount,
    required this.badgeColor,
  });

  @override
  State<_AnimatedTabIcon> createState() => _AnimatedTabIconState();
}

class _AnimatedTabIconState extends State<_AnimatedTabIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    if (widget.isSelected) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(_AnimatedTabIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _controller.forward(from: 0.0);
    } else if (!widget.isSelected && oldWidget.isSelected) {
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        double scaleX = 1.0;
        double scaleY = 1.0;
        double rotation = 0.0;
        double translateY = 0.0;

        switch (widget.index) {
          case 0: // Home: Jump + Squash & Stretch
            translateY = -math.sin(t * math.pi) * 4.5;
            scaleX = 1.0 + (math.sin(t * math.pi * 2) * 0.14);
            scaleY = 1.0 - (math.sin(t * math.pi * 2) * 0.09);
            rotation = math.sin(t * math.pi) * 0.08;
            break;
          case 1: // Cart: Tilt + Pop
            rotation = math.sin(t * math.pi) * 0.22;
            final s = 1.0 + (math.sin(t * math.pi) * 0.18);
            scaleX = s;
            scaleY = s;
            break;
          case 2: // Wishlist: Heartbeat Pulse + Sway
            rotation = math.sin(t * math.pi * 3) * 0.14 * (1 - t);
            final s = 1.0 + (math.sin(t * math.pi * 2).abs() * 0.18);
            scaleX = s;
            scaleY = s;
            break;
          case 3: // Profile: Sway & Pop
            final s = 1.0 + (math.sin(t * math.pi) * 0.18);
            scaleX = s;
            scaleY = s;
            rotation = math.sin(t * math.pi * 2) * 0.14;
            translateY = -math.sin(t * math.pi) * 3.5;
            break;
        }

        return Transform.translate(
          offset: Offset(0, translateY),
          child: Transform.rotate(
            angle: rotation,
            child: Transform.scale(
              scaleX: scaleX,
              scaleY: scaleY,
              child: child,
            ),
          ),
        );
      },
      child: _buildIconWithBadge(),
    );
  }

  Widget _buildIconWithBadge() {
    final iconWidget = Icon(
      widget.isSelected ? widget.activeIcon : widget.icon,
      size: 22,
      color: widget.color,
    );

    if (widget.badgeCount <= 0) {
      return iconWidget;
    }

    return Badge(
      label: Text(
        widget.badgeCount > 99 ? '99+' : '${widget.badgeCount}',
        style: GoogleFonts.mukta(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      backgroundColor: widget.badgeColor,
      child: iconWidget,
    );
  }
}

class _SnakeIndicator extends StatefulWidget {
  final int selectedIndex;
  final int itemCount;
  final Color color;

  const _SnakeIndicator({
    required this.selectedIndex,
    required this.itemCount,
    required this.color,
  });

  @override
  State<_SnakeIndicator> createState() => _SnakeIndicatorState();
}

class _SnakeIndicatorState extends State<_SnakeIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _prevIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _controller.value = 1.0;
    _prevIndex = widget.selectedIndex;
  }

  @override
  void didUpdateWidget(_SnakeIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _prevIndex = oldWidget.selectedIndex;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = constraints.maxWidth / widget.itemCount;

        return RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final isMovingRight = widget.selectedIndex > _prevIndex;

              final leadingT = Curves.easeOutCubic.transform(t);
              final trailingT = Curves.easeInCubic.transform(t);

              const baseWidth = 64.0;
              final prevCenter = _getCenter(_prevIndex, itemWidth);
              final destCenter = _getCenter(widget.selectedIndex, itemWidth);

              late final double leftEdge;
              late final double rightEdge;

              if (isMovingRight) {
                leftEdge =
                    (prevCenter - baseWidth / 2) +
                    (destCenter - prevCenter) * trailingT;
                rightEdge =
                    (prevCenter + baseWidth / 2) +
                    (destCenter - prevCenter) * leadingT;
              } else {
                leftEdge =
                    (prevCenter - baseWidth / 2) +
                    (destCenter - prevCenter) * leadingT;
                rightEdge =
                    (prevCenter + baseWidth / 2) +
                    (destCenter - prevCenter) * trailingT;
              }

              final currentCenter = (leftEdge + rightEdge) / 2;
              final currentWidth = rightEdge - leftEdge;

              final stretchT = math.sin(t * math.pi);
              final alpha = (0.11 - (stretchT * 0.05)).clamp(0.05, 0.11);

              return CustomPaint(
                painter: _SnakePainter(
                  center: currentCenter,
                  width: currentWidth,
                  alpha: alpha,
                  color: widget.color,
                ),
                size: Size(constraints.maxWidth, constraints.maxHeight),
              );
            },
          ),
        );
      },
    );
  }

  double _getCenter(int index, double itemWidth) {
    return (itemWidth * index) + (itemWidth / 2);
  }
}

class _SnakePainter extends CustomPainter {
  final double center;
  final double width;
  final double alpha;
  final Color color;

  _SnakePainter({
    required this.center,
    required this.width,
    required this.alpha,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center, size.height / 2),
        width: width,
        height: 48,
      ),
      const Radius.circular(24),
    );

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_SnakePainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.width != width ||
        oldDelegate.alpha != alpha ||
        oldDelegate.color != color;
  }
}
