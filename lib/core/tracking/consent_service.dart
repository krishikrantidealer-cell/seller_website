import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cookie_interop_stub.dart' if (dart.library.js_interop) 'cookie_interop_web.dart';

class ConsentService extends ChangeNotifier {
  static final ConsentService instance = ConsentService._();
  ConsentService._();

  static const String _prefKey = 'ebs_marketing_consent_v1';
  bool _decided = false;
  bool _marketingGranted = false;

  bool get isDecided => _decided;
  bool get isMarketingGranted => _marketingGranted;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_prefKey)) {
        _decided = true;
        _marketingGranted = prefs.getBool(_prefKey) ?? false;
        updateGtmConsent(_marketingGranted);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setMarketingConsent(bool granted) async {
    _decided = true;
    _marketingGranted = granted;
    updateGtmConsent(granted);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, granted);
    } catch (_) {}
  }
}
