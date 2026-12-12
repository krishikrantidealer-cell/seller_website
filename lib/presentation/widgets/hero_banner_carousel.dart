import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/di/injection_container.dart';
import '../../core/network/websocket_service.dart';
import '../../core/theme/app_colors.dart';
import '../category/category_detail_view.dart';
import '../product_detail/product_detail_view.dart';
import '../search/search_results_view.dart';
import 'app_product_image.dart';
import 'shimmer_skeleton.dart';

class HeroBannerCarousel extends StatefulWidget {
  static final RouteObserver<ModalRoute<void>> routeObserver =
      RouteObserver<ModalRoute<void>>();

  const HeroBannerCarousel({super.key});

  @override
  State<HeroBannerCarousel> createState() => _HeroBannerCarouselState();
}

class _HeroBannerCarouselState extends State<HeroBannerCarousel>
    with RouteAware, WidgetsBindingObserver {
  static const int _initialPage = 3000;
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _hasAlignedInitialPage = false;
  Timer? _autoAdvanceTimer;
  StreamSubscription<Map<String, dynamic>>? _bannerWsSub;

  final Map<String, VideoPlayerController> _videoControllers = {};
  final Map<String, bool> _videoMuted = {};
  final Set<String> _videoInitFailed = {};
  ScrollPosition? _scrollPosition;
  ModalRoute<void>? _subscribedRoute;
  bool _isRouteActive = true;
  bool _isVisibleInViewport = true;
  bool _isAppResumed = true;

  static const List<List<Color>> _fallbackGradients = [
    [Color(0xFFA61E22), Color(0xFF801417)],
    [Color(0xFFA61E22), Color(0xFF801417)],
    [Color(0xFFA61E22), Color(0xFFA61E22)],
  ];

  static const List<BannerData> _defaultBanners = [
    BannerData(
      title: 'EBS Essential BioCrop Nutrition & Protection',
      subtitle: 'Up to 40% OFF on Certified Bio-Fertilizers & Crop Care Essentials',
      tag: 'EBS SPECIAL OFFER',
      buttonText: 'Shop BioCrop Essentials',
      gradient: [Color(0xFFA61E22), Color(0xFF801417)],
      icon: Icons.agriculture_rounded,
    ),
    BannerData(
      title: 'Guaranteed Authentic Agricultural Inputs',
      subtitle: 'Direct from EBS Essential BioCrop Science Labs with Nationwide Delivery',
      tag: 'FAST & SECURE DISPATCH',
      buttonText: 'Explore Crop Nutrition',
      gradient: [Color(0xFFA61E22), Color(0xFF801417)],
      icon: Icons.verified_user_rounded,
    ),
    BannerData(
      title: 'Free Agronomy & Crop Advisory',
      subtitle: 'Personalized soil health, pest management, and dosage advice from science experts',
      tag: 'EXPERT CONSULTATION',
      buttonText: 'Consult Science Experts',
      gradient: [Color(0xFFA61E22), Color(0xFFA61E22)],
      icon: Icons.support_agent_rounded,
    ),
  ];

  static const String _bannerCacheKey = 'ebs_cached_hero_banners_v2';

  List<BannerData> _banners = _defaultBanners;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _initialPage);
    _currentIndex = _initialPage % _banners.length;

    _hydrateCachedBanners();
    _fetchBanners();
    _bannerWsSub = WebSocketService().bannerUpdates.listen((_) {
      _fetchBanners(cacheBust: true);
    });

    _scheduleAutoAdvance();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        HeroBannerCarousel.routeObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      HeroBannerCarousel.routeObserver.subscribe(this, route);
    }

    final newScrollPos = Scrollable.maybeOf(context)?.position;
    if (newScrollPos != _scrollPosition) {
      _scrollPosition?.removeListener(_onScrollChanged);
      _scrollPosition = newScrollPos;
      _scrollPosition?.addListener(_onScrollChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScrollChanged());
    }
  }

  @override
  void didPushNext() {
    _isRouteActive = false;
    _syncPlaybackState();
  }

  @override
  void didPopNext() {
    _isRouteActive = true;
    _syncPlaybackState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
    _syncPlaybackState();
  }

  void _onScrollChanged() {
    if (!mounted) return;
    try {
      final renderObj = context.findRenderObject();
      if (renderObj is! RenderBox || !renderObj.hasSize) return;
      final top = renderObj.localToGlobal(Offset.zero).dy;
      final height = renderObj.size.height;
      final bottom = top + height;
      final screenH = MediaQuery.of(context).size.height;
      final visibleTop = top.clamp(0.0, screenH);
      final visibleBottom = bottom.clamp(0.0, screenH);
      final visibleHeight = (visibleBottom - visibleTop).clamp(0.0, height);
      final nowVisible = height > 0 && (visibleHeight / height) >= 0.25;
      if (nowVisible != _isVisibleInViewport) {
        _isVisibleInViewport = nowVisible;
        _syncPlaybackState();
      }
    } catch (_) {}
  }

  bool get _canPlayActiveMedia =>
      mounted && _isRouteActive && _isVisibleInViewport && _isAppResumed;

  BannerData? get _currentBanner =>
      _banners.isEmpty ? null : _banners[_currentIndex % _banners.length];

  void _scheduleAutoAdvance({Duration? delay}) {
    _autoAdvanceTimer?.cancel();
    if (!_canPlayActiveMedia || _banners.length <= 1) return;
    final current = _currentBanner;
    if (delay != null) {
      _autoAdvanceTimer = Timer(delay, _advanceSlide);
      return;
    }
    if (current != null &&
        current.isVideo &&
        !_videoInitFailed.contains(current.imageUrl)) {
      _autoAdvanceTimer = Timer(const Duration(seconds: 30), _advanceSlide);
      return;
    }
    _autoAdvanceTimer = Timer(const Duration(seconds: 5), _advanceSlide);
  }

  void _advanceSlide() {
    if (!mounted || !_canPlayActiveMedia || _banners.length <= 1) return;
    if (_pageController.hasClients) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  VideoPlayerController _ensureVideoController(BannerData banner) {
    final url = banner.imageUrl;
    final existing = _videoControllers[url];
    if (existing != null) return existing;

    _videoMuted.putIfAbsent(url, () => banner.muted);
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _videoControllers[url] = controller;

    controller.initialize().then((_) async {
      if (!mounted || _videoControllers[url] != controller) return;
      await controller.setLooping(true);
      await controller.setVolume((_videoMuted[url] ?? true) ? 0.0 : 1.0);
      if (mounted) setState(() {});
      _syncPlaybackState();
    }).catchError((_) {
      _videoInitFailed.add(url);
      if (mounted) {
        setState(() {});
        _scheduleAutoAdvance(delay: const Duration(seconds: 5));
      }
    });

    return controller;
  }

  Future<void> _syncPlaybackState() async {
    final current = _currentBanner;
    for (final entry in _videoControllers.entries) {
      final url = entry.key;
      final ctrl = entry.value;
      if (!ctrl.value.isInitialized) continue;
      final shouldPlay =
          _canPlayActiveMedia && current != null && current.isVideo && current.imageUrl == url;
      if (shouldPlay) {
        if (!ctrl.value.isPlaying) {
          if (ctrl.value.duration > Duration.zero &&
              ctrl.value.position >= ctrl.value.duration - const Duration(milliseconds: 250)) {
            await ctrl.seekTo(Duration.zero);
          }
          try {
            await ctrl.setVolume((_videoMuted[url] ?? true) ? 0.0 : 1.0);
            await ctrl.play();
          } catch (_) {
            // Browser autoplay policy blocked unmuted playback: fall back to muted autoplay
            _videoMuted[url] = true;
            await ctrl.setVolume(0.0);
            try {
              await ctrl.play();
            } catch (_) {}
            if (mounted) setState(() {});
          }
        }
      } else {
        if (ctrl.value.isPlaying) {
          await ctrl.pause();
        }
      }
    }
    _scheduleAutoAdvance();
  }

  void _toggleMute(String url) {
    final ctrl = _videoControllers[url];
    final nextMuted = !(_videoMuted[url] ?? true);
    setState(() {
      _videoMuted[url] = nextMuted;
    });
    if (ctrl != null && ctrl.value.isInitialized) {
      ctrl.setVolume(nextMuted ? 0.0 : 1.0);
    }
  }

  Future<void> _hydrateCachedBanners() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_bannerCacheKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) return;
      final cached = _parseBanners(decoded);
      if (cached.isNotEmpty && mounted && _isLoading) {
        final alignedPage = (_initialPage ~/ cached.length) * cached.length;
        setState(() {
          _banners = cached;
          _isLoading = false;
          _currentIndex = 0;
          _hasAlignedInitialPage = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(alignedPage);
          }
          _syncPlaybackState();
        });
      }
    } catch (_) {}
  }

  List<BannerData> _parseBanners(List<dynamic> data) {
    final live = <BannerData>[];
    for (var i = 0; i < data.length; i++) {
      final raw = data[i];
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final url = (map['mediaUrl'] ?? map['imageUrl'] ?? '').toString();
      final rawType = (map['mediaType'] ?? '').toString().toUpperCase();
      final urlLower = url.toLowerCase();
      final isVideo = rawType == 'VIDEO' ||
          urlLower.contains('/videos/') ||
          urlLower.contains('.mp4') ||
          urlLower.contains('.webm') ||
          urlLower.contains('.mov');
      live.add(BannerData(
        title: (map['title'] ?? '').toString(),
        subtitle: (map['subtitle'] ?? '').toString(),
        tag: (map['tag'] ?? '').toString(),
        buttonText: (map['buttonText'] ?? '').toString(),
        ctaLink: (map['ctaLink'] ?? '').toString(),
        imageUrl: url,
        mediaType: isVideo ? 'VIDEO' : 'IMAGE',
        muted: map['muted'] != false,
        gradient: _fallbackGradients[i % _fallbackGradients.length],
        icon: Icons.agriculture_rounded,
      ));
    }
    return live;
  }

  Future<void> _fetchBanners({bool cacheBust = false}) async {
    try {
      final base = '${ApiEndpoints.baseUrl}${ApiEndpoints.banners}';
      final uri = cacheBust
          ? Uri.parse('$base?_t=${DateTime.now().millisecondsSinceEpoch}')
          : Uri.parse(base);
      final resp = await http
          .get(
            uri,
            headers: cacheBust ? const {'Cache-Control': 'no-cache'} : null,
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final decoded = jsonDecode(resp.body);
      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is! List) return;

      final live = _parseBanners(data);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_bannerCacheKey, jsonEncode(data));
      } catch (_) {}

      if (!mounted) return;
      final nextList = live.isNotEmpty ? live : _defaultBanners;
      if (!_hasAlignedInitialPage) {
        final alignedPage = (_initialPage ~/ nextList.length) * nextList.length;
        setState(() {
          _banners = nextList;
          _isLoading = false;
          _currentIndex = 0;
          _hasAlignedInitialPage = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(alignedPage);
          }
          _syncPlaybackState();
        });
      } else {
        setState(() {
          _banners = nextList;
          _isLoading = false;
          final page = _pageController.hasClients
              ? (_pageController.page?.round() ?? _initialPage)
              : _initialPage;
          _currentIndex = (page % nextList.length + nextList.length) % nextList.length;
        });
        _syncPlaybackState();
      }
    } catch (_) {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleBannerTap(BannerData banner) async {
    final link = banner.ctaLink.trim();
    if (link.isEmpty) return;
    if (link.startsWith('http://') || link.startsWith('https://')) {
      launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
      return;
    }

    final normalized = link.startsWith('#/') ? link.substring(1) : link;
    if (normalized == '/products' || normalized == '/all-products') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CategoryDetailView(initialCategoryId: 'all')),
      );
      return;
    }
    if (normalized == '/best-sellers') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CategoryDetailView(isBestSellersOnly: true)),
      );
      return;
    }
    if (normalized.startsWith('/category/')) {
      final rawSegments = normalized
          .substring('/category/'.length)
          .split('?')
          .first
          .split('/')
          .where((s) => s.trim().isNotEmpty)
          .toList();
      final catId = rawSegments.isNotEmpty ? Uri.decodeComponent(rawSegments[0].trim()) : '';
      final subId = rawSegments.length > 1 ? Uri.decodeComponent(rawSegments[1].trim()) : null;
      if (catId.isNotEmpty) {
        Navigator.of(context).push(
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
    if (normalized.startsWith('/product/')) {
      final rawSeg = Uri.decodeComponent(normalized.substring('/product/'.length).split('?').first.trim());
      final hexMatch = RegExp(r'([a-fA-F0-9]{24})$').firstMatch(rawSeg);
      final prodId = hexMatch != null ? hexMatch.group(1)! : rawSeg;
      if (prodId.isNotEmpty) {
        try {
          final product = await InjectionContainer.instance.productRepository.getProductById(prodId);
          if (mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProductDetailView(product: product)),
            );
          }
        } catch (_) {}
      }
      return;
    }
    if (normalized.startsWith('/search/')) {
      final q = Uri.decodeComponent(normalized.substring('/search/'.length).split('?').first.trim());
      if (q.isNotEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => SearchResultsView(initialQuery: q)),
        );
      }
      return;
    }
    if (normalized.startsWith('/')) {
      try {
        Navigator.of(context).pushNamed(normalized);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollPosition?.removeListener(_onScrollChanged);
    if (_subscribedRoute != null) {
      HeroBannerCarousel.routeObserver.unsubscribe(this);
    }
    for (final ctrl in _videoControllers.values) {
      ctrl.dispose();
    }
    _videoControllers.clear();
    _bannerWsSub?.cancel();
    _autoAdvanceTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 650;
        final isTablet = constraints.maxWidth < 950;
        double bannerHeight = isMobile
            ? (constraints.maxWidth / 3.0).clamp(125.0, 240.0)
            : (constraints.maxWidth / 3.0).clamp(240.0, 640.0);
        final active = _currentBanner;
        if (active != null && active.isVideo && !_videoInitFailed.contains(active.imageUrl)) {
          final ctrl = _videoControllers[active.imageUrl];
          final ar = (ctrl != null &&
                  ctrl.value.isInitialized &&
                  ctrl.value.aspectRatio > 0)
              ? ctrl.value.aspectRatio
              : (16.0 / 9.0);
          final naturalH = constraints.maxWidth / ar;
          final viewportH = MediaQuery.of(context).size.height;
          final maxDesktopH = (viewportH - 220.0).clamp(360.0, 620.0);
          bannerHeight = isMobile
              ? naturalH.clamp(180.0, 360.0)
              : naturalH.clamp(320.0, maxDesktopH);
        }

        if (_isLoading) {
          return SizedBox(
            width: double.infinity,
            height: bannerHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ShimmerBox(borderRadius: 0),
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      ShimmerBox(width: 28, height: 8, borderRadius: 999),
                      SizedBox(width: 6),
                      ShimmerBox(width: 8, height: 8, borderRadius: 999),
                      SizedBox(width: 6),
                      ShimmerBox(width: 8, height: 8, borderRadius: 999),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          width: double.infinity,
          height: bannerHeight,
          child: Stack(
            children: [
              // Full-width edge-to-edge PageView with continuous infinite looping
              PageView.builder(
                controller: _pageController,
                onPageChanged: (idx) {
                  final realIndex = (idx % _banners.length + _banners.length) % _banners.length;
                  if (_currentIndex != realIndex) {
                    setState(() => _currentIndex = realIndex);
                    _syncPlaybackState();
                  }
                },
                itemBuilder: (context, index) {
                  final realIndex = (index % _banners.length + _banners.length) % _banners.length;
                  final banner = _banners[realIndex];
                  return _buildBannerCard(banner, isMobile: isMobile, isTablet: isTablet);
                },
              ),

              // Left Chevron (Desktop / Tablet)
              if (!isMobile)
                Positioned(
                  left: 20,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.88),
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          _pageController.previousPage(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOutCubic,
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(Icons.chevron_left_rounded, color: AppColors.textPrimary, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),

              // Right Chevron (Desktop / Tablet)
              if (!isMobile)
                Positioned(
                  right: 20,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.88),
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOutCubic,
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom Overlay Dots Pagination
              Positioned(
                bottom: 14,
                left: 0,
                right: 0,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _banners.length,
                        (index) {
                      final isSelected = _currentIndex == index;
                      return GestureDetector(
                        onTap: () {
                          if (_pageController.hasClients) {
                            final currentVirtual = _pageController.page?.round() ?? _initialPage;
                            final currentReal = (currentVirtual % _banners.length + _banners.length) % _banners.length;
                            final diff = index - currentReal;
                            _pageController.animateToPage(
                              currentVirtual + diff,
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeInOutCubic,
                            );
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isSelected ? 26 : 8,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            ),
          ],
        ),
        );
      },
    );
  }

  Widget _buildBannerCard(BannerData banner, {bool isMobile = false, bool isTablet = false}) {
    final hasMedia = banner.imageUrl.trim().isNotEmpty;
    final isVideo = hasMedia && banner.isVideo;
    final hasImage = hasMedia && !isVideo;
    final hasTextContent = banner.tag.trim().isNotEmpty ||
        banner.title.trim().isNotEmpty ||
        banner.subtitle.trim().isNotEmpty ||
        banner.buttonText.trim().isNotEmpty;

    final VideoPlayerController? videoController =
        isVideo ? _ensureVideoController(banner) : null;
    final isVideoReady = videoController != null && videoController.value.isInitialized;
    final isMuted = _videoMuted[banner.imageUrl] ?? banner.muted;

    final hasLink = banner.ctaLink.trim().isNotEmpty;
    return MouseRegion(
      cursor: hasLink ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: hasLink ? () => _handleBannerTap(banner) : null,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: isVideo
              ? (isMobile ? const Color(0xFF0F172A) : const Color(0xFFFBF9F5))
              : (hasImage ? const Color(0xFFFBF9F5) : null),
          gradient: hasMedia
              ? null
              : LinearGradient(
                  colors: banner.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
        ),
        child: Stack(
          children: [
            if (isVideo)
              Positioned.fill(
                child: Padding(
                  padding: isMobile
                      ? EdgeInsets.zero
                      : EdgeInsets.symmetric(
                          horizontal: isTablet ? 48 : 96,
                          vertical: 10,
                        ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(isMobile ? 0 : 14),
                    child: isVideoReady &&
                            videoController.value.size.width > 0 &&
                            videoController.value.size.height > 0
                        ? FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: videoController.value.size.width,
                              height: videoController.value.size.height,
                              child: VideoPlayer(videoController),
                            ),
                          )
                        : Container(
                            color: const Color(0xFF0F172A),
                            alignment: Alignment.center,
                            child: _videoInitFailed.contains(banner.imageUrl)
                                ? const Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 36)
                                : const SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                          ),
                  ),
                ),
              ),
            if (hasImage)
              Positioned.fill(
                child: AppProductImage(
                  imageUrl: banner.imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  fallbackIcon: banner.icon,
                ),
              ),
            if (hasMedia && hasTextContent)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: 0.15),
                        Colors.transparent,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
            if (!hasImage) ...[
              // Subtle background decorative circles for visual depth
              Positioned(
                right: -60,
                top: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              Positioned(
                right: 80,
                bottom: -80,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                ),
              ),
            ],

            // Main Centered Content
            if (hasTextContent)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1680),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 20 : (isTablet ? 36 : 64),
                      vertical: isMobile ? 18 : 28,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (banner.tag.trim().isNotEmpty) ...[
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 8 : 12,
                                    vertical: isMobile ? 3 : 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    banner.tag,
                                    style: GoogleFonts.mukta(
                                      color: Colors.white,
                                      fontSize: isMobile ? 9 : 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isMobile ? 6 : 12),
                              ],
                              if (banner.title.trim().isNotEmpty)
                                Text(
                                  banner.title,
                                  style: GoogleFonts.mukta(
                                    color: Colors.white,
                                    fontSize: isMobile ? 17 : (isTablet ? 22 : 30),
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (banner.subtitle.trim().isNotEmpty) ...[
                                SizedBox(height: isMobile ? 4 : 8),
                                Text(
                                  banner.subtitle,
                                  style: GoogleFonts.mukta(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    fontSize: isMobile ? 11 : (isTablet ? 13 : 15),
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              if (banner.buttonText.trim().isNotEmpty) ...[
                                SizedBox(height: isMobile ? 10 : 20),
                                ElevatedButton(
                                  onPressed: () => _handleBannerTap(banner),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: banner.gradient.first,
                                    elevation: 3,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 16 : 26,
                                      vertical: isMobile ? 9 : 14,
                                    ),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: Text(
                                    banner.buttonText,
                                    style: GoogleFonts.mukta(
                                      fontWeight: FontWeight.w700,
                                      fontSize: isMobile ? 11 : 14,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!isMobile && !hasMedia) ...[
                          SizedBox(width: isTablet ? 24 : 48),
                          Container(
                            padding: EdgeInsets.all(isTablet ? 20 : 28),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              banner.icon,
                              size: isTablet ? 64 : 96,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (isVideo)
              Positioned(
                right: isMobile ? 12 : (isTablet ? 62 : 112),
                bottom: isMobile ? 12 : 24,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.62),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _toggleMute(banner.imageUrl),
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 7 : 9),
                      child: Icon(
                        isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                        color: Colors.white,
                        size: isMobile ? 18 : 20,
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
}

class BannerData {
  final String title;
  final String subtitle;
  final String tag;
  final String buttonText;
  final String ctaLink;
  final String imageUrl;
  final String mediaType;
  final bool muted;
  final List<Color> gradient;
  final IconData icon;

  bool get isVideo => mediaType.toUpperCase() == 'VIDEO';

  const BannerData({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.buttonText,
    this.ctaLink = '',
    this.imageUrl = '',
    this.mediaType = 'IMAGE',
    this.muted = true,
    required this.gradient,
    required this.icon,
  });
}
