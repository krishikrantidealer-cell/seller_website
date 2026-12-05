class ApiEndpoints {
  /// Base URL for the backend API, configurable via `--dart-define=API_BASE_URL=https://...`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ebs-biocrop-backend-925275374871.asia-south1.run.app',
  );

  /// Authentication (OTP & Password)
  static const String sendOtp = '/api/v1/auth/otp/send';
  static const String verifyOtp = '/api/v1/auth/otp/verify';
  static const String refreshToken = '/api/v1/auth/token/refresh';
  static const String logout = '/api/v1/auth/logout';

  /// Categories (Public 3-tier hierarchy: Level 0, Level 1, Level 2)
  static const String categories = '/api/v1/categories';
  static String categoryById(String id) => '/api/v1/categories/$id';

  /// Products & Collections (Public storefront catalog)
  static const String products = '/api/v1/products';
  static String productById(String id) => '/api/v1/products/$id';
  static String productsByCategory(String categoryId) => '/api/v1/products/category/$categoryId';
  static const String productsSearch = '/api/v1/products/search';
  static const String technicalNames = '/api/v1/technical-names';
  static const String collections = '/api/v1/collections';
  static String collectionById(String id) => '/api/v1/collections/$id';
  static const String merchandisingManifest = '/api/v1/merchandising/manifest';
  static const String banners = '/api/v1/banners';

  /// Customer Cart, Wishlist & Orders
  static const String userProfile = '/api/v1/user/profile';
  static const String cart = '/api/v1/cart';
  static const String wishlist = '/api/v1/wishlist';
  static const String orders = '/api/v1/orders';
  static String orderById(String id) => '/api/v1/orders/$id';
  static String cancelOrder(String id) => '/api/v1/orders/$id/cancel';

  /// Shiprocket Logistics & Razorpay Payments
  static const String checkoutServiceability = '/api/v1/checkout/serviceability';
  static const String checkoutSummary = '/api/v1/checkout/summary';
  static const String checkoutInitiatePayment = '/api/v1/checkout/initiate-payment';
  static const String checkoutConfirmOrder = '/api/v1/checkout/confirm-order';
  static const String fastrrCheckoutToken = '/api/v1/fastrr/checkout/token';
  static const String fastrrCheckoutConfirm = '/api/v1/fastrr/checkout/confirm';
  static String checkoutTrack(String orderId) => '/api/v1/checkout/track/$orderId';

  /// Indian Location Lookups (States, Cities, 6-digit PIN)
  static const String indiaStates = '/api/v1/locations/india/states';
  static String indiaCities(String state) =>
      '/api/v1/locations/india/cities?state=${Uri.encodeQueryComponent(state)}';
  static String pincodeLookup(String pin) => '/api/v1/locations/pincode/$pin';
}
