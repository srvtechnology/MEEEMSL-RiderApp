import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../data/models/rider_model.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/rate_limit_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/camera_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/image_compressor.dart';
import '../../../../core/utils/validators.dart';
import '../../auth/widgets/rate_limit_dialog.dart';
import '../../../../domain/entities/rider_entity.dart';
import '../../../../domain/entities/document_entity.dart';
import '../../../../domain/entities/operating_zone_entity.dart';
import '../../../../domain/entities/payout_info_entity.dart';
import '../../../../domain/entities/vehicle_entity.dart';
import '../../../../domain/usecases/profile/get_profile_usecase.dart';
import '../../../../domain/usecases/profile/update_profile_usecase.dart';
import '../../../../domain/usecases/profile/get_documents_usecase.dart';
import '../../../../domain/usecases/profile/upload_document_usecase.dart';
import '../../../../domain/usecases/profile/get_operating_zones_usecase.dart';
import '../../../../domain/usecases/profile/update_operating_zones_usecase.dart';
import '../../../../domain/usecases/profile/get_payout_info_usecase.dart';
import '../../../../domain/usecases/profile/update_payout_info_usecase.dart';
import '../../../../domain/usecases/profile/update_vehicle_usecase.dart';
import '../../../../domain/usecases/profile/get_settings_usecase.dart';
import '../../../../domain/usecases/profile/update_settings_usecase.dart';
import '../../../../domain/entities/rider_settings_entity.dart';
import '../../../../domain/entities/payment_lock_entity.dart';
import '../../../../domain/usecases/auth/unregister_device_token_usecase.dart';
import '../../../../domain/usecases/profile/get_payment_change_request_usecase.dart';
import '../../../../domain/usecases/profile/submit_payment_change_request_usecase.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/device_info_service.dart';
import '../../../../domain/usecases/dashboard/get_dashboard_summary_usecase.dart';
import '../../../../domain/usecases/earnings/get_rider_revenue_usecase.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../earnings/controllers/earnings_controller.dart';
import '../../../routes/app_routes.dart';

class ProfileController extends GetxController {
  final GetProfileUseCase getProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final GetDocumentsUseCase getDocumentsUseCase;
  final UploadDocumentUseCase uploadDocumentUseCase;
  final GetOperatingZonesUseCase getOperatingZonesUseCase;
  final UpdateOperatingZonesUseCase updateOperatingZonesUseCase;
  final GetPayoutInfoUseCase getPayoutInfoUseCase;
  final UpdatePayoutInfoUseCase updatePayoutInfoUseCase;
  final UpdateVehicleUseCase updateVehicleUseCase;
  final GetSettingsUseCase getSettingsUseCase;
  final UpdateSettingsUseCase updateSettingsUseCase;
  final GetDashboardSummaryUseCase? _dashboardSummaryUseCase;
  final GetRiderRevenueUseCase? _riderRevenueUseCase;
  final GetPaymentChangeRequestUseCase? _getPaymentChangeRequestUseCase;
  final SubmitPaymentChangeRequestUseCase? _submitPaymentChangeRequestUseCase;

  ProfileController({
    required this.getProfileUseCase,
    required this.updateProfileUseCase,
    required this.getDocumentsUseCase,
    required this.uploadDocumentUseCase,
    required this.getOperatingZonesUseCase,
    required this.updateOperatingZonesUseCase,
    required this.getPayoutInfoUseCase,
    required this.updatePayoutInfoUseCase,
    required this.updateVehicleUseCase,
    required this.getSettingsUseCase,
    required this.updateSettingsUseCase,
    GetDashboardSummaryUseCase? getDashboardSummaryUseCase,
    GetRiderRevenueUseCase? getRiderRevenueUseCase,
    GetPaymentChangeRequestUseCase? getPaymentChangeRequestUseCase,
    SubmitPaymentChangeRequestUseCase? submitPaymentChangeRequestUseCase,
  })  : _dashboardSummaryUseCase = getDashboardSummaryUseCase,
        _riderRevenueUseCase = getRiderRevenueUseCase,
        _getPaymentChangeRequestUseCase = getPaymentChangeRequestUseCase,
        _submitPaymentChangeRequestUseCase = submitPaymentChangeRequestUseCase;

  GetDashboardSummaryUseCase? get dashboardSummaryUseCase =>
      _dashboardSummaryUseCase ??
      (Get.isRegistered<GetDashboardSummaryUseCase>()
          ? Get.find<GetDashboardSummaryUseCase>()
          : null);

  GetRiderRevenueUseCase? get riderRevenueUseCase =>
      _riderRevenueUseCase ??
      (Get.isRegistered<GetRiderRevenueUseCase>()
          ? Get.find<GetRiderRevenueUseCase>()
          : null);

  GetPaymentChangeRequestUseCase? get getPaymentChangeRequestUseCase =>
      _getPaymentChangeRequestUseCase ??
      (Get.isRegistered<GetPaymentChangeRequestUseCase>()
          ? Get.find<GetPaymentChangeRequestUseCase>()
          : null);

