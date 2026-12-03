import 'dart:js_interop';

@JS('window.history.replaceState')
external void _historyReplaceState(JSAny? data, String unused, String url);

class WebUrlHelper {
  static final List<String> _routeStack = ['/'];

  static String get initialRoutePath {
    final uri = Uri.base;
    final frag = uri.fragment.trim();
    if (frag.isNotEmpty) {
      return frag.startsWith('/') ? frag : '/$frag';
    }
    final path = uri.path.trim();
    return path.isEmpty ? '/' : path;
  }

  static bool get hasFastrrRedirect {
    final q = Uri.base.queryParameters;
    return q.containsKey('oid') || q.containsKey('ost');
  }

  static bool get isFastrrSuccess {
    final ost = Uri.base.queryParameters['ost']?.trim().toUpperCase() ?? '';
    return ost == 'SUCCESS';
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
