import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/media_url.dart';

/// Resilient Product & Category Image Widget for Flutter Web & Mobile.
/// Uses `WebHtmlElementStrategy.prefer` so Google Cloud Storage signed URLs
/// (`https://storage.googleapis.com/...`) render without CanvasKit CORS errors,
/// and automatically falls back across [fallbackUrls] (`midUrl`, `lowUrl`, `originalUrl`).
///
/// Media-bucket PNG/JPEG URLs are first tried as their small WebP copy ([variant]); if that
/// copy does not exist yet the widget falls back to the original URL.
class AppProductImage extends StatefulWidget {
  static Route<dynamic>? topNonPopupRoute;
  static Route<dynamic>? transitioningBehindRoute;
  static final ValueNotifier<int> routeSyncTick = ValueNotifier<int>(0);
  static final NavigatorObserver routeObserver = _AppImageRouteObserver();

  final String imageUrl;
  final List<String> fallbackUrls;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  /// Which WebP copy to try first. [MediaVariant.auto] picks from the laid-out size.
  final MediaVariant variant;

  /// Shown instead of [fallbackIcon] when every candidate URL fails.
  final Widget? errorWidget;

  const AppProductImage({
    super.key,
    required this.imageUrl,
    this.fallbackUrls = const [],
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.borderRadius = 0,
    this.fallbackIcon = Icons.inventory_2_outlined,
    this.fallbackIconSize = 42,
    this.variant = MediaVariant.auto,
    this.errorWidget,
  });

  @override
  State<AppProductImage> createState() => _AppProductImageState();
}

class _AppProductImageState extends State<AppProductImage> {
  int _candidateIndex = 0;
  List<String> _candidates = const [];
  bool _variantResolved = false;

  @override
  void initState() {
    super.initState();
    _recomputeCandidates();
  }

  @override
  void didUpdateWidget(covariant AppProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.variant != widget.variant ||
        !listEquals(oldWidget.fallbackUrls, widget.fallbackUrls)) {
      _recomputeCandidates();
    }
  }

  void _recomputeCandidates() {
    final list = <String>[];
    void add(String? url) {
      final trimmed = url?.trim() ?? '';
      if (trimmed.isNotEmpty &&
          (trimmed.startsWith('http://') || trimmed.startsWith('https://')) &&
          !list.contains(trimmed)) {
        list.add(trimmed);
        if (trimmed.contains('storage.googleapis.com') && trimmed.contains('?')) {
          final clean = trimmed.split('?').first;
          if (!list.contains(clean)) {
            list.add(clean);
          }
        }
      }
    }

    add(widget.imageUrl);
    for (final fb in widget.fallbackUrls) {
      add(fb);
    }
    _candidates = list;
    _candidateIndex = 0;
    _variantResolved = false;
  }

  /// Puts the WebP copy of the first media-bucket URL in front of the originals, once,
  /// using the laid-out box size to choose 400px or 1600px.
  void _resolveVariant(BoxConstraints constraints) {
    if (_variantResolved) return;
    _variantResolved = true;
    if (widget.variant == MediaVariant.original || _candidates.isEmpty) return;
    double? box;
    for (final v in [widget.width, widget.height, constraints.maxWidth, constraints.maxHeight]) {
      if (v != null && v.isFinite && v > 0) {
        box = box == null ? v : (v > box ? v : box);
      }
    }
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final width = MediaUrl.widthFor(widget.variant, logicalSize: box, devicePixelRatio: dpr);
    for (final url in _candidates) {
      final variantUrl = MediaUrl.variantFor(url, width);
      if (variantUrl != null) {
        if (!_candidates.contains(variantUrl)) {
          _candidates = [variantUrl, ..._candidates];
        }
        return;
      }
    }
  }

  String? get _currentUrl {
    if (_candidates.isEmpty || _candidateIndex >= _candidates.length) {
      return null;
    }
    return _candidates[_candidateIndex];
  }

  void _onImageError() {
    if (_candidateIndex + 1 < _candidates.length && mounted) {
      setState(() {
        _candidateIndex++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUrl = _currentUrl;
    if (activeUrl == null) {
      return _buildFallback();
    }

    // Prevent Flutter Web HTML <img> platform views on background routes from
    // compositing above active modal dialogs / page routes, while keeping
    // images visible when a PopupRoute (e.g. variant dropdown) is open or
    // while the foreground PageRoute is still animating in.
    final myRoute = ModalRoute.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: AppProductImage.routeSyncTick,
      builder: (context, _, _) {
        final isVisibleRoute = myRoute == null ||
            myRoute.isCurrent ||
            identical(AppProductImage.topNonPopupRoute, myRoute) ||
            identical(AppProductImage.transitioningBehindRoute, myRoute);
        if (!isVisibleRoute) {
          return SizedBox(
            width: widget.width,
            height: widget.height,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            _resolveVariant(constraints);
            return _buildImageContent(_currentUrl ?? activeUrl);
          },
        );
      },
    );
  }

  Widget _buildImageContent(String activeUrl) {

    Widget img = Image.network(
      activeUrl,
      key: ValueKey(activeUrl),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return _ShimmerBox(
          width: widget.width,
          height: widget.height,
        );
      },
      errorBuilder: (context, error, stackTrace) {
        if (_candidateIndex + 1 < _candidates.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _onImageError());
          return _ShimmerBox(
            width: widget.width,
            height: widget.height,
          );
        }
        return _buildFallback();
      },
    );

    if (widget.borderRadius > 0) {
      img = ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: img,
      );
    }

    return img;
  }

  Widget _buildFallback() {
    if (widget.errorWidget != null) {
      return SizedBox(width: widget.width, height: widget.height, child: widget.errorWidget);
    }
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.white,
      alignment: Alignment.center,
      child: Icon(
        widget.fallbackIcon,
        size: widget.fallbackIconSize,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _AppImageRouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> _nonPopupStack = [];

  void _syncTop({Route<dynamic>? transitioningBehind}) {
    AppProductImage.topNonPopupRoute =
        _nonPopupStack.isNotEmpty ? _nonPopupStack.last : null;
    AppProductImage.transitioningBehindRoute = transitioningBehind;
    AppProductImage.routeSyncTick.value++;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PopupRoute) {
      final prevNonPopup =
          _nonPopupStack.isNotEmpty ? _nonPopupStack.last : previousRoute;
      _nonPopupStack.add(route);
      if (route is TransitionRoute &&
          route.animation != null &&
          !route.animation!.isCompleted &&
          prevNonPopup != null) {
        _syncTop(transitioningBehind: prevNonPopup);
        void onStatus(AnimationStatus status) {
          if (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) {
            route.animation?.removeStatusListener(onStatus);
            if (identical(
                AppProductImage.transitioningBehindRoute, prevNonPopup)) {
              _syncTop(transitioningBehind: null);
            }
          }
        }
        route.animation!.addStatusListener(onStatus);
      } else {
        _syncTop();
      }
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _nonPopupStack.remove(route);
    _syncTop();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _nonPopupStack.remove(route);
    _syncTop();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) {
      _nonPopupStack.remove(oldRoute);
    }
    if (newRoute != null && newRoute is! PopupRoute) {
      _nonPopupStack.add(newRoute);
    }
    _syncTop();
  }
}

class _ShimmerBox extends StatefulWidget {
  final double? width;
  final double? height;

  const _ShimmerBox({this.width, this.height});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: const Color(0xFFFAF7F2),
    );
  }
}
