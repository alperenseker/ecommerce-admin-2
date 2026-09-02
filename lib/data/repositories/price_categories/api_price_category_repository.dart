import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/erp_management/models/price_category_model.dart';
import '../../abstract/api_base_repository.dart';
import 'price_category_repository.dart';

/// Fiyat listesi uçlarının REST uygulaması.
///
/// ⚠️ Bu uçlar **PascalCase** JSON döndürüyor (tipli model), `erp-sources`
/// camelCase — modeller ikisini de karşılıyor.
class ApiPriceCategoryRepository extends TApiRepositoryController<PriceCategoryModel>
    implements PriceCategoryRepository {
  static ApiPriceCategoryRepository get instance => Get.find();

  ApiPriceCategoryRepository()
      : super(
          fromJson: (json) => PriceCategoryModel.fromJson(json),
          // Kategori panelden oluşturulmuyor: satırların sahibi 1C senkronu.
          toJson: (_) => <String, dynamic>{},
          getId: (category) => category.id,
        );

  @override
  String getEndpoint() => 'price-categories';

  @override
  Future<List<PriceCategoryModel>> getByErpSource(
    String erpSourceId, {
    bool includeInactive = false,
    bool onlyVisible = false,
  }) async {
    try {
      final response = await dio.get(
        'erp-sources/$erpSourceId/price-categories',
        queryParameters: {
          if (includeInactive) 'includeInactive': true,
          if (onlyVisible) 'onlyVisible': true,
        },
      );

      if (_succeeded(response.data)) {
        return _parseList(response.data);
      }

      throw _message(response.data) ?? 'Fiyat listeleri alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<void> updatePriceCategory(String id, PriceCategoryUpdateDto dto) async {
    final body = dto.toJson();
    if (body.isEmpty) return;

    try {
      final response = await dio.put('${getEndpoint()}/$id', data: body);

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? 'Fiyat listesi güncellenemedi';
      }
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<PriceCategorySyncResultModel> syncFromErp(String erpSourceId) async {
    try {
      final response = await dio.post('erp-sources/$erpSourceId/price-categories/sync');

      if (_succeeded(response.data)) {
        final data = response.data['data'] ?? response.data['Data'];
        return PriceCategorySyncResultModel.fromJson(
          (data as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
        );
      }

      throw _message(response.data) ?? 'Kategoriler 1C\'den tazelenemedi';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<UserPriceCategoryAssignment>> getUserAssignments(String userId) async {
    try {
      final response = await dio.get('users/$userId/price-categories');

      if (_succeeded(response.data)) {
        return _parseAssignments(response.data);
      }

      throw _message(response.data) ?? 'Müşteri fiyat listeleri alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<UserPriceCategoryAssignment>> saveUserAssignments(
    String userId,
    List<UserPriceCategoryItem> assignments,
  ) async {
    try {
      final response = await dio.put(
        'users/$userId/price-categories',
        data: {'assignments': assignments.map((a) => a.toJson()).toList()},
      );

      if (_succeeded(response.data)) {
        // Uç kaydettikten sonra güncel atamaları geri veriyor; ekran onu kullanıyor.
        return _parseAssignments(response.data);
      }

      throw _message(response.data) ?? 'Müşteri fiyat listeleri kaydedilemedi';
    } catch (e) {
      throw _describe(e);
    }
  }

  List<PriceCategoryModel> _parseList(dynamic data) {
    final list = (data['data'] ?? data['Data'] ?? []) as List<dynamic>;
    return list
        .map((json) => PriceCategoryModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  List<UserPriceCategoryAssignment> _parseAssignments(dynamic data) {
    final list = (data['data'] ?? data['Data'] ?? []) as List<dynamic>;
    return list
        .map((json) => UserPriceCategoryAssignment.fromJson(json as Map<String, dynamic>))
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

  /// API'nin kendi hata mesajını ("bu şirkete ait değil" gibi) taşır.
  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null && message.isNotEmpty) return message;
    }
    return handleException(e);
  }
}
