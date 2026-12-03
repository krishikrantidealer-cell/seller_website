import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../constants/api_endpoints.dart';

class PincodeLookupResult {
  final String state;
  final String primaryCity;
  final List<String> cities;

  const PincodeLookupResult({
    required this.state,
    required this.primaryCity,
    required this.cities,
  });
}

/// Resolves Indian States, Cities (instantly from bundled asset + backend),
/// and 6-digit PIN codes with fast timeout fallback.
class IndiaLocationHelper {
  static const List<String> fallbackStates = [
    'Andaman and Nicobar Islands',
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chandigarh',
    'Chhattisgarh',
    'Dadra and Nagar Haveli and Daman and Diu',
    'Delhi',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jammu and Kashmir',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Ladakh',
    'Lakshadweep',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Puducherry',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
  ];

  static List<String>? _cachedStates;
  static final Map<String, List<String>> _cachedCitiesByState = {};
  static bool _assetLoaded = false;

  static List<String> get states => _cachedStates ?? fallbackStates;

  static Future<void> _ensureAssetLoaded() async {
    if (_assetLoaded) return;
    _assetLoaded = true;
    try {
      final raw = await rootBundle.loadString('assets/data/india_states_cities.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final loadedStates = <String>[];
        decoded.forEach((key, val) {
          final stateName = key.toString().trim();
          if (stateName.isEmpty) return;
          loadedStates.add(stateName);
          if (val is List) {
            final cities = val
                .map((e) => e?.toString().trim() ?? '')
                .where((e) => e.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
            _cachedCitiesByState[stateName] = cities;
          }
        });
        loadedStates.sort();
        if (loadedStates.isNotEmpty) {
          _cachedStates = loadedStates;
        }
      }
    } catch (_) {}
  }

  static Future<List<String>> fetchStates() async {
    await _ensureAssetLoaded();
    if (_cachedStates != null && _cachedStates!.isNotEmpty) {
      return _cachedStates!;
    }
    return fallbackStates;
  }

  static Future<List<String>> fetchCitiesForState(
    String state, {
    List<String> extraCities = const [],
  }) async {
    await _ensureAssetLoaded();
    final normState = normalizeState(state);
    if (normState.isEmpty) return [];

    List<String>? cached = _cachedCitiesByState[normState];
    if (cached == null || cached.isEmpty) {
      try {
        final uri = Uri.parse(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.indiaCities(normState)}',
        );
        final response = await http
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 4));
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          final data = decoded is Map ? decoded['data'] : null;
          if (data is List) {
            final parsed = data
                .map((e) => e?.toString().trim() ?? '')
                .where((e) => e.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
            if (parsed.isNotEmpty) {
              _cachedCitiesByState[normState] = parsed;
              cached = parsed;
            }
          }
        }
      } catch (_) {}
    }

    final merged = <String>{...(cached ?? const <String>[])};
    for (final c in extraCities) {
      final t = c.trim();
      if (t.isNotEmpty && t.toLowerCase() != 'na') {
        merged.add(t);
      }
    }
    return merged.toList()..sort();
  }

  static String normalizeState(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    for (final state in states) {
      if (state.toLowerCase() == lower) return state;
    }
    if (lower.contains('delhi')) return 'Delhi';
    if (lower.contains('jammu')) return 'Jammu and Kashmir';
    if (lower.contains('andaman')) return 'Andaman and Nicobar Islands';
    if (lower.contains('dadra') || lower.contains('daman') || lower.contains('diu')) {
      return 'Dadra and Nagar Haveli and Daman and Diu';
    }
    if (lower == 'orissa') return 'Odisha';
    if (lower == 'pondicherry') return 'Puducherry';
    return trimmed;
  }

  static Future<PincodeLookupResult?> lookupPincode(String pincode) async {
    await _ensureAssetLoaded();
    final clean = pincode.trim();
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(clean)) {
      return null;
    }
    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}${ApiEndpoints.pincodeLookup(clean)}');
      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map ? decoded['data'] : null;
        if (data is Map) {
          final resolvedState = normalizeState(data['state']?.toString() ?? '');
          final primaryCity = (data['primaryCity']?.toString() ?? '').trim();
          final rawCities = data['cities'];
          final cities = rawCities is List
              ? rawCities.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty).toList()
              : <String>[];

          if (resolvedState.isNotEmpty) {
            final merged = await fetchCitiesForState(resolvedState, extraCities: cities);
            return PincodeLookupResult(
              state: resolvedState,
              primaryCity: primaryCity.isNotEmpty ? primaryCity : (merged.isNotEmpty ? merged.first : ''),
              cities: merged.isNotEmpty ? merged : cities,
            );
          }
        }
      }
    } catch (_) {}

    try {
      final postUri = Uri.parse('https://api.postalpincode.in/pincode/$clean');
      final postResp = await http.get(postUri).timeout(const Duration(seconds: 3));
      if (postResp.statusCode != 200) return null;
      final decoded = jsonDecode(postResp.body);
      if (decoded is! List || decoded.isEmpty) return null;
      final first = decoded.first;
      if (first is! Map || first['Status'] != 'Success') return null;
      final offices = first['PostOffice'];
      if (offices is! List || offices.isEmpty) return null;

      String resolvedState = '';
      String primaryCity = '';
      final extraCities = <String>{};

      for (final po in offices) {
        if (po is! Map) continue;
        final st = normalizeState(po['State']?.toString() ?? '');
        if (resolvedState.isEmpty && st.isNotEmpty) resolvedState = st;
        final district = (po['District']?.toString() ?? '').trim();
        final block = (po['Block']?.toString() ?? '').trim();
        if (district.isNotEmpty && district.toLowerCase() != 'na') {
          if (primaryCity.isEmpty) primaryCity = district;
          extraCities.add(district);
        }
        if (block.isNotEmpty && block.toLowerCase() != 'na') {
          extraCities.add(block);
        }
      }

      if (resolvedState.isEmpty) return null;
      if (primaryCity.isEmpty && extraCities.isNotEmpty) {
        primaryCity = extraCities.first;
      }
      final merged = await fetchCitiesForState(resolvedState, extraCities: extraCities.toList());
      return PincodeLookupResult(
        state: resolvedState,
        primaryCity: primaryCity,
        cities: merged.isNotEmpty ? merged : extraCities.toList()..sort(),
      );
    } catch (_) {
      return null;
    }
  }
}
