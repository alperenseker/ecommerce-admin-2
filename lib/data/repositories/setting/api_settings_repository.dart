import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/erp_management/models/global_switches_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/setting_model.dart';
import 'package:get/get.dart';

import 'setting_repository.dart';

class ApiSettingsRepository extends TApiRepositoryController<SettingsModel>
    implements SettingsRepository {
  
  static ApiSettingsRepository get instance => Get.find();
  
  ApiSettingsRepository() : super(
    fromJson: (json) => SettingsModel.fromJson(json),
    toJson: (setting) => setting.toJson(),
    getId: (setting) => setting.id ?? '', // SettingsModel'de id varsa
  );

  @override
  String getEndpoint() => 'settings';

  /// Global ayarları getir
  @override
  Future<SettingsModel> getSettings() async {
    try {
      final response = await dio.get(getEndpoint());

      if (response.data['success'] == true) {
        print('✅ [SettingsRepository] Settings fetched successfully');
        return SettingsModel.fromJson(response.data['data']);
      } else {
        print('❌ [SettingsRepository] API returned success=false');
        throw response.data['message'] ?? 'Failed to fetch settings';
      }
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Global ayarları oluştur/kaydet
  @override
  Future<void> registerSettings(SettingsModel setting) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: setting.toJson(),
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to create settings';
      }
      
      print('✅ [SettingsRepository] Settings created successfully');
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Global ayarları güncelle
  @override
  Future<void> updateSettingDetails(SettingsModel updatedSetting) async {
    try {
      final response = await dio.put(
        getEndpoint(),
        data: updatedSetting.toJson(),
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update settings';
      }
      
      print('✅ [SettingsRepository] Settings updated successfully');
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Faz 10 — iki genel anahtarı okur.
  @override
  Future<GlobalSwitchesModel> getGlobalSwitches() async {
    try {
      final response = await dio.get(getEndpoint());

      if (response.data['success'] == true) {
        return GlobalSwitchesModel.fromJson(
          (response.data['data'] as Map).cast<String, dynamic>(),
        );
      }

      throw response.data['message'] ?? 'Genel ayarlar okunamadı';
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Faz 10 / Faz 31 — tek bir genel anahtarı çevirir.
  ///
  /// Gövdeye **yalnız** değişen alan konuyor: `PUT /api/settings` kısmi
  /// çalıştığı için vergi/kargo/puan ayarları olduğu gibi kalıyor.
  /// ⚠️ Uç `superAdmin` istiyor — **403 alınırsa sebebi budur**, uç kaybolmuş
  /// değildir (K29.6).
  ///
  /// 🔴 `PATCH` DEĞİL `PUT`: `PATCH /api/settings` sunucudaki 60 sn'lik
  /// `GlobalSettingsRegistry` önbelleğini **düşürmüyor**, `PUT` düşürüyor
  /// (`00-BAGLAM.md` bölüm 4). Anahtarın etkisi anında görünsün diye yol budur.
  @override
  Future<void> updateGlobalSwitches({
    bool? hidePricesForGuests,
    bool? syncSchedulerEnabled,
    bool? retailRegistrationEnabled,
    bool? companyRegistrationEnabled,
    String? paymentMode,
    bool? orderWithoutStockForAll,
  }) async {
    final body = <String, dynamic>{};
    if (hidePricesForGuests != null) body['HidePricesForGuests'] = hidePricesForGuests;
    if (syncSchedulerEnabled != null) body['SyncSchedulerEnabled'] = syncSchedulerEnabled;
    // Faz 29 anahtarları — üçü de aynı kısmi gövdeden geçiyor.
    if (retailRegistrationEnabled != null) {
      body['RetailRegistrationEnabled'] = retailRegistrationEnabled;
    }
    if (companyRegistrationEnabled != null) {
      body['CompanyRegistrationEnabled'] = companyRegistrationEnabled;
    }
    if (paymentMode != null) body['PaymentMode'] = paymentMode;
    // FAZ 48
    if (orderWithoutStockForAll != null) {
      body['OrderWithoutStockForAll'] = orderWithoutStockForAll;
    }
    if (body.isEmpty) return;

    try {
      final response = await dio.put(getEndpoint(), data: body);

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Genel ayar güncellenemedi';
      }

      print('✅ [SettingsRepository] Global switches updated: ${body.keys.join(', ')}');
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Belirli bir alanı güncelle
  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$id',
        data: json,
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update field';
      }

      print('✅ [SettingsRepository] Field updated successfully');
    } catch (e) {
      print('💥 [SettingsRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

}