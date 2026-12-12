import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/catalog_models.dart';

/// Client-side product search ranking + persisted recent searches.
class ProductSearchService {
  ProductSearchService._();

  static const String _recentKey = 'ebs_recent_searches';
  static const int _maxRecent = 6;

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

  /// Searches [allProducts] primarily by [ProductItem.technicalName] (active ingredient).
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
      final combined = '$tech $title';
      if (!tokens.every(combined.contains)) continue;
      int score = 0;
      if (tech.startsWith(trimmed)) score += 140;
      if (tech.contains(trimmed)) score += 90;
      for (final tok in tokens) {
        if (tech.contains(tok)) score += 35;
        if (title.contains(tok)) score += 8;
      }
      scored.add((product: p, score: score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.product).toList();
  }

  /// Ranks and filters [allProducts] by relevance to [query].
  ///
  /// Strips HTML tags from descriptions before matching so HTML markup never
  /// produces false positives.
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

      final combined =
          '$title $brand $vendor $tech $cat $sku $plainDesc';
      if (!tokens.every(combined.contains)) continue;

      int score = 0;
      if (title.startsWith(trimmed)) score += 120;
      if (title.contains(trimmed)) score += 70;
      if (brand.contains(trimmed) || vendor.contains(trimmed)) score += 50;
      if (tech.contains(trimmed)) score += 45;
      if (cat.contains(trimmed)) score += 25;

      for (final tok in tokens) {
        if (title.contains(tok)) score += 25;
        if (brand.contains(tok) || vendor.contains(tok)) score += 18;
        if (tech.contains(tok)) score += 15;
        if (sku.contains(tok)) score += 12;
        if (plainDesc.contains(tok)) score += 4;
      }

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
}
