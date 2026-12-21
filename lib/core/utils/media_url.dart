/// Maps catalogue image URLs from the media bucket to their small WebP copies.
///
/// The backend writes `name_w1600.webp` and `name_w400.webp` next to every PNG/JPEG
/// original (see WebpVariantService and scripts/backfill_webp_variants.py in
/// ebs_biocrop_backend). Product images keep low/mid/original PNGs; all three map to
/// the original's WebP copies. Callers must keep the original URL as a fallback,
/// because a variant may not exist yet (`AppProductImage` does this).
library;

/// Which WebP copy to ask for.
enum MediaVariant {
  /// Pick from the rendered size: small boxes get [card], everything else [large].
  auto,

  /// 400px wide: product cards, tiles, logos, thumbnails.
  card,

  /// 1600px wide: hero banners, product page main image, full-width artwork.
  large,

  /// Never rewrite the URL.
  original,
}

class MediaUrl {
  MediaUrl._();

  /// Turn the rewrite off with `--dart-define=WEBP_VARIANTS=false`.
  static const bool enabled = bool.fromEnvironment('WEBP_VARIANTS', defaultValue: true);

  static const String bucket = 'sellerhub-prod-media-us';

  /// Where variants are fetched from. Today the bucket's public URL; after the Cloud CDN
  /// backend bucket is added this can become `https://ebskrishidukaan.com/media`.
  static const String variantBase = String.fromEnvironment(
    'MEDIA_BASE_URL',
    defaultValue: 'https://storage.googleapis.com/$bucket',
  );

  static const int cardWidth = 400;
  static const int largeWidth = 1600;

  static final RegExp _source = RegExp(r'\.(png|jpe?g)$', caseSensitive: false);
  static final RegExp _productLowMid = RegExp(r'(/products/[^/]+/)(low|mid)/');

  /// Returns the WebP URL for [url] at [width], or null when [url] is not a PNG/JPEG
  /// object of the media bucket (external URLs, SVGs, videos, data URIs, ...).
  static String? variantFor(String url, int width) {
    if (!enabled) return null;
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) return null;

    String? objectPath; // still percent-encoded, without leading slash
    final path = uri.path; // percent-encoded
    if (uri.host == 'storage.googleapis.com' && path.startsWith('/$bucket/')) {
      objectPath = path.substring(bucket.length + 2);
    } else if (uri.host == '$bucket.storage.googleapis.com') {
      objectPath = path.substring(1);
    } else if (variantBase.startsWith('http') &&
        '${uri.scheme}://${uri.host}${uri.path}'.startsWith('$variantBase/')) {
      objectPath = '${uri.scheme}://${uri.host}${uri.path}'.substring(variantBase.length + 1);
    }
    if (objectPath == null || objectPath.isEmpty) return null;
    final match = _source.firstMatch(objectPath);
    if (match == null) return null;

    var stem = objectPath.substring(0, match.start);
    stem = stem.replaceFirstMapped(_productLowMid, (m) => '${m[1]}original/');
    return '$variantBase/${stem}_w$width.webp';
  }

  /// Variant width for a box of [logicalSize] logical pixels at [devicePixelRatio].
  static int widthFor(MediaVariant variant, {double? logicalSize, double devicePixelRatio = 1}) {
    switch (variant) {
      case MediaVariant.card:
        return cardWidth;
      case MediaVariant.large:
      case MediaVariant.original:
        return largeWidth;
      case MediaVariant.auto:
        if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) return largeWidth;
        return logicalSize * devicePixelRatio <= cardWidth * 1.25 ? cardWidth : largeWidth;
    }
  }
}