  SubmitPaymentChangeRequestUseCase? get submitPaymentChangeRequestUseCase =>
      _submitPaymentChangeRequestUseCase ??
      (Get.isRegistered<SubmitPaymentChangeRequestUseCase>()
          ? Get.find<SubmitPaymentChangeRequestUseCase>()
          : null);

  final isLoading = false.obs;
  final isLoadingPaymentLock = false.obs;
  final isSubmittingPaymentChangeRequest = false.obs;
  final isDarkMode = false.obs;
  final currentDeviceId = ''.obs;
  final riderProfile = Rxn<RiderEntity>();
  final documents = <DocumentEntity>[].obs;
  final operatingZones = <OperatingZoneEntity>[].obs;
  final payoutInfo = Rxn<PayoutInfoEntity>();
  final paymentLock = Rxn<PaymentLockEntity>();
  final recentPaymentChangeRequests = <PaymentChangeRequestEntity>[].obs;
  final riderSettings = const RiderSettingsEntity().obs;

  // Real-time dynamic stats observables
  final totalDeliveries = 0.obs;
  final rating = 5.0.obs;
  final walletBalance = 0.0.obs;

  final _imagePicker = ImagePicker();

  @override
  void onInit() {
    super.onInit();
    final storage = GetStorage();
    isDarkMode.value = storage.read<bool>(AppConstants.isDarkModeKey) ?? false;

    // Restore cached rider & user immediately for fast UI response
    try {
      final rawRider = storage.read<String>(AppConstants.riderProfileKey);
      final rawUser = storage.read<String>(AppConstants.userProfileKey);
      Map<String, dynamic>? userMap;
      if (rawUser != null && rawUser.isNotEmpty) {
        userMap = jsonDecode(rawUser) as Map<String, dynamic>?;
      }
      if (rawRider != null && rawRider.isNotEmpty) {
        final riderMap = jsonDecode(rawRider) as Map<String, dynamic>;
        final initialRider = RiderModel.fromJson(riderMap, userMap);
        riderProfile.value = initialRider;
        if (initialRider.totalTrips > 0) totalDeliveries.value = initialRider.totalTrips;
        if (initialRider.rating > 0) rating.value = initialRider.rating;
        if (initialRider.walletBalance > 0) walletBalance.value = initialRider.walletBalance;
      }
    } catch (_) {}

    try {
      if (Get.isRegistered<DeviceInfoService>()) {
        Get.find<DeviceInfoService>().getDeviceId().then((id) => currentDeviceId.value = id);
      }
    } catch (_) {}
    ever(riderProfile, (rider) {
      syncOperatingZonesWithProfile();
      if (rider != null) {
        if (rider.totalTrips > 0 || totalDeliveries.value == 0) {
          totalDeliveries.value = rider.totalTrips;
        }
        if (rider.rating > 0) {
          rating.value = rider.rating;
        }
        if (rider.walletBalance > 0 || walletBalance.value == 0.0) {
          walletBalance.value = rider.walletBalance;
        }
      }
    });
    ever(riderSettings, (settings) {
      final stats = settings.stats;
      if (stats != null) {
        if (stats.completedDeliveriesCount > 0 && totalDeliveries.value == 0) {
          totalDeliveries.value = stats.completedDeliveriesCount;
        }
        if (stats.totalEarnings > 0 && walletBalance.value == 0.0) {
          walletBalance.value = stats.totalEarnings;
        }
      }
    });
    loadAllProfileData();
  }

  DateTime? _lastProfileFetchAt;

  Future<void> loadAllProfileData({bool force = true}) async {
    if (!force &&
        _lastProfileFetchAt != null &&
        DateTime.now().difference(_lastProfileFetchAt!) < const Duration(seconds: 30) &&
        riderProfile.value != null) {
      return;
    }

    if (riderProfile.value == null) {
      isLoading.value = true;
    }
    await Future.wait([
      _loadProfile(),
      _loadDocuments(),
      if (force || operatingZones.isEmpty) _loadOperatingZones(),
      _loadPayoutInfo(),
      _loadSettings(),
      _loadLiveStats(),
    ]);
    _lastProfileFetchAt = DateTime.now();
    isLoading.value = false;
  }

