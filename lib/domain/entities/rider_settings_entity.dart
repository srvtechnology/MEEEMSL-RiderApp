import 'package:equatable/equatable.dart';
import 'user_entity.dart';
import 'rider_entity.dart';
import 'registered_device_entity.dart';
import 'payment_lock_entity.dart';
import 'rider_delivery_stats_entity.dart';

class NotificationsSettingsEntity extends Equatable {
  final bool orderAlerts;
  final bool promotionalAlerts;
  final bool soundEnabled;
  final bool vibrationEnabled;

  const NotificationsSettingsEntity({
    this.orderAlerts = true,
    this.promotionalAlerts = false,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
  });

  NotificationsSettingsEntity copyWith({
    bool? orderAlerts,
    bool? promotionalAlerts,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    return NotificationsSettingsEntity(
      orderAlerts: orderAlerts ?? this.orderAlerts,
      promotionalAlerts: promotionalAlerts ?? this.promotionalAlerts,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }

  @override
  List<Object?> get props => [orderAlerts, promotionalAlerts, soundEnabled, vibrationEnabled];
}

class NavigationSettingsEntity extends Equatable {
  final String defaultMapApp;
  final bool voiceGuidance;
  final bool avoidTolls;

  const NavigationSettingsEntity({
    this.defaultMapApp = 'GOOGLE_MAPS',
    this.voiceGuidance = true,
    this.avoidTolls = false,
  });

  NavigationSettingsEntity copyWith({
    String? defaultMapApp,
    bool? voiceGuidance,
    bool? avoidTolls,
  }) {
    return NavigationSettingsEntity(
      defaultMapApp: defaultMapApp ?? this.defaultMapApp,
      voiceGuidance: voiceGuidance ?? this.voiceGuidance,
      avoidTolls: avoidTolls ?? this.avoidTolls,
    );
  }

  @override
  List<Object?> get props => [defaultMapApp, voiceGuidance, avoidTolls];
}

class AppPreferencesSettingsEntity extends Equatable {
  final String theme;
  final String language;
  final String distanceUnit;

  const AppPreferencesSettingsEntity({
    this.theme = 'SYSTEM',
    this.language = 'en',
    this.distanceUnit = 'KM',
  });

  AppPreferencesSettingsEntity copyWith({
    String? theme,
    String? language,
    String? distanceUnit,
  }) {
    return AppPreferencesSettingsEntity(
      theme: theme ?? this.theme,
      language: language ?? this.language,
      distanceUnit: distanceUnit ?? this.distanceUnit,
    );
  }

  @override
  List<Object?> get props => [theme, language, distanceUnit];
}

class RiderStatsEntity extends Equatable {
  final double totalEarnings;
  final int completedDeliveriesCount;
  final int activeDeliveriesCount;
  final int dailyDeliveriesCount;
  final int weeklyDeliveriesCount;
  final int monthlyDeliveriesCount;
  final RiderDeliveryStatsBundleEntity? deliveryStats;

  const RiderStatsEntity({
    this.totalEarnings = 0.0,
    this.completedDeliveriesCount = 0,
    this.activeDeliveriesCount = 0,
    this.dailyDeliveriesCount = 0,
    this.weeklyDeliveriesCount = 0,
    this.monthlyDeliveriesCount = 0,
    this.deliveryStats,
  });

  RiderStatsEntity copyWith({
    double? totalEarnings,
    int? completedDeliveriesCount,
    int? activeDeliveriesCount,
    int? dailyDeliveriesCount,
    int? weeklyDeliveriesCount,
    int? monthlyDeliveriesCount,
    RiderDeliveryStatsBundleEntity? deliveryStats,
  }) {
    return RiderStatsEntity(
      totalEarnings: totalEarnings ?? this.totalEarnings,
      completedDeliveriesCount: completedDeliveriesCount ?? this.completedDeliveriesCount,
      activeDeliveriesCount: activeDeliveriesCount ?? this.activeDeliveriesCount,
      dailyDeliveriesCount: dailyDeliveriesCount ?? this.dailyDeliveriesCount,
      weeklyDeliveriesCount: weeklyDeliveriesCount ?? this.weeklyDeliveriesCount,
      monthlyDeliveriesCount: monthlyDeliveriesCount ?? this.monthlyDeliveriesCount,
      deliveryStats: deliveryStats ?? this.deliveryStats,
    );
  }

  @override
  List<Object?> get props => [
        totalEarnings,
        completedDeliveriesCount,
        activeDeliveriesCount,
        dailyDeliveriesCount,
        weeklyDeliveriesCount,
        monthlyDeliveriesCount,
        deliveryStats,
      ];
}

/// Conforms to MEEEM Delivery Network — Rider Mobile App API Doc (Part 1 & Part 3)
/// Section 7: Rider Settings & Preferences (7.1 Get Full Settings & 7.2 Update Settings)
/// Part 3 Section 4.1: Rider Dashboard & Earnings API (stats object)
class RiderSettingsEntity extends Equatable {
  final UserEntity? user;
  final RiderEntity? rider;
  final List<RegisteredDeviceEntity> registeredDevices;
  final NotificationsSettingsEntity notifications;
  final NavigationSettingsEntity navigation;
  final AppPreferencesSettingsEntity appPreferences;
  final RiderStatsEntity? stats;
  final RiderDeliveryStatsBundleEntity? deliveryStats;
  final PaymentLockEntity? paymentLock;

  const RiderSettingsEntity({
    this.user,
    this.rider,
    this.registeredDevices = const [],
    this.notifications = const NotificationsSettingsEntity(),
    this.navigation = const NavigationSettingsEntity(),
    this.appPreferences = const AppPreferencesSettingsEntity(),
    this.stats,
    this.deliveryStats,
    this.paymentLock,
  });

  RiderSettingsEntity copyWith({
    UserEntity? user,
    RiderEntity? rider,
    List<RegisteredDeviceEntity>? registeredDevices,
    NotificationsSettingsEntity? notifications,
    NavigationSettingsEntity? navigation,
    AppPreferencesSettingsEntity? appPreferences,
    RiderStatsEntity? stats,
    RiderDeliveryStatsBundleEntity? deliveryStats,
    PaymentLockEntity? paymentLock,
  }) {
    return RiderSettingsEntity(
      user: user ?? this.user,
      rider: rider ?? this.rider,
      registeredDevices: registeredDevices ?? this.registeredDevices,
      notifications: notifications ?? this.notifications,
      navigation: navigation ?? this.navigation,
      appPreferences: appPreferences ?? this.appPreferences,
      stats: stats ?? this.stats,
      deliveryStats: deliveryStats ?? this.deliveryStats,
      paymentLock: paymentLock ?? this.paymentLock,
    );
  }

  @override
  List<Object?> get props => [
        user,
        rider,
        registeredDevices,
        notifications,
        navigation,
        appPreferences,
        stats,
        deliveryStats,
        paymentLock,
      ];
}
