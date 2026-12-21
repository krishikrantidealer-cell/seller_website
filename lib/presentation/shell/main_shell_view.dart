import 'package:flutter/material.dart';
import '../../core/di/injection_container.dart';
import '../../core/utils/web_url_helper.dart';
import '../../data/models/auth_state.dart';
import '../../data/services/product_api_service.dart';
import '../be_a_partner/be_a_partner_view.dart';
import '../cart/cart_view.dart';
import '../category/category_detail_view.dart';
import '../home/home_view.dart';
import '../legal/policy_page_view.dart';
import '../orders/my_orders_view.dart';
import '../product_detail/product_detail_view.dart';
import '../profile/farmer_profile_view.dart';
import '../search/search_results_view.dart';
import '../sell_with_us/sell_with_us_view.dart';
import '../technical/technical_search_view.dart';
import '../widgets/auth_modal.dart';
import '../widgets/mobile_bottom_nav.dart';
import '../widgets/shimmer_skeleton.dart';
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
  bool _initialDeepLinkHandled = false;
  bool _resolvingInitialDeepLink = false;

  @override
  void initState() {
    super.initState();
    final initialPath = WebUrlHelper.initialRoutePath;
    _resolvingInitialDeepLink = initialPath != '/' &&
        initialPath != '/cart' &&
        initialPath != '/wishlist' &&
        initialPath != '/profile' &&
        !WebUrlHelper.hasFastrrRedirect;
    MainShellController.instance.addListener(_onTabChanged);
    AuthController.instance.addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialUrlAndRedirect();
    });
  }

  Future<void> _handleInitialUrlAndRedirect() async {
    if (_initialDeepLinkHandled || !mounted) return;
    _initialDeepLinkHandled = true;
    try {

    final hadFastrrRedirect = WebUrlHelper.hasFastrrRedirect;
    final isFastrrSuccess = WebUrlHelper.isFastrrSuccess;
    final initialPath = WebUrlHelper.initialRoutePath;

    if (hadFastrrRedirect) {
      WebUrlHelper.clearQueryParams();
      if (isFastrrSuccess && AuthController.instance.isLoggedIn && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyOrdersView()),
        );
      }
      return;
    }

    if (initialPath.startsWith('/product/')) {
      final rawSeg = Uri.decodeComponent(initialPath.substring('/product/'.length).split('?').first.trim());
      final hexMatch = RegExp(r'([a-fA-F0-9]{24})$').firstMatch(rawSeg);
      final productId = hexMatch != null ? hexMatch.group(1)! : rawSeg;
      if (productId.isNotEmpty) {
        try {
          final inMemory = ProductController.instance.products
              .where((p) => p.id == productId || (p.seo?.urlHandle ?? '') == productId.toLowerCase())
              .firstOrNull;
          final product = inMemory ??
              await InjectionContainer.instance.productRepository.getProductById(productId);
          if (mounted) {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (_, _, _) => ProductDetailView(product: product),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: const Duration(milliseconds: 200),
              ),
            );
            WidgetsBinding.instance.addPostFrameCallback((_) {
              WebUrlHelper.dismissLoadingShell();
            });
          } else {
            WebUrlHelper.dismissLoadingShell();
          }
        } catch (_) {
          WebUrlHelper.setBaseRoute('/');
          WebUrlHelper.dismissLoadingShell();
        }
      } else {
        WebUrlHelper.dismissLoadingShell();
      }
      return;
    }

    if (initialPath.startsWith('/orders/')) {
      final orderId = Uri.decodeComponent(initialPath.substring('/orders/'.length).split('?').first.trim());
      if (orderId.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MyOrdersView(initialOrderId: orderId)),
        );
      }
      WebUrlHelper.dismissLoadingShell();
      return;
    }

    if (initialPath.startsWith('/search/')) {
      final query = Uri.decodeComponent(initialPath.substring('/search/'.length).split('?').first.trim());
      if (query.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SearchResultsView(initialQuery: query)),
        );
      }
      return;
    }

    if (initialPath.startsWith('/category/')) {
      final rawSegments = initialPath
          .substring('/category/'.length)
          .split('?')
          .first
          .split('/')
          .where((s) => s.trim().isNotEmpty)
          .toList();
      final catId = rawSegments.isNotEmpty ? Uri.decodeComponent(rawSegments[0].trim()) : '';
      final subId = rawSegments.length > 1 ? Uri.decodeComponent(rawSegments[1].trim()) : null;
      if (catId.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryDetailView(
              initialCategoryId: catId,
              initialSubcategory: subId,
            ),
          ),
        );
      }
      return;
    }

    if (initialPath.startsWith('/collections/') || initialPath.startsWith('/collection/')) {
      final prefix = initialPath.startsWith('/collections/') ? '/collections/' : '/collection/';
      final slug = Uri.decodeComponent(
        initialPath.substring(prefix.length).split('?').first.split('/').first.trim(),
      );
      if (slug.isNotEmpty && mounted) {
        final targetId = slug.toLowerCase() == 'all' ? 'all' : slug;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryDetailView(initialCategoryId: targetId),
          ),
        );
      }
      return;
    }

    if (initialPath == '/best-sellers' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CategoryDetailView(isBestSellersOnly: true)),
      );
      return;
    }

    if (initialPath.startsWith('/technical/') && mounted) {
      final techName = Uri.decodeComponent(initialPath.substring('/technical/'.length).split('?').first.trim());
      if (techName.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryDetailView(
              initialCategoryId: 'all',
              initialTechnicalName: techName,
            ),
          ),
        );
        return;
      }
    }

    if (initialPath == '/technical' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TechnicalSearchView()),
      );
      return;
    }

    if (initialPath == '/orders' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyOrdersView()),
      );
      return;
    }

    final isDesktop = MediaQuery.sizeOf(context).width >= 768;
    if (initialPath == '/cart' && mounted) {
      if (isDesktop) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const CartView()));
      } else {
        MainShellController.instance.selectTab(1);
      }
      return;
    }

    if (initialPath == '/wishlist' && mounted) {
      if (isDesktop) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistView()));
      } else {
        MainShellController.instance.selectTab(2);
      }
      return;
    }

    if (initialPath == '/sell-with-us' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SellWithUsView()),
      );
      return;
    }

    if (initialPath == '/be-a-partner' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BeAPartnerView()),
      );
      return;
    }

    if (initialPath == '/privacy-policy' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PolicyPageView(policyType: PolicyType.privacyPolicy),
        ),
      );
      return;
    }

    if (initialPath == '/terms-and-conditions' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PolicyPageView(policyType: PolicyType.termsAndConditions),
        ),
      );
      return;
    }

    if (initialPath == '/shipping-policy' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PolicyPageView(policyType: PolicyType.shippingPolicy),
        ),
      );
      return;
    }

    if (initialPath == '/return-and-exchange-policy' && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PolicyPageView(policyType: PolicyType.returnAndExchangePolicy),
        ),
      );
      return;
    }

    if (initialPath == '/profile' && mounted) {
      if (AuthController.instance.isLoggedIn) {
        if (isDesktop) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmerProfileView()));
        } else {
          MainShellController.instance.selectTab(3);
        }
      } else {
        WebUrlHelper.setBaseRoute('/');
      }
    }
    } finally {
      if (mounted && _resolvingInitialDeepLink) {
        setState(() => _resolvingInitialDeepLink = false);
      }
    }
  }

  @override
  void dispose() {
    MainShellController.instance.removeListener(_onTabChanged);
    AuthController.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    const tabRoutes = ['/', '/cart', '/wishlist', '/profile'];
    final idx = MainShellController.instance.currentIndex.clamp(0, 3);
    WebUrlHelper.setBaseRoute(tabRoutes[idx]);
    setState(() {});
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
    if (_resolvingInitialDeepLink) {
      final isMobile = MediaQuery.sizeOf(context).width < 650;
      return Scaffold(
        backgroundColor: const Color(0xFFFDFBF7),
        body: HomeLoadingSkeleton(isMobile: isMobile),
      );
    }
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
