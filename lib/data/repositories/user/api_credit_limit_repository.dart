import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/personalization/models/user_credit_limit_model.dart';
import '../../abstract/api_base_repository.dart';
import 'credit_limit_repository.dart';

/// Faz 28 — şirket başına kredi uçlarının REST uygulaması.
///
/// Desen `ApiPriceCategoryRepository`'nin müşteri atama uçlarıyla birebir aynı:
/// yanıt hem PascalCase hem camelCase karşılanıyor, API'nin kendi hata mesajı
/// ("Şirket bulunamadı: …") kullanıcıya olduğu gibi taşınıyor.
class ApiCreditLimitRepository extends TApiRepositoryController<UserCreditLimit>
    implements CreditLimitRepository {
  static ApiCreditLimitRepository get instance => Get.find();

  ApiCreditLimitRepository()
      : super(
          fromJson: (json) => UserCreditLimit.fromJson(json),
          // Satırlar yalnız toplu uçtan yazılıyor; taban sınıfın tekil
          // POST/PUT yolları bu kaynakta kullanılmıyor.
          toJson: (_) => <String, dynamic>{},
          getId: (row) => row.erpSourceId,
        );

  @override
  String getEndpoint() => 'credit-limits';

  @override
  Future<List<UserCreditLimit>> getUserLimits(String userId) async {
    try {
      final response = await dio.get('users/$userId/credit-limits');

      if (_succeeded(response.data)) return _parse(response.data);

      throw _message(response.data) ?? 'Müşteri kredi limitleri alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<UserCreditLimit>> saveUserLimits(
    String userId,
    List<UserCreditLimitItem> limits,
  ) async {
    try {
      final response = await dio.put(
        'users/$userId/credit-limits',
        data: {'limits': limits.map((l) => l.toJson()).toList()},
      );

      if (_succeeded(response.data)) {
        // Uç kaydettikten sonra güncel satırları geri veriyor; ekran onu kullanıyor.
        return _parse(response.data);
      }

      throw _message(response.data) ?? 'Müşteri kredi limitleri kaydedilemedi';
    } catch (e) {
      throw _describe(e);
    }
  }

  List<UserCreditLimit> _parse(dynamic data) {
    final list = (data['data'] ?? data['Data'] ?? []) as List<dynamic>;
    return list
        .map((json) => UserCreditLimit.fromJson(json as Map<String, dynamic>))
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
