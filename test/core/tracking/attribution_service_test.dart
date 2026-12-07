import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seller_website/core/tracking/attribution_config.dart';
import 'package:seller_website/core/tracking/attribution_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AttributionConfig 13-rule channel classification', () {
    test('Google Ads takes top priority over srsltid', () {
      expect(
        AttributionConfig.classifyChannel(
          params: {'gclid': 'Cj0KCQjw123', 'srsltid': 'AfmBOoo123'},
          referrer: 'https://www.google.com',
        ),
        'Google Ads',
      );
    });

    test('Meta Ads matches Facebook/IG + paid_social/cpc', () {
      expect(
        AttributionConfig.classifyChannel(
          params: {'utm_source': 'Instagram', 'utm_medium': 'PAID_SOCIAL', 'fbclid': 'IwAR1'},
        ),
        'Meta Ads',
      );
    });

    test('GMC Free Listing matches srsltid without gclid', () {
      expect(
        AttributionConfig.classifyChannel(
          params: {'srsltid': 'AfmBOoo456'},
        ),
        'GMC Free Listing',
      );
    });

    test('AI Search, Organic Search, Organic Social, Referral & Direct', () {
      expect(
        AttributionConfig.classifyChannel(params: const {}, referrer: 'https://perplexity.ai/search'),
        'AI Search',
      );
      expect(
        AttributionConfig.classifyChannel(params: const {}, referrer: 'https://www.google.co.in/'),
        'Organic Search',
      );
      expect(
        AttributionConfig.classifyChannel(params: const {}, referrer: 'https://www.youtube.com/'),
        'Organic Social',
      );
      expect(
        AttributionConfig.classifyChannel(params: const {}, referrer: 'https://agrinews.in/article'),
        'Referral',
      );
      expect(
        AttributionConfig.classifyChannel(params: const {}, referrer: null),
        'Direct',
      );
    });

    test('Excluded internal and payment gateway referrers are ignored', () {
      expect(AttributionConfig.isExcludedReferrer('https://ebskrishidukaan.com/cart'), isTrue);
      expect(AttributionConfig.isExcludedReferrer('https://api.razorpay.com/v1/checkout'), isTrue);
      expect(AttributionConfig.isExcludedReferrer('https://checkout.fastrr.com/'), isTrue);
      expect(AttributionConfig.isExcludedReferrer('https://www.google.com/'), isFalse);
    });
  });

  group('AttributionService First-Touch & Last-Touch preservation', () {
    test('Preserves first touch while updating last touch on new campaign; ignores direct & gateway', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = AttributionService.instance;

      // 1. Initial Meta Ads visit
      await service.captureUrlAndReferrer(
        rawUrl: 'https://ebskrishidukaan.com/?utm_source=facebook&utm_medium=paid_social&utm_campaign=kharif_2026&fbclid=fb123',
        rawReferrer: 'https://l.facebook.com/',
        isNewSession: true,
        prefs: prefs,
      );
      expect(service.firstTouch?.channel, 'Meta Ads');
      expect(service.firstTouch?.utmCampaign, 'kharif_2026');
      expect(service.lastTouch?.channel, 'Meta Ads');

      // 2. Direct return visit must NOT erase Meta Ads attribution
      await service.captureUrlAndReferrer(
        rawUrl: 'https://ebskrishidukaan.com/products',
        rawReferrer: '',
        isNewSession: false,
        prefs: prefs,
      );
      expect(service.firstTouch?.channel, 'Meta Ads');
      expect(service.lastTouch?.channel, 'Meta Ads');

      // 3. Payment gateway callback referrer must NOT overwrite attribution
      await service.captureUrlAndReferrer(
        rawUrl: 'https://ebskrishidukaan.com/checkout/callback',
        rawReferrer: 'https://api.razorpay.com/',
        isNewSession: true,
        prefs: prefs,
      );
      expect(service.firstTouch?.channel, 'Meta Ads');
      expect(service.lastTouch?.channel, 'Meta Ads');

      // 4. Subsequent Google Ads click updates Last Touch while preserving First Touch
      await service.captureUrlAndReferrer(
        rawUrl: 'https://ebskrishidukaan.com/?utm_source=google&utm_medium=cpc&utm_campaign=brand_search&gclid=gc789',
        rawReferrer: 'https://www.google.com/',
        isNewSession: true,
        prefs: prefs,
      );
      expect(service.firstTouch?.channel, 'Meta Ads');
      expect(service.lastTouch?.channel, 'Google Ads');
      expect(service.lastTouch?.utmCampaign, 'brand_search');
    });
  });
}
