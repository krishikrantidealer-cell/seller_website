class TouchPointData {
  final String channel;
  final String? utmSource;
  final String? utmMedium;
  final String? utmCampaign;
  final String? utmTerm;
  final String? utmContent;
  final String? utmId;
  final String? fbclid;
  final String? gclid;
  final String? gbraid;
  final String? wbraid;
  final String? srsltid;
  final String? msclkid;
  final String? referrer;
  final String? landingPageUrl;
  final String visitedAt;

  const TouchPointData({
    required this.channel,
    this.utmSource,
    this.utmMedium,
    this.utmCampaign,
    this.utmTerm,
    this.utmContent,
    this.utmId,
    this.fbclid,
    this.gclid,
    this.gbraid,
    this.wbraid,
    this.srsltid,
    this.msclkid,
    this.referrer,
    this.landingPageUrl,
    required this.visitedAt,
  });

  bool get hasCampaignOrClickId =>
      _ne(utmSource) ||
      _ne(utmMedium) ||
      _ne(utmCampaign) ||
      _ne(utmTerm) ||
      _ne(utmContent) ||
      _ne(utmId) ||
      _ne(fbclid) ||
      _ne(gclid) ||
      _ne(gbraid) ||
      _ne(wbraid) ||
      _ne(srsltid) ||
      _ne(msclkid);

  static bool _ne(String? v) => v != null && v.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'channel': channel,
        if (_ne(utmSource)) 'utmSource': utmSource,
        if (_ne(utmMedium)) 'utmMedium': utmMedium,
        if (_ne(utmCampaign)) 'utmCampaign': utmCampaign,
        if (_ne(utmTerm)) 'utmTerm': utmTerm,
        if (_ne(utmContent)) 'utmContent': utmContent,
        if (_ne(utmId)) 'utmId': utmId,
        if (_ne(fbclid)) 'fbclid': fbclid,
        if (_ne(gclid)) 'gclid': gclid,
        if (_ne(gbraid)) 'gbraid': gbraid,
        if (_ne(wbraid)) 'wbraid': wbraid,
        if (_ne(srsltid)) 'srsltid': srsltid,
        if (_ne(msclkid)) 'msclkid': msclkid,
        if (_ne(referrer)) 'referrer': referrer,
        if (_ne(landingPageUrl)) 'landingPageUrl': landingPageUrl,
        'visitedAt': visitedAt,
      };

  factory TouchPointData.fromJson(Map<String, dynamic> json) {
    String? s(String key) {
      final v = json[key]?.toString().trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    return TouchPointData(
      channel: s('channel') ?? 'Direct',
      utmSource: s('utmSource'),
      utmMedium: s('utmMedium'),
      utmCampaign: s('utmCampaign'),
      utmTerm: s('utmTerm'),
      utmContent: s('utmContent'),
      utmId: s('utmId'),
      fbclid: s('fbclid'),
      gclid: s('gclid'),
      gbraid: s('gbraid'),
      wbraid: s('wbraid'),
      srsltid: s('srsltid'),
      msclkid: s('msclkid'),
      referrer: s('referrer'),
      landingPageUrl: s('landingPageUrl'),
      visitedAt: s('visitedAt') ?? DateTime.now().toUtc().toIso8601String(),
    );
  }
}

/// Centralized, configurable 13-rule channel classification engine.
class AttributionConfig {
  static const int firstTouchDays = 90;
  static const int lastTouchDays = 30;
  static const String firstTouchCookieName = 'ebs_ft';
  static const String lastTouchCookieName = 'ebs_lt';

  static const List<String> internalDomains = [
    'ebskrishidukaan.com',
    'www.ebskrishidukaan.com',
    'localhost',
    '127.0.0.1',
  ];

  static const List<String> paymentGatewayDomains = [
    'razorpay.com',
    'api.razorpay.com',
    'checkout.razorpay.com',
    'fastrr.com',
    'pickrr.com',
    'fastrr-boost-ui.pickrr.com',
    'shiprocket.in',
  ];

  static const Set<String> _metaSources = {'facebook', 'fb', 'instagram', 'ig', 'meta'};
  static const Set<String> _paidMediums = {'paid_social', 'paid', 'cpc', 'sales'};
  static const Set<String> _emailSmsMediums = {'email', 'sms'};

  static const List<String> _aiReferrers = [
    'chatgpt.com',
    'chat.openai.com',
    'perplexity.ai',
    'gemini.google.com',
    'copilot.microsoft.com',
    'claude.ai',
  ];

