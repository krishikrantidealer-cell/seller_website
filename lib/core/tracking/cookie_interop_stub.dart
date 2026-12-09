String getInitialLandingUrl() => '';
String getInitialReferrer() => '';
String? readBrowserCookie(String name) => null;
void writeFirstPartyCookie(String name, String value, int maxAgeDays) {}
void pushDataLayerEvent(Map<String, dynamic> event) {}
void trackMetaPixelEvent(String eventName, Map<String, dynamic> params, String eventId) {}
void trackGaEvent(String eventName, Map<String, dynamic> params) {}
void updateGtmConsent(bool granted) {}
void registerLeaveBeacon(String url, String sessionId) {}
String getCurrentBrowserPath() => '/';
