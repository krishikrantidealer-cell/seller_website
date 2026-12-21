import 'package:flutter_test/flutter_test.dart';
import 'package:seller_website/core/utils/media_url.dart';

void main() {
  const base = 'https://storage.googleapis.com/sellerhub-prod-media-us';

  test('banner PNG with a signed query maps to the unsigned WebP copy', () {
    expect(
      MediaUrl.variantFor('$base/Banners/b1/images/abc.png?X-Goog-Signature=zz&X-Goog-Date=1', 1600),
      '$base/Banners/b1/images/abc_w1600.webp',
    );
  });

  test('product low and mid images map to the original folder', () {
    expect(MediaUrl.variantFor('$base/Sellers/s/products/p/low/i.png?sig', 400),
        '$base/Sellers/s/products/p/original/i_w400.webp');
    expect(MediaUrl.variantFor('$base/Sellers/s/products/p/mid/i.png', 1600),
        '$base/Sellers/s/products/p/original/i_w1600.webp');
  });

  test('keeps percent-encoding and handles jpg/jpeg case-insensitively', () {
    expect(MediaUrl.variantFor('$base/shop-by-crop/farm%20horizon.JPG', 400),
        '$base/shop-by-crop/farm%20horizon_w400.webp');
  });

  test('leaves other URLs alone', () {
    expect(MediaUrl.variantFor('https://example.com/a.png', 400), isNull);
    expect(MediaUrl.variantFor('$base/icons/a.svg', 400), isNull);
    expect(MediaUrl.variantFor('$base/Banners/b/videos/v.mp4', 400), isNull);
    expect(MediaUrl.variantFor('$base/Banners/b/images/a_w400.webp', 400), isNull);
    expect(MediaUrl.variantFor('https://storage.googleapis.com/other-bucket/a.png', 400), isNull);
    expect(MediaUrl.variantFor('data:image/png;base64,AAA', 400), isNull);
  });

  test('auto width picks card for small boxes only', () {
    expect(MediaUrl.widthFor(MediaVariant.auto, logicalSize: 160, devicePixelRatio: 2), 400);
    expect(MediaUrl.widthFor(MediaVariant.auto, logicalSize: 320, devicePixelRatio: 3), 1600);
    expect(MediaUrl.widthFor(MediaVariant.auto, logicalSize: double.infinity), 1600);
    expect(MediaUrl.widthFor(MediaVariant.auto), 1600);
    expect(MediaUrl.widthFor(MediaVariant.card), 400);
  });
}
