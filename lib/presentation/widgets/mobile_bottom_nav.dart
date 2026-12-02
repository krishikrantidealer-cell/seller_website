import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/auth_state.dart';
import '../../data/models/cart_state.dart';
import '../../data/models/wishlist_state.dart';

/// Fixed mobile bottom navigation bar with 4 tabs:
/// 0: Home, 1: Cart, 2: Wishlist, 3: Profile.
class MobileBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  const MobileBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        CartController.instance,
        WishlistController.instance,
        AuthController.instance,
      ]),
      builder: (context, _) {
        final cartCount = CartController.instance.totalCount;
        final wishlistCount = WishlistController.instance.totalCount;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 60,
              child: Row(
                children: [
                  _NavTabItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    isSelected: currentIndex == 0,
                    onTap: () => onSelectTab(0),
                  ),
                  _NavTabItem(
                    icon: Icons.shopping_cart_outlined,
                    activeIcon: Icons.shopping_cart_rounded,
                    label: 'Cart',
                    badgeCount: cartCount,
                    isSelected: currentIndex == 1,
                    onTap: () => onSelectTab(1),
                  ),
                  _NavTabItem(
                    icon: Icons.favorite_border_rounded,
                    activeIcon: Icons.favorite_rounded,
                    label: 'Wishlist',
                    badgeCount: wishlistCount,
                    isSelected: currentIndex == 2,
                    onTap: () => onSelectTab(2),
                  ),
                  _NavTabItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profile',
                    isSelected: currentIndex == 3,
                    onTap: () => onSelectTab(3),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
    required this.isSelected,
    required this.onTap,
  });

  static const Color _brandRed = Color(0xFFC81E1E);

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? _brandRed : const Color(0xFF64748B);
    final iconWidget = Icon(
      isSelected ? activeIcon : icon,
      size: 22,
      color: color,
    );

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            badgeCount > 0
                ? Badge(
                    label: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: GoogleFonts.mukta(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: _brandRed,
                    child: iconWidget,
                  )
                : iconWidget,
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.mukta(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
