import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/rider_settings_entity.dart';
import '../../repositories/profile_repository.dart';

class UpdateSettingsUseCase {
  final ProfileRepository repository;

  UpdateSettingsUseCase(this.repository);

  Future<Either<Failure, RiderSettingsEntity>> call({
    NotificationsSettingsEntity? notifications,
    NavigationSettingsEntity? navigation,
    AppPreferencesSettingsEntity? appPreferences,
    String? phone,
    String? phoneCountryCode,
    String? email,
    String? currentPassword,
    String? newPassword,
    List<String>? selectedZones,
    List<String>? selectedLocations,
  }) {
    return repository.updateSettings(
      notifications: notifications,
      navigation: navigation,
      appPreferences: appPreferences,
      phone: phone,
      phoneCountryCode: phoneCountryCode,
      email: email,
      currentPassword: currentPassword,
      newPassword: newPassword,
      selectedZones: selectedZones,
      selectedLocations: selectedLocations,
    );
  }
}
