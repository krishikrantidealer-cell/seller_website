import 'package:flutter/material.dart';

import '../../core/utils/media_url.dart';

/// Drop-in replacement for `Image.network` for media-bucket artwork and logos: tries the
/// small WebP copy first ([variant]) and falls back to the original [url] if it is missing.
class MediaImage extends StatefulWidget {
  final String url;
  final MediaVariant variant;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final AlignmentGeometry alignment;
  final FilterQuality filterQuality;
  final WebHtmlElementStrategy webHtmlElementStrategy;
  final ImageErrorWidgetBuilder? errorBuilder;

  const MediaImage(
    this.url, {
    super.key,
    this.variant = MediaVariant.card,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.low,
    this.webHtmlElementStrategy = WebHtmlElementStrategy.fallback,
    this.errorBuilder,
  });

  @override
  State<MediaImage> createState() => _MediaImageState();
}

class _MediaImageState extends State<MediaImage> {
  bool _variantFailed = false;

  @override
  void didUpdateWidget(covariant MediaImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.variant != widget.variant) {
      _variantFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final variantUrl = _variantFailed || widget.variant == MediaVariant.original
        ? null
        : MediaUrl.variantFor(widget.url, MediaUrl.widthFor(widget.variant));
    final activeUrl = variantUrl ?? widget.url;
    return Image.network(
      activeUrl,
      key: ValueKey(activeUrl),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      gaplessPlayback: true,
      webHtmlElementStrategy: widget.webHtmlElementStrategy,
      errorBuilder: (context, error, stackTrace) {
        if (variantUrl != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _variantFailed = true);
          });
          return SizedBox(width: widget.width, height: widget.height);
        }
        return widget.errorBuilder?.call(context, error, stackTrace) ??
            SizedBox(width: widget.width, height: widget.height);
      },
    );
  }
}