  Future<void> _loadLiveStats() async {
    try {
      // 1. Sync from active DashboardController if registered
      if (Get.isRegistered<DashboardController>()) {
        final dash = Get.find<DashboardController>();
        if (dash.totalDeliveries.value > 0) {
          totalDeliveries.value = dash.totalDeliveries.value;
        } else if (dash.completedDeliveriesCount.value > 0) {
          totalDeliveries.value = dash.completedDeliveriesCount.value;
        }
        if (dash.totalEarnings.value > 0) {
          walletBalance.value = dash.totalEarnings.value;
        }
        if (dash.rating.value > 0) {
          rating.value = dash.rating.value;
        }
      }

      // 2. Sync from active EarningsController if registered
      if (Get.isRegistered<EarningsController>()) {
        final earn = Get.find<EarningsController>();
        final summary = earn.revenueData.value?.summary;
        if (summary != null) {
          final count = summary.deliveredCount > 0 ? summary.deliveredCount : summary.totalDeliveriesCount;
          if (count > 0 && totalDeliveries.value == 0) {
            totalDeliveries.value = count;
          }
          final preferredBalance = summary.withdrawableBalance > 0
              ? summary.withdrawableBalance
              : summary.totalDeliveredRevenue;
          if (preferredBalance > 0 && walletBalance.value == 0.0) {
            walletBalance.value = preferredBalance;
          }
        }
      }

      // 3. Only query DashboardSummaryUseCase (3 network calls) if stats are still missing
      final summaryUseCase = dashboardSummaryUseCase;
      if (summaryUseCase != null &&
          (totalDeliveries.value == 0 || walletBalance.value == 0.0)) {
        final result = await summaryUseCase();
        result.fold(
          (_) => null,
          (data) {
            final trips = (data['totalTrips'] as num?)?.toInt() ??
                (data['completedDeliveriesCount'] as num?)?.toInt() ??
                (data['totalDeliveries'] as num?)?.toInt();
            final earnings = (data['totalEarnings'] as num?)?.toDouble() ??
                (data['walletBalance'] as num?)?.toDouble();
            final r = (data['rating'] as num?)?.toDouble();

            if (trips != null && trips > 0) {
              totalDeliveries.value = trips;
            }
            if (earnings != null && earnings > 0) {
              walletBalance.value = earnings;
            }
            if (r != null && r > 0) {
              rating.value = r;
            }
          },
        );
      }

      // 4. Query RiderRevenueUseCase if balance/deliveries still needed
      final revenueUseCase = riderRevenueUseCase;
      if (revenueUseCase != null && (totalDeliveries.value == 0 || walletBalance.value == 0.0)) {
        final revResult = await revenueUseCase(status: 'all', period: 'all');
        revResult.fold(
          (_) => null,
          (revenueData) {
            final count = revenueData.summary.deliveredCount > 0
                ? revenueData.summary.deliveredCount
                : revenueData.summary.totalDeliveriesCount;
            final balance = revenueData.summary.withdrawableBalance > 0
                ? revenueData.summary.withdrawableBalance
                : revenueData.summary.totalDeliveredRevenue;
            if (count > 0 && totalDeliveries.value == 0) {
              totalDeliveries.value = count;
            }
            if (balance > 0 && walletBalance.value == 0.0) {
              walletBalance.value = balance;
            }
          },
        );
      }

      // 5. Keep riderProfile entity in sync
      if (riderProfile.value != null) {
        riderProfile.value = riderProfile.value!.copyWith(
          totalTrips: totalDeliveries.value > 0 ? totalDeliveries.value : riderProfile.value!.totalTrips,
          walletBalance: walletBalance.value > 0 ? walletBalance.value : riderProfile.value!.walletBalance,
          rating: rating.value > 0 ? rating.value : riderProfile.value!.rating,
        );
      }
    } catch (_) {}
  }

  Future<void> _loadSettings() async {
    final result = await getSettingsUseCase();
    result.fold(
      (failure) => null,
      (settings) {
        riderSettings.value = settings;
        if (settings.paymentLock != null) {
          paymentLock.value = settings.paymentLock;
        }
        if (settings.rider?.payoutInfo != null) {
          payoutInfo.value = settings.rider!.payoutInfo;
        }
        final stats = settings.stats;
        if (stats != null) {
          if (stats.completedDeliveriesCount > 0 && totalDeliveries.value == 0) {
            totalDeliveries.value = stats.completedDeliveriesCount;
          }
          if (stats.totalEarnings > 0 && walletBalance.value == 0.0) {
            walletBalance.value = stats.totalEarnings;
          }
        }
        if (settings.rider != null) {
          final current = riderProfile.value;
          final r = settings.rider!;
          final u = settings.user;

          final resolvedTotalTrips = (stats != null && stats.completedDeliveriesCount > 0)
              ? stats.completedDeliveriesCount
              : (totalDeliveries.value > 0
                  ? totalDeliveries.value
                  : (r.totalTrips > 0
                      ? r.totalTrips
                      : (current?.totalTrips ?? 0)));

          final resolvedBalance = (stats != null && stats.totalEarnings > 0)
              ? stats.totalEarnings
              : (walletBalance.value > 0
                  ? walletBalance.value
                  : (r.walletBalance > 0
                      ? r.walletBalance
                      : (current?.walletBalance ?? 0.0)));

          final resolvedRating = rating.value > 0
              ? rating.value
              : (r.rating > 0
                  ? r.rating
                  : (current?.rating ?? 5.0));

          riderProfile.value = r.copyWith(
            name: r.name.isNotEmpty ? r.name : (u?.name.isNotEmpty == true ? u!.name : current?.name),
            email: r.email.isNotEmpty ? r.email : (u?.email.isNotEmpty == true ? u!.email : current?.email),
            phone: r.phone.isNotEmpty
                ? r.phone
                : (u?.phone.isNotEmpty == true
                    ? (u!.phoneCountryCode.isNotEmpty && !u.phone.startsWith('+')
                        ? '${u.phoneCountryCode} ${u.phone}'
                        : u.phone)
                    : current?.phone),
            avatar: r.avatar.isNotEmpty
                ? r.avatar
                : (u?.image != null && u!.image!.isNotEmpty ? u.image! : current?.avatar),
            totalTrips: resolvedTotalTrips,
            walletBalance: resolvedBalance,
            rating: resolvedRating,
          );
        }
      },
    );
  }

