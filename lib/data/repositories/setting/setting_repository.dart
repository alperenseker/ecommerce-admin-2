import '../../../features/erp_management/models/global_switches_model.dart';
import '../../../features/personalization/models/setting_model.dart';

abstract class SettingsRepository {
  Future<SettingsModel> getSettings();
  Future<void> registerSettings(SettingsModel setting);
  Future<void> updateSettingDetails(SettingsModel updatedSetting);
  Future<void> updateSingleField(String id, Map<String, dynamic> json);

  /// İki genel anahtarı okur (`GET /api/settings`).
  ///
  /// Bilerek [SettingsModel]'den ayrı: vergi/kargo/puan ekranı bu alanları
  /// taşımıyor, tek sahibi Şirketler ekranındaki "Genel ayarlar" kartı.
  Future<GlobalSwitchesModel> getGlobalSwitches();

  /// Tek bir genel anahtarı çevirir (`PUT /api/settings`, **kısmi**).
  ///
  /// Yalnız verilen alan gönderilir; vergi, kargo, puan gibi diğer ayarlar
  /// gövdeye girmediği için **ezilmez**.
  ///
  /// ⚠️ Faz 29 alanları ([retailRegistrationEnabled], [companyRegistrationEnabled],
  /// [paymentMode]) yalnız `superAdmin` tarafından yazılabilir (K29.6);
  /// `admin` çağırırsa API **403** döner. Panel bu üçünü zaten kilitli
  /// gösteriyor — kilit arayüz kolaylığı, gerçek kapı sunucuda.
  Future<void> updateGlobalSwitches({
    bool? hidePricesForGuests,
    bool? syncSchedulerEnabled,
    bool? retailRegistrationEnabled,
    bool? companyRegistrationEnabled,
    String? paymentMode,
    bool? orderWithoutStockForAll,
  });
}