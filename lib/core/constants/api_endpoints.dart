import '../network/api_client.dart';

/// ApiEndpoints holds all REST and WebSocket endpoint paths
/// conforming to MEEEM Delivery Network — Rider Mobile App API Doc (Part 1).
class ApiEndpoints {
  ApiEndpoints._();

  static String get baseUrl => ApiClient.riderApiBaseUrl;
  static String get socketUrl => ApiClient.currentEnvironment == AppEnvironment.staging
      ? 'wss://development.meeemsl.com/rider'
      : 'wss://www.meeemsl.com/rider';

  /// Dedicated SSL Socket.IO server on Port 443 SSL (no port :3001) for real-time GPS telemetry streaming.
  static String get telemetrySocketUrl => 'https://socket.meeemsl.com';

  // 1.2 Fallback Background Telemetry (REST API)
  static const String location = '/location';

  // Rider Online / Offline Operational Status & Telemetry Toggle
  static const String status = '/status';

  // 2. Rider Registration & OTP Verification
  static const String register = '/auth/register';
  static const String verifyRegistrationOtp = '/auth/verify-otp';
  static const String resendRegistrationOtp = '/auth/resend-otp';

  // 3. Rider Login & Session Lifecycle (including 2FA OTP login)
  static const String login = '/auth/login';
  static const String verify2fa = '/auth/verify-2fa';
  static const String resend2fa = '/auth/resend-2fa';
  static const String phoneOtpSend = '/auth/phone-otp/send-otp';
  static const String phoneOtpVerify = '/auth/phone-otp/verify-otp';
  static const String emailOtpSend = '/auth/email-otp/send-otp';
  static const String emailOtpVerify = '/auth/email-otp/verify-otp';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout'; // Note: Logout in Part 1 is DELETE /device-token

  // Part 2: Delivery Orders Retrieval, Acceptance, Milestones & Cancellation
  static const String orders = '/orders';
  static String singleOrder(String id) => '/orders/$id';
  static String acceptOrderAssignment(String id) => '/orders/$id/accept';
  static String rejectOrderOffer(String id) => '/orders/$id/reject';
  static String declineOrderOffer(String id) => '/orders/$id/decline';
  static String updateDeliveryStatus(String id) => '/orders/$id/status';
  
  // Part 6: Rider "My Revenue", Payment Ledger, Wallet & Payouts Engine
  static const String revenue = '/revenue';
  static const String balanceTransactions = '/balance-transactions';
  static const String payoutRequests = '/payout-requests';

  // Daily, Weekly, Monthly & Custom Date Range Delivery Stats
  static const String deliveryStats = '/delivery-stats';

  /// Whitelist of endpoints strictly specified in MOBILE_RIDER_APP_API_DOC (Part 1)
  static const Set<String> part1Endpoints = {
    // Part 2: 1.2 Telemetry Fallback (also in Part 1)
    location,
    // Rider Online / Offline Operational Status
    status,
    // 2. Rider Registration & OTP Verification
    register,
    verifyRegistrationOtp,
    resendRegistrationOtp,
    // 3. Rider Login & Session Lifecycle
    login,
    verify2fa,
    resend2fa,
    phoneOtpSend,
    phoneOtpVerify,
    refreshToken,
    // 4. Forgot & Reset Password Flow
    forgotPasswordSendOtp,
    forgotPasswordReset,
    // 5. First-Time Onboarding Flow
    onboarding,
    // 6. Rider Profile Management
    riderProfile,
    // 7. Rider Settings & Preferences
    settings,
    // 8. Delivery Zones & Hierarchical Locations
    zones,
    // 9. Multi-Device Push Token Management
    deviceToken,
  };

  /// Normalizes a request path for whitelist verification.
  static String normalizePath(String path) {
    var cleanPath = path;
    if (cleanPath.contains('?')) {
      cleanPath = cleanPath.split('?').first;
    }
    final uri = Uri.tryParse(cleanPath);
    if (uri != null && uri.hasScheme) {
      cleanPath = uri.path;
    }
    if (cleanPath.length > 1 && cleanPath.endsWith('/')) {
      cleanPath = cleanPath.substring(0, cleanPath.length - 1);
    }
    const prefix = '/mobileapi/rider';
    if (cleanPath.startsWith(prefix)) {
      cleanPath = cleanPath.substring(prefix.length);
    }
    if (!cleanPath.startsWith('/')) {
      cleanPath = '/$cleanPath';
    }
    return cleanPath;
  }

  /// Returns true ONLY if the given [path] is documented in MOBILE_RIDER_APP_API_DOC (Part 1).
  static bool isPart1Endpoint(String path) {
    final cleanPath = normalizePath(path);
    return part1Endpoints.contains(cleanPath);
  }

  /// Returns true if [path] is documented in Part 2 (Delivery Orders Retrieval, Acceptance, Milestones & Reassignment)
  static bool isPart2Endpoint(String path) {
    final cleanPath = normalizePath(path);
    if (cleanPath == location) return true;
    if (cleanPath == status) return true;
    if (cleanPath == orders) return true;
    const legacySubpaths = {'/active', '/incoming', '/accept', '/decline', '/history', '/status/update'};
    for (final legacy in legacySubpaths) {
      if (cleanPath == '$orders$legacy' || cleanPath.startsWith('$orders$legacy/')) {
        return false;
      }
    }
    // Part 2 dynamic paths: /orders/:id, /orders/:id/accept, /orders/:id/reject, /orders/:id/decline, /orders/:id/status
    final regExp = RegExp(r'^/orders/[^/]+(/(accept|reject|decline|status))?$');
    return regExp.hasMatch(cleanPath);
  }

