import 'package:flutter/widgets.dart';

class WebUrlHelper {
  static VoidCallback? onRouteChanged;
  static void captureInitialUrl() {}
  static void attachNavigator(GlobalKey<NavigatorState> navigatorKey) {}
  static String get initialRoutePath => '/';
  static bool get hasFastrrRedirect => false;
  static bool get isFastrrSuccess => false;
  static void setBaseRoute(String route) {}
  static void pushRoute(String route) {}
  static void replaceCurrentRoute(String route) {}
  static void popRoute(String route) {}
  static void clearQueryParams() {}
  static void dismissLoadingShell() {}
}
