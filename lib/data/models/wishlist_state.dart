import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/tracking/attribution_service.dart';
import 'catalog_models.dart';

/// Centralized state controller for user liked/wishlist items with local persistence.
class WishlistController extends ChangeNotifier {
  static final WishlistController instance = WishlistController._internal();
  static const String _storageKey = 'ebs_wishlist_items_v1';

  WishlistController._internal() {
    _hydrateFromStorage();
  }

  final Map<String, ProductItem> _items = {};

  List<ProductItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  int get totalCount => _items.length;

  bool _hasLocalMutation = false;

  bool isLiked(String productId) => _items.containsKey(productId);

  Future<void> _hydrateFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_hasLocalMutation) return;
      final raw = prefs.getString(_storageKey);
      if (_hasLocalMutation) return;
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final entry in decoded) {
        if (entry is Map) {
          final item = ProductItem.fromPublicJson(Map<String, dynamic>.from(entry));
          if (item.id.isNotEmpty) {
            _items[item.id] = item;
          }
        }
      }
      if (_items.isNotEmpty) {
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_items.values.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  /// Toggles wishlist status for a product. Returns true if added, false if removed.
  bool toggleWishlist(ProductItem product) {
    _hasLocalMutation = true;
    if (_items.containsKey(product.id)) {
      _items.remove(product.id);
      notifyListeners();
      _persistToStorage();
      return false;
    } else {
      _items[product.id] = product;
      AttributionService.instance.trackAddToWishlist(
        contentId: product.id,
        contentName: product.title,
        value: product.displayRate,
      );
      notifyListeners();
      _persistToStorage();
      return true;
    }
  }

  void add(ProductItem product) {
    _hasLocalMutation = true;
    if (!_items.containsKey(product.id)) {
      _items[product.id] = product;
      notifyListeners();
      _persistToStorage();
    }
  }

  void remove(String productId) {
    _hasLocalMutation = true;
    if (_items.remove(productId) != null) {
      notifyListeners();
      _persistToStorage();
    }
  }

  void clear() {
    _hasLocalMutation = true;
    if (_items.isNotEmpty) {
      _items.clear();
      notifyListeners();
      _persistToStorage();
    }
  }
}
