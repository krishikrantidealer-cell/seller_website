import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

String getInitialLandingUrl() {
  try {
    final captured = globalContext.getProperty('__EBS_INITIAL_URL__'.toJS);
    if (captured != null && captured.isA<JSString>()) {
      final s = (captured as JSString).toDart;
      if (s.isNotEmpty) return s;
    }
    final loc = globalContext.getProperty('location'.toJS);
    if (loc != null && loc.isA<JSObject>()) {
      final href = (loc as JSObject).getProperty('href'.toJS);
      if (href != null && href.isA<JSString>()) return (href as JSString).toDart;
    }
  } catch (_) {}
  return '';
}

String getInitialReferrer() {
  try {
    final captured = globalContext.getProperty('__EBS_INITIAL_REFERRER__'.toJS);
    if (captured != null && captured.isA<JSString>()) {
      return (captured as JSString).toDart;
    }
  } catch (_) {}
  return '';
}

String? readBrowserCookie(String name) {
  try {
    final res = globalContext.callMethod('ebsReadCookie'.toJS, name.toJS);
    if (res != null && res.isA<JSString>()) {
      final s = (res as JSString).toDart;
      return s.isEmpty ? null : s;
    }
  } catch (_) {}
  return null;
}

void writeFirstPartyCookie(String name, String value, int maxAgeDays) {
  try {
    globalContext.callMethod('ebsWriteCookie'.toJS, name.toJS, value.toJS, maxAgeDays.toJS);
  } catch (_) {}
}

void pushDataLayerEvent(Map<String, dynamic> event) {
  try {
    globalContext.callMethod('ebsPushDataLayer'.toJS, jsonEncode(event).toJS);
  } catch (_) {}
}

void trackMetaPixelEvent(String eventName, Map<String, dynamic> params, String eventId) {
  try {
    globalContext.callMethod(
      'ebsTrackMetaEvent'.toJS,
      eventName.toJS,
      jsonEncode(params).toJS,
      eventId.toJS,
    );
  } catch (_) {}
}

void trackGaEvent(String eventName, Map<String, dynamic> params) {
  try {
    globalContext.callMethod(
      'ebsTrackGaEvent'.toJS,
      eventName.toJS,
      jsonEncode(params).toJS,
    );
  } catch (_) {}
}

void updateGtmConsent(bool granted) {
  try {
    globalContext.callMethod('ebsUpdateConsent'.toJS, granted.toJS);
  } catch (_) {}
}

void registerLeaveBeacon(String url, String sessionId) {
  try {
    globalContext.callMethod('ebsRegisterLeaveBeacon'.toJS, url.toJS, sessionId.toJS);
  } catch (_) {}
}

String getCurrentBrowserPath() {
  try {
    final loc = globalContext.getProperty('location'.toJS);
    if (loc != null && loc.isA<JSObject>()) {
      final hash = (loc as JSObject).getProperty('hash'.toJS);
      if (hash != null && hash.isA<JSString>()) {
        final h = (hash as JSString).toDart.trim();
        if (h.startsWith('#/')) return h.substring(1);
      }
      final path = loc.getProperty('pathname'.toJS);
      if (path != null && path.isA<JSString>()) {
        final s = (path as JSString).toDart.trim();
        if (s.isNotEmpty) return s;
      }
    }
  } catch (_) {}
  return '/';
}