  /// Returns true if [path] is documented in Part 6 (Rider My Revenue, Balance Ledger & Payout Requests)
  static bool isPart6Endpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == revenue ||
        cleanPath == balanceTransactions ||
        cleanPath == payoutRequests;
  }

  /// Returns true if [path] is documented in Part 8 (Rider Mobile App — Dispatch, Acceptance, Lifecycle & Cancellation API)
  static bool isPart8Endpoint(String path) {
    final cleanPath = normalizePath(path);
    final regExp = RegExp(r'^/orders/[^/]+/(accept|reject|decline|status)$');
    return regExp.hasMatch(cleanPath);
  }

  // Legal: Rider Terms & Conditions and Privacy Policy
  static const String terms = '/terms';

  /// Returns true if [path] is the legal terms & privacy policy endpoint
  static bool isLegalEndpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == terms;
  }

  // Shared Partner & v1 Notifications Endpoints (Cross-Role)
  static const String partnerPaymentChangeRequest = '/mobileapi/partner/payment-change-request';
  static const String v1Notifications = '/mobileapi/v1/notifications';
  static const String v1NotificationsUnreadCount = '/mobileapi/v1/notifications/unread-count';

  static String get partnerPaymentChangeRequestUrl =>
      '${ApiClient.currentBaseUrl}$partnerPaymentChangeRequest';
  static String get v1NotificationsUrl =>
      '${ApiClient.currentBaseUrl}$v1Notifications';
  static String get v1NotificationsUnreadCountUrl =>
      '${ApiClient.currentBaseUrl}$v1NotificationsUnreadCount';

  /// Returns true if [path] is a shared Partner endpoint (/mobileapi/partner/*)
  static bool isPartnerEndpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == partnerPaymentChangeRequest;
  }

  /// Returns true if [path] is a v1 Notifications endpoint (/mobileapi/v1/notifications*)
  static bool isV1NotificationsEndpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == v1Notifications || cleanPath == v1NotificationsUnreadCount;
  }

  /// Returns true if [path] is a Rider Email OTP endpoint (/auth/email-otp/*)
  static bool isEmailOtpEndpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == emailOtpSend || cleanPath == emailOtpVerify;
  }

  /// Returns true if [path] is documented in the Delivery Stats API (/delivery-stats)
  static bool isDeliveryStatsEndpoint(String path) {
    final cleanPath = normalizePath(path);
    return cleanPath == deliveryStats;
  }

  /// Returns true if [path] is documented in Part 1, Part 2, Part 6, Part 8, Delivery Stats, Email OTP, Legal, Partner, or v1 Notifications endpoints.
  static bool isDocumentedEndpoint(String path) {
    return isPart1Endpoint(path) ||
        isPart2Endpoint(path) ||
        isPart6Endpoint(path) ||
        isPart8Endpoint(path) ||
        isDeliveryStatsEndpoint(path) ||
        isEmailOtpEndpoint(path) ||
        isLegalEndpoint(path) ||
        isPartnerEndpoint(path) ||
        isV1NotificationsEndpoint(path);
  }

  // 4. Forgot & Reset Password
  static const String forgotPasswordSendOtp = '/auth/forgot-password/send-otp';
  static const String forgotPasswordReset = '/auth/forgot-password/reset';

  // Compatibility aliases
  static const String loginWithPassword = login;
  static const String verifyOtp = verifyRegistrationOtp;
  static const String forgotPassword = forgotPasswordSendOtp;
  static const String resetPassword = forgotPasswordReset;

  // 5. First-Time Onboarding Flow
  static const String onboarding = '/onboarding';

  // 6. Rider Profile Management
  static const String riderProfile = '/profile';
  static const String updateProfile = '/profile'; // PATCH

  // 7. Rider Settings & Preferences
  static const String settings = '/settings'; // GET and POST

  // 8. Delivery Zones & Hierarchical Locations
  static const String zones = '/zones';

  // 9. Multi-Device Push Token Management
  static const String deviceToken = '/device-token'; // POST and DELETE

  // Legacy/Additional Profile & Documents endpoints
  static const String uploadDocument = '/profile/documents/upload';
  static const String getDocuments = '/profile/documents';
  static const String operatingZones = '/profile/operating-zones';
  static const String updateVehicle = '/profile/vehicle/update';

  // Dashboard & Status
  static const String dashboardSummary = '/dashboard/summary';
  static const String toggleOnline = status;
  static const String updateLocation = '/rider/location/update';

  // Orders
  static const String activeOrders = '/orders/active';
  static const String incomingOrder = '/orders/incoming';
  static const String acceptOrder = '/orders/accept';
  static const String declineOrder = '/orders/decline';
  static const String updateOrderStatus = '/orders/status/update';
  static const String orderHistory = '/orders/history';
  static const String orderDetails = '/orders/details';
  static const String uploadProof = '/orders/delivery-proof';

  // Earnings
  static const String earningsBreakdown = '/earnings/breakdown';
  static const String requestPayout = '/earnings/payout/request';
  static const String payoutHistory = '/earnings/payout/history';
  static const String payoutInfo = '/earnings/payout/info';

  // Notifications
  static const String notifications = '/notifications';
  static const String markNotificationRead = '/notifications/read';
}
