import 'dart:js_interop';
import 'package:flutter/widgets.dart';

@JS('window.history.replaceState')
external void _historyReplaceState(JSAny? data, String unused, String url);

@JS('window.history.pushState')
external void _historyPushState(JSAny? data, String unused, String url);

@JS('window.addEventListener')
external void _addWindowListener(String type, JSFunction listener);

@JS('window.ebsDismissShell')
external JSFunction? get _ebsDismissShellFn;

class WebUrlHelper {
  static VoidCallback? onRouteChanged;
  static final List<String> _routeStack = ['/'];
  static String _capturedInitialPath = '/';
  static bool _capturedFastrrRedirect = false;
  static bool _capturedFastrrSuccess = false;
  static bool _captured = false;
  static bool _popStateAttached = false;
  static bool _isHandlingPopState = false;
  static GlobalKey<NavigatorState>? _navigatorKey;

  static void attachNavigator(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    if (_popStateAttached) return;
    _popStateAttached = true;
    try {
      _addWindowListener(
        'popstate',
        ((JSAny? _) {
          final nav = _navigatorKey?.currentState;
          if (nav != null && nav.canPop()) {
            _isHandlingPopState = true;
            nav.maybePop().whenComplete(() {
              _isHandlingPopState = false;
            });
          }
        }).toJS,
      );
    } catch (_) {}
  }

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
      _applyUrl(norm, preserveQuery: true);
    }
  }

  static void pushRoute(String route) {
    final norm = _normalize(route);
    if (_routeStack.isEmpty || _routeStack.last != norm) {
      _routeStack.add(norm);
    }
    _applyUrl(norm, push: true);
  }

  static void replaceCurrentRoute(String route) {
    final norm = _normalize(route);
    if (_routeStack.isEmpty) {
      _routeStack.add(norm);
    } else {
      _routeStack[_routeStack.length - 1] = norm;
    }
    _applyUrl(norm, push: false, preserveQuery: true);
  }

  static void popRoute(String route) {
    final norm = _normalize(route);
    final idx = _routeStack.lastIndexOf(norm);
    if (idx > 0) {
      _routeStack.removeAt(idx);
    }
    if (_isHandlingPopState) return;
    _applyUrl(_routeStack.isNotEmpty ? _routeStack.last : '/');
  }

  static void clearQueryParams() {
    _routeStack
      ..clear()
      ..add('/');
    _applyUrl('/');
  }

  static void dismissLoadingShell() {
    try {
      _ebsDismissShellFn?.callAsFunction();
    } catch (_) {}
  }

  static String _normalize(String route) {
    final clean = route.trim();
    if (clean.isEmpty || clean == '/') return '/';
    return clean.startsWith('/') ? clean : '/$clean';
  }

  static void _applyUrl(String route, {bool push = false, bool preserveQuery = false}) {
    var target = route == '/' ? '/' : route;
    if (preserveQuery && !target.contains('?')) {
      final q = Uri.base.query;
      if (q.isNotEmpty &&
          !Uri.base.queryParameters.containsKey('oid') &&
          !Uri.base.queryParameters.containsKey('ost')) {
        target = '$target?$q';
      }
    }
    try {
      if (push) {
        _historyPushState(null, '', target);
      } else {
        _historyReplaceState(null, '', target);
      }
      onRouteChanged?.call();
    } catch (_) {}
  }
}
