/// AppConstants defines system-wide constants.
class AppConstants {
  AppConstants._();

  // Storage Keys
  static const String tokenKey = 'rider_auth_token';
  static const String refreshTokenKey = 'rider_refresh_token';
  static const String riderProfileKey = 'rider_profile_data';
  static const String userProfileKey = 'rider_user_data';
  static const String registeredDeviceIdKey = 'device_hardware_uuid';
  static const String devicePushTokenKey = 'rider_fcm_device_token';
  static const String isOnlineKey = 'rider_is_online';
  static const String isDarkModeKey = 'app_dark_mode';
  static const String offlineQueueKey = 'offline_order_queue';
  static const String operatingZonesKey = 'rider_operating_zones';
  static const String payoutInfoKey = 'rider_payout_info';
  static const String activeOrderKey = 'rider_active_order_cache';
  static const String orderHistoryKey = 'rider_order_history_cache';
  static const String dashboardSummaryCacheKey = 'rider_dashboard_summary_cache';
  static const String deliveryStatsCacheKey = 'rider_delivery_stats_cache';
  static const String revenueCacheKey = 'rider_revenue_cache';
  static const String balanceLedgerCacheKey = 'rider_balance_ledger_cache';
  static const String payoutStatusCacheKey = 'rider_payout_status_cache';

  // Mobile Client Security Authentication Header
  // Can be overridden at build time via --dart-define=MEEEM_MOBILE_APP_TOKEN=<secret>
  static const String mobileAppTokenHeader = 'x-meeem-app-token';
  static const String mobileAppToken = String.fromEnvironment(
    'MEEEM_MOBILE_APP_TOKEN',
    defaultValue: 'meeem_mobile_token_9e7a4b2c1d8f3056',
  );

  // Default Localization & Supported Country Codes (+232 Sierra Leone, +91 India ONLY)
  static const String defaultCountryCode = '+232';
  static const List<String> supportedCountryCodes = ['+232', '+91'];

  // Optional Device Telemetry Headers (Registration / Auth Audit)
  static const String platformHeader = 'x-platform';
  static const String appVersionHeader = 'x-app-version';
  static const String deviceIdHeader = 'x-device-id';

  // Timers & Timeouts
  static const int incomingOrderTimeoutSeconds = 60;
  static const int otpResendSeconds = 60;
  static const int otpLockoutSeconds = 900; // 15 minutes after 5 failed OTP attempts
  static const int locationUpdateIntervalSeconds = 10;
  static const int connectionTimeoutMs = 15000;
  static const int receiveTimeoutMs = 15000;

  // Mock Settings
  static const bool useMockApi = false; // Connect to live backend server
}
