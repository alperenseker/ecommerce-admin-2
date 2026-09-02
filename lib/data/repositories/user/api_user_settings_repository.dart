import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_settings_model.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'user_settings_repository.dart';

class ApiUserSettingsRepository extends TApiRepositoryController<UserSettingsModel>
    implements UserSettingsRepository {
  
  static ApiUserSettingsRepository get instance => Get.find();
  
  ApiUserSettingsRepository() : super(
    fromJson: (json) => UserSettingsModel.fromJson(json),
    toJson: (settings) => settings.toJson(),
    getId: (settings) => settings.userSettingsId,
  );

  @override
  String getEndpoint() => 'usersettings';

  /// Kullanıcı ayarlarını getir
  @override
  Future<UserSettingsModel?> getUserSettings(String userId) async {
    try {
      final response = await dio.get('${getEndpoint()}/$userId');

      if (response.data['Success'] == true) {
        if (response.data['Data'] == null) {
          print('⚠️ [UserSettingsRepository] No settings found for user: $userId');
          return null;
        }
        print('✅ [UserSettingsRepository] Settings fetched for user: $userId');
        return UserSettingsModel.fromJson(response.data['Data']);
      } else {
        print('❌ [UserSettingsRepository] API returned Success=false');
        return null;
      }
    } on DioException catch (e) {
      // Dio'ya özel hata yakalama (404 kontrolü için en sağlıklı yol)
      if (e.response?.statusCode == 404) {
        print('ℹ️ [UserSettingsRepository] User settings not found (404) for: $userId');
        return null; 
      }
      
      print('💥 [UserSettingsRepository] Dio Error: ${e.message}');
      // Overlay hatasını engellemek için burada handleException çağırmak yerine 
      // hatayı yukarı fırlatıp controller'da yakalayabilirsin.
      rethrow; 
    } catch (e) {
      print('💥 [UserSettingsRepository] Unknown Error: $e');
      return null;
    }
  }

  /// Yeni kullanıcı ayarları oluştur
  @override
  Future<UserSettingsModel> createUserSettings(UserSettingsCreateDto createDto) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: createDto.toJson(),
      );

      if (response.data['Success'] == true) {
        print('✅ [UserSettingsRepository] Settings created for user: ${createDto.userId}');
        return UserSettingsModel.fromJson(response.data['Data']);
      } else {
        print('❌ [UserSettingsRepository] API returned Success=false');
        print('💬 Message: ${response.data['Message']}');
        throw response.data['Message'] ?? 'Failed to create user settings';
      }
    } catch (e) {
      print('💥 [UserSettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Kullanıcı ayarlarını güncelle
  @override
  Future<bool> updateUserSettings(String userId, UserSettingsUpdateDto updateDto) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/$userId',
        data: updateDto.toJson(),
      );

      if (response.data['Success'] == true) {
        print('✅ [UserSettingsRepository] Settings updated for user: $userId');
        return true;
      } else {
        print('❌ [UserSettingsRepository] Update failed: ${response.data['Message']}');
        return false;
      }
    } catch (e) {
      print('💥 [UserSettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Kullanıcı ayarlarını sil
  @override
  Future<bool> deleteUserSettings(String userId) async {
    try {
      final response = await dio.delete('${getEndpoint()}/$userId');

      if (response.data['Success'] == true) {
        print('✅ [UserSettingsRepository] Settings deleted for user: $userId');
        return true;
      } else {
        print('❌ [UserSettingsRepository] Delete failed: ${response.data['Message']}');
        return false;
      }
    } catch (e) {
      print('💥 [UserSettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Mevcut fiyat kategorilerini listele
  @override
  Future<List<PriceCategoryInfo>> getAvailablePriceCategories() async {
    try {
      final response = await dio.get('${getEndpoint()}/price-categories');
      
      if (response.data['Success'] == true) {
        final List<dynamic> categoriesJson = response.data['Data'] ?? [];
        return categoriesJson
            .map((json) => PriceCategoryInfo.fromJson(json))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch price categories';
      }
    } catch (e) {
      print('💥 [UserSettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Kullanıcının fiyat kategorisini getir
  @override
  Future<String> getUserPriceCategory(String? userId) async {
    try {
      if (userId == null || userId.isEmpty) {
        return 'A'; // Default
      }

      final response = await dio.get('${getEndpoint()}/$userId/category');

      if (response.data['Success'] == true) {
        final category = response.data['Data'] ?? 'A';
        print('✅ [UserSettingsRepository] Price category for user $userId: $category');
        return category;
      } else {
        print('⚠️ [UserSettingsRepository] Failed to get category, returning default');
        return 'A';
      }
    } catch (e) {
      print('💥 [UserSettingsRepository] Exception caught: $e');
      return 'A';
    }
  }

  // TApiRepositoryController'dan gelen abstract metotları implement et
  @override
  Future<String> addItem(UserSettingsModel item) async {
    final createDto = UserSettingsCreateDto(
      userId: item.userId,
      priceCategory: item.priceCategory,
      canBypassPayment: item.canBypassPayment,
      canOrderWithoutStock: item.canOrderWithoutStock,
      creditLimit: item.creditLimit,
      customDiscountRate: item.customDiscountRate,
      minimumOrderAmount: item.minimumOrderAmount,
      adminNotes: item.adminNotes,
    );
    
    final created = await createUserSettings(createDto);
    return created.userSettingsId;
  }

  @override
  Future<List<UserSettingsModel>> fetchAllItems() async {
    try {
      final response = await dio.get(getEndpoint());

      if (response.data['Success'] == true) {
        final List<dynamic> settingsJson = response.data['Data'] ?? [];
        print('🎉 [UserSettingsRepository] All settings fetched: ${settingsJson.length} items');
        return settingsJson
            .map((json) => UserSettingsModel.fromJson(json))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch all settings';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<UserSettingsModel> fetchSingleItem(String id) async {
    final settings = await getUserSettings(id);
    if (settings == null) {
      throw 'User settings not found for user: $id';
    }
    return settings;
  }

  @override
  Future<void> updateItem(UserSettingsModel item) async {
    final updateDto = UserSettingsUpdateDto(
      priceCategory: item.priceCategory,
      canBypassPayment: item.canBypassPayment,
      canOrderWithoutStock: item.canOrderWithoutStock,
      creditLimit: item.creditLimit,
      usedCredit: item.usedCredit,
      customDiscountRate: item.customDiscountRate,
      minimumOrderAmount: item.minimumOrderAmount,
      adminNotes: item.adminNotes,
      isActive: item.isActive,
    );
    
    await updateUserSettings(item.userId, updateDto);
  }

  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    final updateDto = UserSettingsUpdateDto(
      priceCategory: json['priceCategory'],
      canBypassPayment: json['canBypassPayment'],
      canOrderWithoutStock: json['canOrderWithoutStock'],
      creditLimit: json['creditLimit']?.toDouble(),
      usedCredit: json['usedCredit']?.toDouble(),
      customDiscountRate: json['customDiscountRate']?.toDouble(),
      minimumOrderAmount: json['minimumOrderAmount']?.toDouble(),
      adminNotes: json['adminNotes'],
      isActive: json['isActive'],
    );
    
    await updateUserSettings(id, updateDto);
  }

  @override
  Future<void> deleteItem(UserSettingsModel item) async {
    await deleteUserSettings(item.userId);
  }
}