  static const List<String> _organicSearchReferrers = [
    'google.',
    'bing.com',
    'yahoo.',
    'duckduckgo.com',
    'yandex.',
  ];

  static const List<String> _organicSocialReferrers = [
    'facebook.com',
    'instagram.com',
    'youtube.com',
    'linkedin.com',
    't.co',
  ];

  static bool isExcludedReferrer(String? referrer) {
    if (referrer == null || referrer.trim().isEmpty) return true;
    final uri = Uri.tryParse(referrer.trim());
    final host = (uri?.host ?? referrer).toLowerCase();
    for (final d in internalDomains) {
      if (host == d || host.endsWith('.$d')) return true;
    }
    for (final pg in paymentGatewayDomains) {
      if (host == pg || host.endsWith('.$pg')) return true;
    }
    return false;
  }

  static String sanitizeLandingUrl(String rawUrl) {
    if (rawUrl.trim().isEmpty) return '';
    return rawUrl
        .replaceAll(RegExp(r'([?&])(phone|mobile|email|name|customer_name)=[^&#]*', caseSensitive: false), r'$1')
        .replaceAll('?&', '?')
        .replaceAll(RegExp(r'&&+'), '&')
        .replaceAll(RegExp(r'[?&]$'), '');
  }

  /// Evaluates rules 1..13 strictly top-to-bottom; first match wins.
  static String classifyChannel({
    required Map<String, String> params,
    String? referrer,
  }) {
    String p(String k) => (params[k] ?? '').trim();
    String pl(String k) => p(k).toLowerCase();

    final source = pl('utm_source');
    final medium = pl('utm_medium');
    final campaign = pl('utm_campaign');
    final gclid = p('gclid');
    final gbraid = p('gbraid');
    final wbraid = p('wbraid');
    final fbclid = p('fbclid');
    final srsltid = p('srsltid');
    final msclkid = p('msclkid');
    final cleanRef = isExcludedReferrer(referrer) ? '' : (referrer ?? '').trim().toLowerCase();

    // 1. Google Ads
    if (gclid.isNotEmpty || gbraid.isNotEmpty || wbraid.isNotEmpty || (source == 'google' && medium == 'cpc')) {
      return 'Google Ads';
    }
    // 2. Meta Ads (including fbclid, Meta numeric ad/adset/campaign IDs in utm_medium, or wa placement with Meta ID)
    final isNumericMetaId = RegExp(r'^\d{10,}$').hasMatch(medium);
    if ((_metaSources.contains(source) &&
            (_paidMediums.contains(medium) ||
                isNumericMetaId ||
                campaign.isNotEmpty ||
                fbclid.isNotEmpty)) ||
        (source == 'wa' && (isNumericMetaId || fbclid.isNotEmpty)) ||
        fbclid.isNotEmpty ||
        cleanRef.contains('facebook.com/ads/library')) {
      return 'Meta Ads';
    }
    // 3. Microsoft Ads
    if (msclkid.isNotEmpty || (source == 'bing' && medium == 'cpc')) {
      return 'Microsoft Ads';
    }
    // 4. Google Business Profile
    if (source == 'google' && campaign == 'gbp') {
      return 'Google Business Profile';
    }
    // 5. GMC Free Listing
    if (medium == 'free_listing' || (srsltid.isNotEmpty && gclid.isEmpty)) {
      return 'GMC Free Listing';
    }
    // 6. WhatsApp
    if (source == 'whatsapp' || cleanRef.contains('whatsapp') || cleanRef.contains('wa.me')) {
      return 'WhatsApp';
    }
    // 7. Email / SMS
    if (_emailSmsMediums.contains(medium)) {
      return 'Email / SMS';
    }
    // 8. Other Campaign
    if (source.isNotEmpty) {
      return 'Other Campaign';
    }
    // 9. AI Search
    if (_aiReferrers.any(cleanRef.contains)) {
      return 'AI Search';
    }
    // 10. Organic Search
    if (_organicSearchReferrers.any(cleanRef.contains)) {
      return 'Organic Search';
    }
    // 11. Organic Social
    if (_organicSocialReferrers.any(cleanRef.contains) || fbclid.isNotEmpty) {
      return 'Organic Social';
    }
    // 12. Referral
    if (cleanRef.isNotEmpty) {
      return 'Referral';
    }
    // 13. Direct
    return 'Direct';
  }
}
