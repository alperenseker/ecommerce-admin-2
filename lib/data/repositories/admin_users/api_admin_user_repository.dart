import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/admin_managment/models/admin_user_model.dart';
import '../../abstract/api_base_repository.dart';
import 'admin_user_repository.dart';

/// `/api/admin-users` uçlarının REST uygulaması (Faz 23).
///
/// ⚠️ Bu controller **camelCase** JSON döndürüyor (anonim nesne kuruyor);
/// model yine de iki yazımı da okuyor.
class ApiAdminUserRepository extends TApiRepositoryController<AdminUserModel>
    implements AdminUserRepository {
  static ApiAdminUserRepository get instance => Get.find();

  ApiAdminUserRepository()
      : super(
          fromJson: (json) => AdminUserModel.fromJson(json),
          // Yönetici hesabı bu uçtan oluşturulmuyor; yalnız ataması yazılıyor.
          toJson: (_) => <String, dynamic>{},
          getId: (user) => user.userId,
        );

  @override
  String getEndpoint() => 'admin-users';

  @override
  Future<List<AdminUserModel>> getAdminUsers() async {
    try {
      final response = await dio.get(getEndpoint());

      if (_succeeded(response.data)) {
        final list =
            (response.data['data'] ?? response.data['Data'] ?? []) as List<dynamic>;
        return list
            .map((json) => AdminUserModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw _message(response.data) ?? 'Yönetici listesi alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<String> setErpSources(String userId, List<String> erpSourceIds) async {
    try {
      // Gövde çıplak bir dizi: API `[FromBody] List<string>?` bekliyor.
      final response = await dio.put(
        '${getEndpoint()}/$userId/erp-sources',
        data: erpSourceIds,
      );

      if (_succeeded(response.data)) {
        return _message(response.data) ?? '';
      }

      throw _message(response.data) ?? 'Atamalar kaydedilemedi';
    } catch (e) {
      throw _describe(e);
    }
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

  /// API'nin kendi mesajını ("Tanınmayan şirket: …", "Yönetici bulunamadı.")
  /// kullanıcıya taşır; yoksa genel çeviriye düşer.
  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null && message.isNotEmpty) return message;
    }
    return handleException(e);
  }
}