  Future<void> refreshFullSettings() async {
    isLoading.value = true;
    await _loadSettings();
    isLoading.value = false;
  }

  Future<void> _loadProfile() async {
    final result = await getProfileUseCase();
    result.fold(
      (failure) => null,
      (rider) {
        riderProfile.value = rider;
        if (rider.paymentLock != null) {
          paymentLock.value = rider.paymentLock;
        }
        if (rider.payoutInfo != null) {
          payoutInfo.value = rider.payoutInfo;
        }
        syncOperatingZonesWithProfile();
      },
    );
  }

  Future<void> _loadDocuments() async {
    final result = await getDocumentsUseCase();
    result.fold(
      (failure) => null,
      (docList) => documents.assignAll(docList),
    );
  }

  Future<void> _loadOperatingZones() async {
    await loadOperatingZones(showLoading: false);
  }

  Future<void> loadOperatingZones({bool showLoading = true}) async {
    if (showLoading) isLoading.value = true;
    final result = await getOperatingZonesUseCase();
    if (showLoading) isLoading.value = false;

    result.fold(
      (failure) => null,
      (zones) {
        operatingZones.assignAll(zones);
        syncOperatingZonesWithProfile();
      },
    );
  }

  Future<void> _loadPayoutInfo() async {
    await loadPayoutInfo();
  }

  Future<void> loadPayoutInfo({bool showLoading = false}) async {
    if (showLoading) isLoading.value = true;
    final result = await getPayoutInfoUseCase();
    result.fold(
      (failure) => null,
      (info) => payoutInfo.value = info,
    );
    await loadPaymentChangeRequest(showLoading: false);
    if (showLoading) isLoading.value = false;
  }

  String get partnerEmail {
    final userEmail = riderSettings.value.user?.email.trim() ?? '';
    if (userEmail.isNotEmpty) return userEmail;
    return riderProfile.value?.email.trim() ?? '';
  }

  Future<void> loadPaymentChangeRequest({bool showLoading = false}) async {
    final useCase = getPaymentChangeRequestUseCase;
    if (useCase == null) return;

    if (showLoading) isLoadingPaymentLock.value = true;
    final result = await useCase();
    if (showLoading) isLoadingPaymentLock.value = false;

    result.fold(
      (failure) => null,
      (overview) {
        paymentLock.value = overview.paymentLock;
        if (overview.currentPayment != null) {
          payoutInfo.value = overview.currentPayment;
        }
        recentPaymentChangeRequests.assignAll(overview.recentRequests);
      },
    );
  }

