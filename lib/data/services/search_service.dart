import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/di/injection_container.dart';
import '../../data/models/catalog_models.dart';
import 'category_api_service.dart';

class _RemoteSearchCacheEntry {
  final List<ProductItem> items;
  final DateTime fetchedAt;
  const _RemoteSearchCacheEntry(this.items, this.fetchedAt);
}

/// Hybrid product search engine:
/// 1. Instant client-side exact + Damerau-Levenshtein fuzzy matching (0ms while typing).
/// 2. Server-side Atlas Search (`GET /api/v1/products/search`) with 30s in-memory cache
///    for full-catalog (1,000–100,000+ products) typo-tolerant & autocomplete accuracy.
class ProductSearchService {
  ProductSearchService._();

  static const String _recentKey = 'ebs_recent_searches';
  static const int _maxRecent = 6;
  static const Duration _cacheTtl = Duration(seconds: 30);
  static final Map<String, _RemoteSearchCacheEntry> _remoteCache = {};

  static const List<String> popularSearches = [
    'Essential Bio Crop Science',
    'Bayer',
    'Syngenta',
    'Azolex',
    'Imidacloprid',
    'Humic Acid',
    'Insecticide',
    'Fungicide',
  ];

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]*>');
  static final RegExp _nonAlnumSplit = RegExp(r'[^a-z0-9]+');

  static Future<List<String>> getRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_recentKey) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = List<String>.from(prefs.getStringList(_recentKey) ?? const []);
      existing.removeWhere((e) => e.toLowerCase() == trimmed.toLowerCase());
      existing.insert(0, trimmed);
      if (existing.length > _maxRecent) {
        existing.removeRange(_maxRecent, existing.length);
      }
      await prefs.setStringList(_recentKey, existing);
    } catch (_) {}
  }

  static Future<void> clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentKey);
    } catch (_) {}
  }

  static Future<void> removeRecentSearch(String query) async {
    final target = query.trim().toLowerCase();
    if (target.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = List<String>.from(prefs.getStringList(_recentKey) ?? const []);
      existing.removeWhere((e) => e.trim().toLowerCase() == target);
      await prefs.setStringList(_recentKey, existing);
    } catch (_) {}
  }

  /// Queries backend Atlas Search (`GET /api/v1/products/search`) with a 30s TTL cache.
  /// Returns `null` on network error so callers can gracefully keep local fuzzy matches.
  static Future<List<ProductItem>?> searchRemote(
    String query, {
    bool technicalOnly = false,
    int page = 0,
    int size = 48,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    final mode = technicalOnly ? 'technical' : 'all';
    final cacheKey = '${trimmed.toLowerCase()}|$mode|$page|$size';
    final cached = _remoteCache[cacheKey];
    if (cached != null && DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      return cached.items;
    }

    try {
      final response = await InjectionContainer.instance.apiClient.get(
        ApiEndpoints.productsSearch,
        queryParameters: {
          'q': trimmed,
          if (technicalOnly) 'mode': 'technical',
          'page': '$page',
          'size': '$size',
        },
        requiresAuth: false,
      );
      final rawData = response['data'];
      final rawList = rawData is Map<String, dynamic>
          ? (rawData['content'] as List? ?? const [])
          : (rawData is List ? rawData : const []);
      final categories = CategoryController.instance.categories;
      final parsed = rawList
          .whereType<Map>()
          .map((m) => ProductItem.fromPublicJson(
                Map<String, dynamic>.from(m),
                categories: categories,
              ))
          .toList();
      if (_remoteCache.length > 60) {
        _remoteCache.clear();
      }
      _remoteCache[cacheKey] = _RemoteSearchCacheEntry(parsed, DateTime.now());
      return parsed;
    } catch (_) {
      return null;
    }
  }

  /// Merges server Atlas Search results (authoritative, full-catalog) with instant local matches.
  static List<ProductItem> mergeResults(
    List<ProductItem>? remote,
    List<ProductItem> local,
  ) {
    if (remote == null || remote.isEmpty) return local;
    final seen = <String>{};
    final merged = <ProductItem>[];
    for (final p in remote) {
      if (seen.add(p.id)) merged.add(p);
    }
    for (final p in local) {
      if (seen.add(p.id)) merged.add(p);
    }
    return merged;
  }

  /// Searches [allProducts] primarily by [ProductItem.technicalName] (active ingredient)
  /// with fuzzy typo-tolerance (e.g. 'imidacloprd' -> 'Imidacloprid').
  static List<ProductItem> searchByTechnical(
    List<ProductItem> allProducts,
    String query,
  ) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return const [];
    final tokens =
        trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const [];

    final scored = <({ProductItem product, int score})>[];
    for (final p in allProducts) {
      final tech = p.technicalName.toLowerCase();
      final title = p.title.toLowerCase();
      int score = 0;
      bool allMatched = true;
      for (final tok in tokens) {
        final sTech = _fieldMatchScore(tech, tok, 100);
        final sTitle = _fieldMatchScore(title, tok, 25);
        final best = math.max(sTech, sTitle);
        if (best == 0) {
          allMatched = false;
          break;
        }
        score += best;
      }
      if (!allMatched) continue;
      if (tech.startsWith(trimmed)) score += 140;
      if (tech.contains(trimmed)) score += 90;
      scored.add((product: p, score: score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.product).toList();
  }

  /// Ranks and filters [allProducts] by relevance to [query], with Damerau-Levenshtein
  /// typo tolerance (e.g. 'insetcide' -> 'Insecticide', 'fungcide' -> 'Fungicide').
  static List<ProductItem> search(
    List<ProductItem> allProducts,
    String query,
  ) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return const [];

    final tokens =
        trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const [];

    final scored = <({ProductItem product, int score})>[];

    for (final p in allProducts) {
      final title = p.title.toLowerCase();
      final brand = p.brandName.toLowerCase();
      final vendor = p.vendor.toLowerCase();
      final tech = p.technicalName.toLowerCase();
      final cat = p.category.toLowerCase();
      final sku = (p.sku ?? '').toLowerCase();
      final plainDesc = (p.description ?? '')
          .replaceAll(_htmlTagRegex, ' ')
          .toLowerCase();

      int score = 0;
      bool allMatched = true;
      for (final tok in tokens) {
        int tokBest = 0;
        tokBest = math.max(tokBest, _fieldMatchScore(title, tok, 110));
        tokBest = math.max(tokBest, _fieldMatchScore(tech, tok, 100));
        tokBest = math.max(tokBest, _fieldMatchScore(brand, tok, 90));
        tokBest = math.max(tokBest, _fieldMatchScore(vendor, tok, 85));
        tokBest = math.max(tokBest, _fieldMatchScore(cat, tok, 75));
        tokBest = math.max(tokBest, _fieldMatchScore(sku, tok, 85));
        tokBest = math.max(tokBest, _fieldMatchScore(plainDesc, tok, 20));
        if (tokBest == 0) {
          allMatched = false;
          break;
        }
        score += tokBest;
      }
      if (!allMatched) continue;

      if (title.startsWith(trimmed)) score += 120;
      if (title.contains(trimmed)) score += 70;
      if (brand.contains(trimmed) || vendor.contains(trimmed)) score += 50;
      if (tech.contains(trimmed)) score += 45;
      if (cat.contains(trimmed)) score += 25;
      if (p.isInStock) score += 10;

      scored.add((product: p, score: score));
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      if (a.product.isInStock != b.product.isInStock) {
        return a.product.isInStock ? -1 : 1;
      }
      return a.product.displayOrder.compareTo(b.product.displayOrder);
    });

    return scored.map((e) => e.product).toList();
  }

  static int _fieldMatchScore(String fieldText, String token, int baseWeight) {
    if (fieldText.isEmpty || token.isEmpty) return 0;
    if (fieldText.contains(token)) {
      for (final w in fieldText.split(_nonAlnumSplit)) {
        if (w == token) return baseWeight + 25;
      }
      return baseWeight;
    }
    if (token.length < 4) return 0;

    final maxEdits = token.length >= 6 ? 2 : 1;
    int best = 0;
    for (final w in fieldText.split(_nonAlnumSplit)) {
      if (w.length < 3) continue;
      if ((w.length - token.length).abs() > maxEdits) continue;
      final dist = _damerauLevenshtein(token, w, maxEdits);
      if (dist <= maxEdits) {
        final s = (baseWeight * (dist == 1 ? 0.72 : 0.48)).round();
        if (s > best) best = s;
      }
    }
    return best;
  }

  /// Bounded Damerau-Levenshtein edit distance (handles transpositions, missing/extra/wrong letters).
  static int _damerauLevenshtein(String a, String b, int maxDist) {
    final m = a.length;
    final n = b.length;
    if ((m - n).abs() > maxDist) return maxDist + 1;

    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    for (int i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= m; i++) {
      int rowMin = maxDist + 1;
      for (int j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        int v = math.min(
          math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1),
          dp[i - 1][j - 1] + cost,
        );
        if (i > 1 &&
            j > 1 &&
            a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
          v = math.min(v, dp[i - 2][j - 2] + 1);
        }
        dp[i][j] = v;
        if (v < rowMin) rowMin = v;
      }
      if (rowMin > maxDist) return maxDist + 1;
    }
    return dp[m][n];
  }
}
