import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/personalization/models/user_company_setting_model.dart';
import '../../abstract/api_base_repository.dart';
import 'company_settings_repository.dart';

/// Şirket başına müşteri ayarı uçlarının REST uygulaması.
///
/// Desen `ApiCreditLimitRepository` ile birebir aynı: yanıt hem PascalCase hem
/// camelCase karşılanıyor, API'nin kendi hata mesajı ("Şirket bulunamadı: …")
/// kullanıcıya olduğu gibi taşınıyor.
class ApiCompanySettingsRepository extends TApiRepositoryController<UserCompanySetting>
    implements CompanySettingsRepository {
  static ApiCompanySettingsRepository get instance => Get.find();

  ApiCompanySettingsRepository()
      : super(
          fromJson: (json) => UserCompanySetting.fromJson(json),
          // Satırlar yalnız toplu uçtan yazılıyor; taban sınıfın tekil
          // POST/PUT yolları bu kaynakta kullanılmıyor.
          toJson: (_) => <String, dynamic>{},
          getId: (row) => row.erpSourceId,
        );

  @override
  String getEndpoint() => 'company-settings';

  @override
  Future<List<UserCompanySetting>> getCompanySettings(String userId) async {
    try {
      final response = await dio.get('users/$userId/company-settings');

      if (_succeeded(response.data)) return _parse(response.data);

      throw _message(response.data) ?? 'Müşterinin şirket ayarları alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<UserCompanySetting>> saveCompanySettings(
    String userId,
    List<UserCompanySettingItem> settings,
  ) async {
    try {
      final response = await dio.put(
        'users/$userId/company-settings',
        data: {'settings': settings.map((s) => s.toJson()).toList()},
      );

      if (_succeeded(response.data)) {
        // Uç kaydettikten sonra güncel satırları geri veriyor; ekran onu kullanıyor.
        return _parse(response.data);
      }

      throw _message(response.data) ?? 'Müşterinin şirket ayarları kaydedilemedi';
    } catch (e) {
      throw _describe(e);
    }
  }

  List<UserCompanySetting> _parse(dynamic data) {
    final list = (data['data'] ?? data['Data'] ?? []) as List<dynamic>;
    return list
        .map((json) => UserCompanySetting.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  bool _succeeded(dynamic data) {
    if (data is! Map) return false;
    return (data['success'] ?? data['Success']) == true;
  }

  String? _message(dynamic data) {
    if (data is! Map) return null;
    final message = data['message'] ?? data['Message'];
    return message?.toString();
  }

  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null && message.isNotEmpty) return message;
    }
    return handleException(e);
  }
}
