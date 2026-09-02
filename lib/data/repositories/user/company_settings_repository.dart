import '../../../features/personalization/models/user_company_setting_model.dart';

/// Müşterinin **şirket başına** ayarları: stoksuz sipariş yetkisi, özel
/// indirim oranı, minimum sipariş tutarı.
///
/// `CreditLimitRepository`'nin kardeşi. İki uç da `admin,superAdmin` istiyor ve
/// **kapsamlı**: `admin` yalnız kendi şirketinin satırını görür ve yazar;
/// kapsam dışı şirket gövdeye konursa API isteğin **tamamını** 404 ile
/// reddeder.
abstract class CompanySettingsRepository {
  /// `GET /api/users/{userId}/company-settings`
  ///
  /// Yalnız kapsamdaki şirketler döner. Satırı olmayan şirket de listede gelir
  /// (`hasRow == false`).
  Future<List<UserCompanySetting>> getCompanySettings(String userId);

  /// `PUT /api/users/{userId}/company-settings` — topluca kaydeder.
  /// Listede olmayan şirkete dokunulmaz; `remove: true` gönderilen şirketin
  /// satırı **silinir**.
  Future<List<UserCompanySetting>> saveCompanySettings(
    String userId,
    List<UserCompanySettingItem> settings,
  );
}
