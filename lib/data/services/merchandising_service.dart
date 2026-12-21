import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/websocket_service.dart';
import '../models/catalog_models.dart';

class SurfaceManifestEntry {
  final bool sectionEnabled;
  final int sectionOrder;
  final int publishedVersion;
  final List<String> orderedProductIds;
  final Set<String> pinnedProductIds;

  const SurfaceManifestEntry({
    required this.sectionEnabled,
    required this.sectionOrder,
    required this.publishedVersion,
    required this.orderedProductIds,
    required this.pinnedProductIds,
  });

  factory SurfaceManifestEntry.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? (json['items'] as List) : const [];
    final ids = <String>[];
    final pinned = <String>{};
    for (final raw in rawItems) {
      if (raw is Map) {
        final pid = raw['productId']?.toString().trim() ?? '';
        if (pid.isNotEmpty) {
          ids.add(pid);
          if (raw['pinned'] == true) {
            pinned.add(pid);
          }
        }
      }
    }
    return SurfaceManifestEntry(
      sectionEnabled: json['sectionEnabled'] != false,
      sectionOrder: (json['sectionOrder'] as num?)?.toInt() ?? 0,
      publishedVersion: (json['publishedVersion'] as num?)?.toInt() ?? 0,
      orderedProductIds: ids,
      pinnedProductIds: pinned,
    );
  }
}

/// Centralized storefront merchandising manifest controller.
/// Hydrates immediately from SharedPreferences, fetches lightweight manifest from
/// `/api/v1/merchandising/manifest`, and updates live on `merchandising:published` WS events.
class MerchandisingController extends ChangeNotifier {
  MerchandisingController._();
  static final MerchandisingController instance = MerchandisingController._();

  static const String _cacheKey = 'seller_website_merchandising_manifest_v1';

  Map<String, SurfaceManifestEntry> _surfaces = {};
  bool _initialized = false;
  bool _isFetching = false;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  Map<String, SurfaceManifestEntry> get surfaces => _surfaces;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _hydrateFromCache();
    _wsSub?.cancel();
    _wsSub = WebSocketService().merchandisingUpdates.listen((event) {
      final ev = event['event']?.toString() ?? '';
      if (ev == 'merchandising:published') {
        fetchManifest(forceRefresh: true);
      }
    });
    unawaited(fetchManifest());
  }

  Future<void> _hydrateFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _applyDecodedManifest(decoded, notify: true);
        }
      }
    } catch (_) {}
  }

  Future<void> fetchManifest({bool forceRefresh = false}) async {
    if (_isFetching && !forceRefresh) return;
    _isFetching = true;
    try {
      // Cache-bust only on an explicit refresh; normal loads may use the 60 s browser cache.
      final uri = Uri.parse(
        forceRefresh
            ? '${ApiEndpoints.baseUrl}${ApiEndpoints.merchandisingManifest}?_t=${DateTime.now().millisecondsSinceEpoch}'
            : '${ApiEndpoints.baseUrl}${ApiEndpoints.merchandisingManifest}',
      );
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (data is Map<String, dynamic>) {
          _applyDecodedManifest(data, notify: true);
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_cacheKey, jsonEncode(data));
          } catch (_) {}
        }
      }
    } catch (_) {
      // Keep cached / fallback ordering silently on transient network error
    } finally {
      _isFetching = false;
    }
  }

  void _applyDecodedManifest(Map<String, dynamic> data, {required bool notify}) {
    final rawSurfaces = data['surfaces'];
    if (rawSurfaces is! Map) return;
    final next = <String, SurfaceManifestEntry>{};
    rawSurfaces.forEach((k, v) {
      if (k != null && v is Map) {
        next[k.toString()] = SurfaceManifestEntry.fromJson(
          Map<String, dynamic>.from(v),
        );
      }
    });
    _surfaces = next;
    if (notify) {
      notifyListeners();
    }
  }

  bool isSectionEnabled(String surfaceKey) {
    final entry = _surfaces[surfaceKey];
    return entry == null ? true : entry.sectionEnabled;
  }

  static String normalizeBrandSlug(String raw) {
    final compact = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (compact.contains('ebs') || compact.contains('essential bio')) {
      return 'ebs-essential-bio-crop-science';
    }
    if (compact == 'bayer' ||
        compact == 'bayer cropscience ltd' ||
        compact == 'bayer crop science ltd') {
      return 'bayer';
    }
    if (compact == 'syngenta' || compact == 'syngenta india ltd') {
      return 'syngenta';
    }
    return compact
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'(^-|-$)'), '');
  }

  /// Applies published merchandising order for [surfaceKey] (or [fallbackKey]) to [candidates].
  /// - Preserves any items explicitly placed on the surface in exact admin order (even if added
  ///   via multi-placement from another category/collection when [allCatalog] is supplied).
  /// - Keeps unranked candidates in their existing relative order after ranked items.
  /// - Applies [ProductItem.sortInStockFirst] when [sortInStockFirst] is true.
  List<ProductItem> applyMerchandising(
    String surfaceKey,
    List<ProductItem> candidates, {
    String? fallbackKey,
    List<ProductItem>? allCatalog,
    bool sortInStockFirst = true,
  }) {
    final entry = _surfaces[surfaceKey] ?? (fallbackKey != null ? _surfaces[fallbackKey] : null);
    if (entry == null || entry.orderedProductIds.isEmpty) {
      return sortInStockFirst ? ProductItem.sortInStockFirst(candidates) : List<ProductItem>.from(candidates);
    }

    final byId = <String, ProductItem>{};
    if (allCatalog != null) {
      for (final p in allCatalog) {
        byId[p.id] = p;
      }
    }
    for (final p in candidates) {
      byId[p.id] = p;
    }

    final placed = <ProductItem>[];
    final seen = <String>{};
    for (final pid in entry.orderedProductIds) {
      final match = byId[pid];
      if (match != null && seen.add(match.id)) {
        placed.add(match);
      }
    }
    for (final p in candidates) {
      if (seen.add(p.id)) {
        placed.add(p);
      }
    }

    return sortInStockFirst ? ProductItem.sortInStockFirst(placed) : placed;
  }
}
