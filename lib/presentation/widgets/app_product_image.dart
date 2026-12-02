import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Resilient Product & Category Image Widget for Flutter Web & Mobile.
/// Uses `WebHtmlElementStrategy.prefer` so Google Cloud Storage signed URLs
/// (`https://storage.googleapis.com/...`) render without CanvasKit CORS errors,
/// and automatically falls back across [fallbackUrls] (`midUrl`, `lowUrl`, `originalUrl`).
class AppProductImage extends StatefulWidget {
  static Route<dynamic>? topNonPopupRoute;
  static final NavigatorObserver routeObserver = _AppImageRouteObserver();

  final String imageUrl;
  final List<String> fallbackUrls;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final IconData fallbackIcon;
  final double fallbackIconSize;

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
  });

  @override
  State<AppProductImage> createState() => _AppProductImageState();
}

class _AppProductImageState extends State<AppProductImage> {
  int _candidateIndex = 0;
  List<String> _candidates = const [];

  @override
  void initState() {
    super.initState();
    _recomputeCandidates();
  }

  @override
  void didUpdateWidget(covariant AppProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.fallbackUrls != widget.fallbackUrls) {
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
    // images visible when a PopupRoute (e.g. variant dropdown) is open.
    final myRoute = ModalRoute.of(context);
    final isVisibleRoute = myRoute == null ||
        myRoute.isCurrent ||
        identical(AppProductImage.topNonPopupRoute, myRoute);
    if (!isVisibleRoute) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
      );
    }

    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    final int? memCacheWidth = (widget.width != null &&
            widget.width!.isFinite &&
            widget.width! > 0)
        ? (widget.width! * dpr).round()
        : null;
    final int? memCacheHeight = (widget.height != null &&
            widget.height!.isFinite &&
            widget.height! > 0)
        ? (widget.height! * dpr).round()
        : null;

    Widget img = Image.network(
      activeUrl,
      key: ValueKey(activeUrl),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: memCacheWidth,
      cacheHeight: memCacheHeight,
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return Container(
          width: widget.width,
          height: widget.height,
          color: const Color(0xFFF3F4F6),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        if (_candidateIndex + 1 < _candidates.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _onImageError());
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

  void _syncTop() {
    AppProductImage.topNonPopupRoute =
        _nonPopupStack.isNotEmpty ? _nonPopupStack.last : null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PopupRoute) {
      _nonPopupStack.add(route);
      _syncTop();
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
