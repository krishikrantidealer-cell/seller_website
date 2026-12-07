import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import 'language_controller.dart';

/// Translates dynamic backend catalog strings (product titles, descriptions,
/// categories, collections, technical names) on-demand via `/api/v1/translate/batch`
/// with 50ms micro-batching and persistent localStorage caching per language.
class DynamicTranslationService extends ChangeNotifier {
  DynamicTranslationService._() {
    LanguageController.instance.addListener(_onLanguageChanged);
    _loadCacheForLang(LanguageController.instance.current.code);
  }

  static final DynamicTranslationService instance = DynamicTranslationService._();

  final Map<String, Map<String, String>> _cacheByLang = {};
  final Set<String> _loadedLangs = {};
  final Set<String> _pendingTexts = {};
  final Set<String> _inFlightTexts = {};
  final Set<String> _failedTexts = {};
  final Map<String, int> _retryCounts = {};
  int _langGeneration = 0;
  Timer? _flushTimer;

  bool get isTranslating =>
      LanguageController.instance.current.code != 'en' &&
      (_pendingTexts.isNotEmpty || _inFlightTexts.isNotEmpty);

  void _onLanguageChanged() {
    final code = LanguageController.instance.current.code;
    _langGeneration++;
    _pendingTexts.clear();
    _inFlightTexts.clear();
    _failedTexts.clear();
    _retryCounts.clear();
    _flushTimer?.cancel();
    if (code != 'en') {
      _loadCacheForLang(code);
    }
    notifyListeners();
  }

  Future<void> _loadCacheForLang(String lang) async {
    if (lang == 'en' || _loadedLangs.contains(lang)) return;
    _loadedLangs.add(lang);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('ebs_dyn_tr_${lang}_v1');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final map = _cacheByLang.putIfAbsent(lang, () => {});
          decoded.forEach((k, v) {
            if (k != null && v != null) {
              map[k.toString()] = v.toString();
            }
          });
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> _persistCacheForLang(String lang) async {
    try {
      final map = _cacheByLang[lang];
      if (map == null || map.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      // Keep cache bounded to ~1500 most recent entries per language
      final entries = map.entries.toList();
      final trimmed = entries.length > 1500
          ? Map.fromEntries(entries.sublist(entries.length - 1500))
          : map;
      await prefs.setString('ebs_dyn_tr_${lang}_v1', jsonEncode(trimmed));
    } catch (_) {}
  }

  /// Synchronously returns the cached translation for [text] in the active
  /// language, or queues [text] for the next micro-batched API call and returns [text].
  String translateSync(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return text;
    final lang = LanguageController.instance.current.code;
    if (lang == 'en') return text;

    final langMap = _cacheByLang[lang];
    final cached = langMap?[clean];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    if (!_inFlightTexts.contains(clean) &&
        !_pendingTexts.contains(clean) &&
        !_failedTexts.contains(clean)) {
      final wasIdle = !isTranslating;
      _pendingTexts.add(clean);
      _scheduleFlush();
      if (wasIdle) {
        WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
      }
    }
    return text;
  }

  void _scheduleFlush() {
    if (_flushTimer?.isActive == true) return;
    _flushTimer = Timer(const Duration(milliseconds: 60), _flushBatch);
  }

  Future<void> _flushBatch() async {
    final lang = LanguageController.instance.current.code;
    if (lang == 'en' || _pendingTexts.isEmpty) {
      _pendingTexts.clear();
      return;
    }

    final requestGen = _langGeneration;
    final batch = _pendingTexts.take(18).toList();
    _pendingTexts.removeAll(batch);
    _inFlightTexts.addAll(batch);

    if (_pendingTexts.isNotEmpty) {
      _scheduleFlush();
    }

    var succeeded = false;
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/translate/batch');
      final response = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'targetLang': lang,
              'texts': batch,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (requestGen != _langGeneration) return;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        succeeded = true;
        final decoded = jsonDecode(response.body);
        final data = decoded is Map ? decoded['data'] : null;
        if (data is Map) {
          final map = _cacheByLang.putIfAbsent(lang, () => {});
          final returnedKeys = <String>{};
          bool changed = false;
          data.forEach((k, v) {
            if (k != null && v != null) {
              final ks = k.toString();
              final vs = v.toString();
              if (vs.isNotEmpty) {
                map[ks] = vs;
                returnedKeys.add(ks);
                changed = true;
              }
            }
          });
          // Mark any unreturned keys as failed for this language session to prevent infinite re-queuing.
          for (final item in batch) {
            if (!returnedKeys.contains(item) && !(map[item]?.isNotEmpty ?? false)) {
              _failedTexts.add(item);
            }
          }
          if (changed) {
            notifyListeners();
            _persistCacheForLang(lang);
          }
        } else {
          _markFailedOrRetry(batch);
        }
      } else {
        _markFailedOrRetry(batch);
      }
    } catch (_) {
      if (requestGen == _langGeneration && !succeeded) {
        _markFailedOrRetry(batch);
      }
    } finally {
      if (requestGen == _langGeneration) {
        _inFlightTexts.removeAll(batch);
        notifyListeners();
      }
    }
  }

  void _markFailedOrRetry(List<String> batch) {
    for (final item in batch) {
      final count = (_retryCounts[item] ?? 0) + 1;
      _retryCounts[item] = count;
      if (count >= 3) {
        _failedTexts.add(item);
      } else {
        _pendingTexts.add(item);
      }
    }
    if (_pendingTexts.isNotEmpty) {
      _scheduleFlush();
    }
  }
}

/// Drop-in Text widget for dynamic backend strings (product titles, categories,
/// collections, descriptions) that automatically translates when the user switches language.
class TrText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool softWrap;

  const TrText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LanguageController.instance,
        DynamicTranslationService.instance,
      ]),
      builder: (context, _) {
        final translated = DynamicTranslationService.instance.translateSync(text);
        return Text(
          translated,
          style: style,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
          softWrap: softWrap,
        );
      },
    );
  }
}
