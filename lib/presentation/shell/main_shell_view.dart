import 'package:flutter/material.dart';
import '../../data/models/auth_state.dart';
import '../cart/cart_view.dart';
import '../home/home_view.dart';
import '../profile/farmer_profile_view.dart';
import '../widgets/auth_modal.dart';
import '../widgets/mobile_bottom_nav.dart';
import '../wishlist/wishlist_view.dart';

/// Controls the active mobile bottom-navigation tab from anywhere in the app.
class MainShellController extends ChangeNotifier {
  static final MainShellController instance = MainShellController._internal();
  MainShellController._internal();

  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  void selectTab(int index) {
    final clamped = index.clamp(0, 3);
    if (_currentIndex == clamped) return;
    _currentIndex = clamped;
    notifyListeners();
  }
}

/// Root shell that keeps a single fixed [MobileBottomNavBar] on mobile while
/// switching only the screen body via [IndexedStack] (preserving Home scroll state).
/// On desktop (>= 768px), renders [HomeView] directly without a bottom bar.
class MainShellView extends StatefulWidget {
  const MainShellView({super.key});

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  bool _pendingProfileAfterLogin = false;

  @override
  void initState() {
    super.initState();
    MainShellController.instance.addListener(_onTabChanged);
    AuthController.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    MainShellController.instance.removeListener(_onTabChanged);
    AuthController.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  void _onAuthChanged() {
    if (AuthController.instance.isLoggedIn && _pendingProfileAfterLogin) {
      _pendingProfileAfterLogin = false;
      MainShellController.instance.selectTab(3);
      return;
    }
    // If user logs out while on Profile tab, return cleanly to Home tab.
    if (!AuthController.instance.isLoggedIn &&
        MainShellController.instance.currentIndex == 3) {
      MainShellController.instance.selectTab(0);
    } else if (mounted) {
      setState(() {});
    }
  }

  void _handleSelectTab(int index) {
    if (index == 3 && !AuthController.instance.isLoggedIn) {
      _pendingProfileAfterLogin = true;
      showAuthModal(context);
      return;
    }
    _pendingProfileAfterLogin = false;
    MainShellController.instance.selectTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 768;
    if (isDesktop) {
      return const HomeView();
    }

    final currentIndex = MainShellController.instance.currentIndex;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: const [
          HomeView(embeddedInShell: true),
          CartView(embeddedInShell: true),
          WishlistView(embeddedInShell: true),
          FarmerProfileView(embeddedInShell: true),
        ],
      ),
      bottomNavigationBar: MobileBottomNavBar(
        currentIndex: currentIndex,
        onSelectTab: _handleSelectTab,
      ),
    );
  }
}