  Future<bool> submitPaymentChangeRequest({
    required String reason,
    String? requesterEmail,
  }) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.length < 5) {
      Get.snackbar(
        'Validation',
        'Please explain why you need to update your payment / agent details (minimum 5 characters).',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    final trimmedEmail = requesterEmail?.trim() ?? '';
    if (trimmedEmail.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(trimmedEmail)) {
      Get.snackbar(
        'Validation',
        'Please enter a valid contact email address.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    final useCase = submitPaymentChangeRequestUseCase;
    if (useCase == null) return false;

    isSubmittingPaymentChangeRequest.value = true;
    final result = await useCase(
      reason: trimmedReason,
      requesterEmail: trimmedEmail.isNotEmpty ? trimmedEmail : null,
    );
    isSubmittingPaymentChangeRequest.value = false;

    return result.fold(
      (failure) {
        Get.snackbar(
          'Request Failed',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
        if (failure.statusCode == 400 || failure.statusCode == 403) {
          loadPaymentChangeRequest();
        }
        return false;
      },
      (res) {
        paymentLock.value = res.paymentLock;
        recentPaymentChangeRequests.removeWhere((r) => r.id == res.request.id);
        recentPaymentChangeRequests.insert(0, res.request);
        Get.snackbar(
          'Request Submitted',
          res.message,
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
          duration: const Duration(seconds: 4),
        );
        return true;
      },
    );
  }

  void toggleTheme() {
    isDarkMode.value = !isDarkMode.value;
    Get.changeThemeMode(isDarkMode.value ? ThemeMode.dark : ThemeMode.light);
    GetStorage().write(AppConstants.isDarkModeKey, isDarkMode.value);
  }

  // Document Upload
  Future<void> uploadDoc(String type, {ImageSource source = ImageSource.gallery}) async {
    try {
      final filePath = await CameraService.to.capturePhoto(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        quality: 70,
        showGalleryFallback: true,
      );
      if (filePath == null) return;

      isLoading.value = true;
      final result = await uploadDocumentUseCase(type, filePath);
      isLoading.value = false;

      result.fold(
        (failure) => Get.snackbar('Upload Failed', failure.message),
        (doc) {
          final index = documents.indexWhere((d) => d.type == type);
          if (index >= 0) {
            documents[index] = doc;
          } else {
            documents.add(doc);
          }
          Get.snackbar('Document Uploaded', '${doc.title} submitted for review',
              snackPosition: SnackPosition.BOTTOM, backgroundColor: const Color(0xFFE8F8EE));
        },
      );
    } catch (_) {
      Get.snackbar('Upload', 'Document upload could not be completed.');
    }
  }

  // Operating Zones Toggle, Sync & Save
  void syncOperatingZonesWithProfile() {
    if (operatingZones.isEmpty) return;

    final rider = riderProfile.value ?? riderSettings.value.rider;
    final selectedZoneIds = (rider?.selectedZones ?? [])
        .map((z) => z.toLowerCase().trim())
        .toSet();

    final selectedLocNames = (rider?.selectedLocations ?? [])
        .map((l) => l.toLowerCase().trim())
        .toSet();

    final updated = operatingZones.map((zone) {
      final isZoneMatch = selectedZoneIds.contains(zone.id.toLowerCase().trim()) ||
          selectedZoneIds.contains(zone.name.toLowerCase().trim());

      final updatedLocs = zone.locations.map((loc) {
        final isLocMatch = selectedLocNames.contains(loc.name.toLowerCase().trim()) ||
            selectedLocNames.contains(loc.id.toLowerCase().trim()) ||
            (isZoneMatch && selectedLocNames.isEmpty);
        return loc.copyWith(isSelected: isLocMatch);
      }).toList();

      final isAnyLocSelected = updatedLocs.any((l) => l.isSelected);
      return zone.copyWith(
        isSelected: isZoneMatch || isAnyLocSelected,
        locations: updatedLocs,
      );
    }).toList();

    operatingZones.assignAll(updated);
  }

  void toggleZoneSelection(String zoneId) {
    final index = operatingZones.indexWhere((z) => z.id == zoneId || z.name == zoneId);
    if (index >= 0) {
      final current = operatingZones[index];
      final newSelected = !current.isSelected;
      final updatedLocations = current.locations.map((loc) => loc.copyWith(isSelected: newSelected)).toList();
      operatingZones[index] = current.copyWith(isSelected: newSelected, locations: updatedLocations);
    }
  }

  void toggleLocationSelection(String zoneId, String locationId) {
    final zoneIndex = operatingZones.indexWhere((z) => z.id == zoneId || z.name == zoneId);
    if (zoneIndex >= 0) {
      final zone = operatingZones[zoneIndex];
      final locIndex = zone.locations.indexWhere((l) => l.id == locationId || l.name == locationId);
      if (locIndex >= 0) {
        final loc = zone.locations[locIndex];
        final updatedLocs = List<DeliveryLocationEntity>.from(zone.locations);
        final newLocSelected = !loc.isSelected;
        updatedLocs[locIndex] = loc.copyWith(isSelected: newLocSelected);
        final hasAnySelected = updatedLocs.any((l) => l.isSelected);
        operatingZones[zoneIndex] = zone.copyWith(isSelected: hasAnySelected, locations: updatedLocs);
      }
    }
  }

  int get totalSelectedZonesCount =>
      operatingZones.where((z) => z.isSelected || z.locations.any((l) => l.isSelected)).length;

  int get totalSelectedLocationsCount =>
      operatingZones.fold<int>(0, (sum, z) => sum + z.locations.where((l) => l.isSelected).length);

  void selectAllZonesAndLocations() {
    final updated = operatingZones.map((zone) {
      final updatedLocs = zone.locations.map((loc) => loc.copyWith(isSelected: true)).toList();
      return zone.copyWith(isSelected: true, locations: updatedLocs);
    }).toList();
    operatingZones.assignAll(updated);
  }

  void clearAllZonesAndLocations() {
    final updated = operatingZones.map((zone) {
      final updatedLocs = zone.locations.map((loc) => loc.copyWith(isSelected: false)).toList();
      return zone.copyWith(isSelected: false, locations: updatedLocs);
    }).toList();
    operatingZones.assignAll(updated);
  }

  Future<void> saveOperatingZones() async {
    final selectedZoneIds = operatingZones
        .where((z) => z.isSelected || z.locations.any((l) => l.isSelected))
        .map((z) => z.id.isNotEmpty ? z.id : z.name)
        .toList();

    final selectedLocations = <String>[];
    for (final zone in operatingZones) {
      for (final loc in zone.locations) {
        if (loc.isSelected) {
          selectedLocations.add(loc.name.isNotEmpty ? loc.name : loc.id);
        }
      }
    }

    if (selectedZoneIds.isEmpty && selectedLocations.isEmpty) {
      Get.snackbar('Operating Zones', 'Please select at least 1 operating zone or region',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isLoading.value = true;
    final result = await updateOperatingZonesUseCase(selectedZoneIds, selectedLocations);
    isLoading.value = false;

    result.fold(
      (failure) => Get.snackbar('Error', failure.message, snackPosition: SnackPosition.BOTTOM),
      (success) {
        if (riderProfile.value != null) {
          riderProfile.value = riderProfile.value!.copyWith(
            selectedZones: selectedZoneIds,
            selectedLocations: selectedLocations,
          );
        }
        if (riderSettings.value.rider != null) {
          final updatedRider = riderSettings.value.rider!.copyWith(
            selectedZones: selectedZoneIds,
            selectedLocations: selectedLocations,
          );
          riderSettings.value = riderSettings.value.copyWith(rider: updatedRider);
        }
        Get.back();
        Get.snackbar('Zones Updated', 'Your preferred delivery zones and regions have been saved!',
            snackPosition: SnackPosition.TOP, backgroundColor: const Color(0xFFE8F8EE));
      },
    );
  }

  // Payout Info Save
  Future<void> savePayoutInfo(PayoutInfoEntity info) async {
    final wasUnlocked = paymentLock.value?.lockStatus == PaymentLockStatus.unlocked;
    isLoading.value = true;
    final result = await updatePayoutInfoUseCase(info);

    await result.fold(
      (failure) async {
        isLoading.value = false;
        Get.snackbar(
          failure.statusCode == 403 ? 'Payment Details Locked' : 'Error',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
        if (failure.statusCode == 403) {
          await loadPaymentChangeRequest();
        }
      },
      (updated) async {
        payoutInfo.value = updated;
        // Immediately re-fetch paymentLock state so UNLOCKED transitions back to LOCKED
        await Future.wait([
          loadPaymentChangeRequest(),
          _loadSettings(),
        ]);
        isLoading.value = false;
        if (Get.isRegistered<EarningsController>()) {
          Get.find<EarningsController>().loadAll(showLoading: false);
        }
        Get.back();
        Get.snackbar(
          wasUnlocked ? 'Payout Updated & Re-Locked' : 'Payout Info Saved',
          wasUnlocked
              ? 'Your payout details have been updated and automatically locked again for security.'
              : 'Your payout destination details have been updated.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
          duration: const Duration(seconds: 4),
        );
      },
    );
  }

  // Vehicle Update
  Future<void> saveVehicleInfo(VehicleEntity vehicle) async {
    isLoading.value = true;
    final result = await updateVehicleUseCase(vehicle);
    isLoading.value = false;

    result.fold(
      (failure) => Get.snackbar('Error', failure.message),
      (updated) {
        if (riderProfile.value != null) {
          riderProfile.value = riderProfile.value!.copyWith(
            vehicle: updated,
            vehicleType: updated.type,
            vehicleName: updated.model,
            vehicleNumber: updated.licensePlate,
          );
        }
        Get.back();
        Get.snackbar('Vehicle Saved', 'Vehicle details updated successfully.',
            snackPosition: SnackPosition.TOP, backgroundColor: const Color(0xFFE8F8EE));
      },
    );
  }

  void _handleProfileFailure(Failure failure, {String title = 'Error'}) {
    if (failure is MobileClientAuthFailure ||
        (failure.statusCode == 401 &&
            RateLimitParser.isMobileClientTokenMessage(failure.message))) {
      RateLimitDialog.showAppUpdateRequired(message: failure.message);
      return;
    }
    Get.snackbar(title, failure.message, snackPosition: SnackPosition.BOTTOM);
  }

  // 6.2 Update Rider Profile
  Future<bool> updateRiderProfile({
    required String name,
    required String phone,
    String? phoneCountryCode,
    String? email,
    String? vehicleType,
    String? vehicleName,
    String? vehicleNumber,
  }) async {
    if (riderProfile.value == null) return false;

    final trimmedPhone = phone.trim();
    final trimmedEmail = (email ?? riderProfile.value!.email).trim();
    if (trimmedPhone.isEmpty && trimmedEmail.isEmpty) {
      Get.snackbar(
        'Validation',
        'You must keep either an email address or a phone number on your account.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    String? effectiveCountryCode;
    String effectivePhone = trimmedPhone;
    if (trimmedPhone.isNotEmpty) {
      final selectedCode = Formatters.normalizeSupportedCountryCode(
        phoneCountryCode ?? riderProfile.value!.phoneCountryCode,
      );
      final phoneError = Validators.validatePhone(
        trimmedPhone,
        countryCode: selectedCode,
      );
      if (phoneError != null) {
        Get.snackbar('Validation', phoneError, snackPosition: SnackPosition.BOTTOM);
        return false;
      }
      effectiveCountryCode = Formatters.inferCountryCode(
        trimmedPhone,
        fallback: selectedCode,
      );
      effectivePhone = Formatters.sanitizePhoneNumber(trimmedPhone);
      if (effectivePhone.isEmpty) effectivePhone = trimmedPhone;
    }

    isLoading.value = true;

    final current = riderProfile.value!;
    final updated = current.copyWith(
      name: name,
      phone: effectivePhone,
      phoneCountryCode: effectiveCountryCode ?? current.phoneCountryCode,
      email: trimmedEmail,
      vehicleType: vehicleType,
      vehicleName: vehicleName,
      vehicleNumber: vehicleNumber,
    );

    final result = await updateProfileUseCase(updated);
    isLoading.value = false;

    return result.fold(
      (failure) {
        _handleProfileFailure(failure);
        return false;
      },
      (res) {
        riderProfile.value = res.copyWith(
          name: res.name.isNotEmpty ? res.name : name,
          phone: res.phone.isNotEmpty ? res.phone : effectivePhone,
          phoneCountryCode: res.phoneCountryCode ?? effectiveCountryCode ?? current.phoneCountryCode,
          email: res.email.isNotEmpty ? res.email : trimmedEmail,
          avatar: res.avatar.isNotEmpty ? res.avatar : current.avatar,
        );

        final settings = riderSettings.value;
        if (settings.user != null) {
          riderSettings.value = settings.copyWith(
            user: settings.user!.copyWith(
              name: riderProfile.value!.name,
              phone: riderProfile.value!.phone,
              phoneCountryCode: riderProfile.value!.phoneCountryCode ?? settings.user!.phoneCountryCode,
              email: riderProfile.value!.email,
            ),
            rider: riderProfile.value,
          );
        }

        // Keep local cache fresh
        try {
          final storage = GetStorage();
          storage.write(
            AppConstants.riderProfileKey,
            jsonEncode(RiderModel.fromEntity(riderProfile.value!).toJson()),
          );
        } catch (_) {}

        Get.snackbar(
          'Profile Updated',
          'Profile updated successfully.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
        return true;
      },
    );
  }

  Future<bool> updateRiderEmail(String newEmail) async {
    if (riderProfile.value == null) return false;
    final trimmedEmail = newEmail.trim();
    final current = riderProfile.value!;
    if (trimmedEmail.isEmpty && current.phone.trim().isEmpty) {
      Get.snackbar(
        'Validation',
        'You must keep either an email address or a phone number on your account.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    isLoading.value = true;

    final updated = current.copyWith(email: trimmedEmail);

    final result = await updateProfileUseCase(updated);
    isLoading.value = false;

    return result.fold(
      (failure) {
        if (failure is MobileClientAuthFailure ||
            (failure.statusCode == 401 &&
                RateLimitParser.isMobileClientTokenMessage(failure.message))) {
          RateLimitDialog.showAppUpdateRequired(message: failure.message);
          return false;
        }
        final errorMsg = failure.message.trim().isNotEmpty
            ? failure.message
            : ((failure.statusCode == 400 || failure.statusCode == 409)
                ? 'Email already in use by another account'
                : 'Failed to update email');
        Get.snackbar('Update Failed', errorMsg, snackPosition: SnackPosition.BOTTOM);
        return false;
      },
      (res) {
        riderProfile.value = res.copyWith(
          email: trimmedEmail,
        );

        final settings = riderSettings.value;
        if (settings.user != null) {
          riderSettings.value = settings.copyWith(
            user: settings.user!.copyWith(email: trimmedEmail),
            rider: res,
          );
        }

        try {
          final storage = GetStorage();
          storage.write(
            AppConstants.riderProfileKey,
            jsonEncode(RiderModel.fromEntity(riderProfile.value!).toJson()),
          );
        } catch (_) {}

        Get.snackbar(
          'Email Updated',
          'Your email address has been updated successfully.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
        return true;
      },
    );
  }

  Future<bool> updateRiderPhone({
    required String phone,
    required String phoneCountryCode,
  }) async {
    final trimmedPhone = phone.trim();
    final currentEmail = partnerEmail;
    if (trimmedPhone.isEmpty && currentEmail.isEmpty) {
      Get.snackbar(
        'Validation',
        'You must keep either an email address or a phone number on your account.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    final selectedCode = Formatters.normalizeSupportedCountryCode(phoneCountryCode);
    if (trimmedPhone.isNotEmpty) {
      final phoneError = Validators.validatePhone(
        trimmedPhone,
        countryCode: selectedCode,
      );
      if (phoneError != null) {
        Get.snackbar('Validation', phoneError, snackPosition: SnackPosition.BOTTOM);
        return false;
      }
    }

    final effectiveCountryCode = trimmedPhone.isNotEmpty
        ? Formatters.inferCountryCode(trimmedPhone, fallback: selectedCode)
        : selectedCode;
    final cleanPhone = trimmedPhone.isNotEmpty
        ? Formatters.sanitizePhoneNumber(trimmedPhone)
        : '';

    isLoading.value = true;
    final result = await updateSettingsUseCase(
      phone: cleanPhone,
      phoneCountryCode: effectiveCountryCode,
    );
    isLoading.value = false;

    return result.fold(
      (failure) {
        _handleProfileFailure(failure, title: 'Update Failed');
        return false;
      },
      (updated) {
        final updatedPhone = (updated.rider?.phone.isNotEmpty == true)
            ? updated.rider!.phone
            : cleanPhone;
        if (riderProfile.value != null) {
          riderProfile.value = riderProfile.value!.copyWith(
            phone: updatedPhone,
            phoneCountryCode: effectiveCountryCode,
          );
        }
        final settings = riderSettings.value;
        riderSettings.value = settings.copyWith(
          rider: updated.rider ?? riderProfile.value,
          user: settings.user?.copyWith(
            phone: updatedPhone,
            phoneCountryCode: effectiveCountryCode,
          ),
        );

        try {
          if (riderProfile.value != null) {
            final storage = GetStorage();
            storage.write(
              AppConstants.riderProfileKey,
              jsonEncode(RiderModel.fromEntity(riderProfile.value!).toJson()),
            );
          }
        } catch (_) {}

        Get.snackbar(
          'Phone Updated',
          'Your phone number has been updated successfully.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
        return true;
      },
    );
  }

  // 7.2 Update Settings & Password
  Future<void> updateRiderSettings({
    NotificationsSettingsEntity? notifications,
    NavigationSettingsEntity? navigation,
    AppPreferencesSettingsEntity? appPreferences,
  }) async {
    isLoading.value = true;
    final result = await updateSettingsUseCase(
      notifications: notifications ?? riderSettings.value.notifications,
      navigation: navigation ?? riderSettings.value.navigation,
      appPreferences: appPreferences ?? riderSettings.value.appPreferences,
    );
    isLoading.value = false;

    result.fold(
      (failure) => Get.snackbar('Error', failure.message, snackPosition: SnackPosition.BOTTOM),
      (updated) {
        riderSettings.value = updated;
        Get.snackbar(
          'Settings Saved',
          'Preferences updated successfully.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
      },
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty || newPassword.isEmpty) {
      Get.snackbar('Input Required', 'Please enter your current and new passwords.');
      return;
    }
    if (newPassword.length < 6) {
      Get.snackbar('Validation', 'New password must be at least 6 characters.');
      return;
    }

    isLoading.value = true;
    final result = await updateSettingsUseCase(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    isLoading.value = false;

    result.fold(
      (failure) => _handleProfileFailure(failure, title: 'Password Update Failed'),
      (updated) {
        Get.back();
        Get.snackbar(
          'Password Changed',
          'Your account password has been successfully updated.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
      },
    );
  }

  Future<void> revokeDeviceSession(String deviceId) async {
    Get.defaultDialog(
      title: 'Revoke Device Session',
      middleText: 'Are you sure you want to disconnect this device session?',
      textConfirm: 'Revoke',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.error,
      onConfirm: () async {
        Get.back();
        isLoading.value = true;
        try {
          if (Get.isRegistered<UnregisterDeviceTokenUseCase>()) {
            await Get.find<UnregisterDeviceTokenUseCase>()(deviceId: deviceId);
          }
          final updatedDevices = riderSettings.value.registeredDevices
              .where((d) => d.deviceId != deviceId)
              .toList();
          riderSettings.value = riderSettings.value.copyWith(registeredDevices: updatedDevices);
          Get.snackbar(
            'Session Revoked',
            'Device session removed successfully.',
            snackPosition: SnackPosition.TOP,
            backgroundColor: const Color(0xFFE8F8EE),
          );
        } catch (e) {
          Get.snackbar('Error', 'Failed to revoke device session: $e');
        } finally {
          isLoading.value = false;
        }
      },
    );
  }

  void logout() {
    Get.defaultDialog(
      title: 'Log Out',
      middleText: 'Are you sure you want to log out of Meeem Rider?',
      textConfirm: 'Log Out',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.error,
      onConfirm: () async {
        // Checklist Point 4: Stop GPS tracking and disconnect socket
        if (Get.isRegistered<LocationService>()) {
          Get.find<LocationService>().stopTracking();
        }
        if (Get.isRegistered<SocketService>()) {
          Get.find<SocketService>().disconnect();
        }

        // Checklist Point 4: Mark rider offline in backend BEFORE clearing tokens
        try {
          if (Get.isRegistered<DioClient>()) {
            await Get.find<DioClient>().dio.post(
                  ApiEndpoints.status,
                  data: {'isOnline': false},
                );
          }
        } catch (_) {}

        // Section 9.2: Unregister Device Token
        if (Get.isRegistered<NotificationService>()) {
          await Get.find<NotificationService>().unregisterCurrentDeviceToken();
        }
        final storage = GetStorage();
        storage.write(AppConstants.isOnlineKey, false);
        storage.remove('online_since_timestamp');
        storage.remove(AppConstants.tokenKey);
        storage.remove(AppConstants.refreshTokenKey);
        storage.remove(AppConstants.riderProfileKey);
        storage.remove(AppConstants.userProfileKey);
        Get.back();
        Get.offAllNamed(AppRoutes.login);
      },
    );
  }
}
