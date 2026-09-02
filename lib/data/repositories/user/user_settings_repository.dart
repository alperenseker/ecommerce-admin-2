import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_settings_model.dart';

abstract class UserSettingsRepository implements TBaseRepositoryController<UserSettingsModel> {
  Future<UserSettingsModel?> getUserSettings(String userId);
  Future<UserSettingsModel> createUserSettings(UserSettingsCreateDto createDto);
  Future<bool> updateUserSettings(String userId, UserSettingsUpdateDto updateDto);
  Future<bool> deleteUserSettings(String userId);
  Future<List<PriceCategoryInfo>> getAvailablePriceCategories();
  Future<String> getUserPriceCategory(String? userId);
}
