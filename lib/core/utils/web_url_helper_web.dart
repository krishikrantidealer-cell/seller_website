import 'dart:js_interop';

@JS('window.history.replaceState')
external void _historyReplaceState(JSAny? data, String unused, String url);

class WebUrlHelper {
  static final List<String> _routeStack = ['/'];
  static String _capturedInitialPath = '/';
  static bool _capturedFastrrRedirect = false;
  static bool _capturedFastrrSuccess = false;
  static bool _captured = false;

  /// Must be called at the very start of main() BEFORE runApp(), because
  /// Flutter Web's MaterialApp Navigator resets window.location to '/' on boot.
  static void captureInitialUrl() {
    if (_captured) return;
    _captured = true;
    final uri = Uri.base;
    final q = uri.queryParameters;
    _capturedFastrrRedirect = q.containsKey('oid') || q.containsKey('ost');
    _capturedFastrrSuccess = (q['ost']?.trim().toUpperCase() ?? '') == 'SUCCESS';

    final frag = uri.fragment.trim();
    if (frag.isNotEmpty) {
      _capturedInitialPath = frag.startsWith('/') ? frag : '/$frag';
    } else {
      final path = uri.path.trim();
      _capturedInitialPath = path.isEmpty ? '/' : path;
    }
  }

  static String get initialRoutePath {
    captureInitialUrl();
    return _capturedInitialPath;
  }

  static bool get hasFastrrRedirect {
    captureInitialUrl();
    return _capturedFastrrRedirect;
  }

  static bool get isFastrrSuccess {
    captureInitialUrl();
    return _capturedFastrrSuccess;
  }

  static void setBaseRoute(String route) {
    final norm = _normalize(route);
    if (_routeStack.isEmpty) {
      _routeStack.add(norm);
    } else {
      _routeStack[0] = norm;
    }
    if (_routeStack.length == 1) {
      _applyUrl(norm);
    }
  }

  static void pushRoute(String route) {
    final norm = _normalize(route);
    if (_routeStack.isEmpty || _routeStack.last != norm) {
      _routeStack.add(norm);
    }
    _applyUrl(norm);
  }

  static void popRoute(String route) {
    final norm = _normalize(route);
    final idx = _routeStack.lastIndexOf(norm);
    if (idx > 0) {
      _routeStack.removeAt(idx);
    }
    _applyUrl(_routeStack.isNotEmpty ? _routeStack.last : '/');
  }

  static void clearQueryParams() {
    _routeStack
      ..clear()
      ..add('/');
    _applyUrl('/');
  }

  static String _normalize(String route) {
    final clean = route.trim();
    if (clean.isEmpty || clean == '/') return '/';
    return clean.startsWith('/') ? clean : '/$clean';
  }

  static void _applyUrl(String route) {
    final target = route == '/' ? '/' : '/#$route';
    try {
      _historyReplaceState(null, '', target);
    } catch (_) {}
  }
}
