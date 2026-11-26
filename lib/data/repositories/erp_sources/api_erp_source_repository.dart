import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/erp_management/models/erp_source_model.dart';
import '../../../features/erp_management/models/sync_run_model.dart';
import '../../../features/erp_management/models/warehouse_model.dart';
import '../../../utils/constants/text_strings.dart';
import '../../abstract/api_base_repository.dart';
import 'erp_source_repository.dart';

/// `erp_sources` uçlarının REST uygulaması.
///
/// ⚠️ Bu controller **camelCase** JSON döndürüyor (anonim nesne kuruyor),
/// fiyat kategorisi uçları ise PascalCase — modeller ikisini de karşılıyor.
class ApiErpSourceRepository extends TApiRepositoryController<ErpSourceModel>
    implements ErpSourceRepository {
  static ApiErpSourceRepository get instance => Get.find();

  ApiErpSourceRepository()
      : super(
          fromJson: (json) => ErpSourceModel.fromJson(json),
          // Şirket panelden oluşturulmuyor; yalnız güncelleniyor.
          toJson: (_) => <String, dynamic>{},
          getId: (source) => source.id,
        );

  @override
  String getEndpoint() => 'erp-sources';

  @override
  Future<List<ErpSourceModel>> getErpSources() async {
    try {
      final response = await dio.get(getEndpoint());

      if (_succeeded(response.data)) {
        final list = (response.data['data'] ?? response.data['Data'] ?? []) as List<dynamic>;
        return list
            .map((json) => ErpSourceModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      throw _message(response.data) ?? 'Şirket listesi alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<void> setGuestPriceVisibility(
    String id, {
    bool? hidePricesForGuests,
    bool useGlobal = false,
  }) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$id/guest-prices',
        data: {
          'useGlobal': useGlobal,
          if (!useGlobal) 'hidePricesForGuests': hidePricesForGuests,
        },
      );

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? 'Misafir fiyat anahtarı güncellenemedi';
      }
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<void> setDefaultPriceCategory(String id, String priceCategoryId) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$id/default-price-category',
        data: {'priceCategoryId': priceCategoryId},
      );

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? 'Varsayılan fiyat listesi güncellenemedi';
      }
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<StockWarehousesResult> setStockWarehouses(
    String id,
    List<String> warehouseGuids, {
    required bool dryRun,
  }) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$id/stock-warehouses',
        data: {'warehouseGuids': warehouseGuids, 'dryRun': dryRun},
      );

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? TTexts.somethingWentWrong.tr;
      }

      final data = response.data['data'] ?? response.data['Data'];
      return StockWarehousesResult.fromJson(
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
        message: _message(response.data) ?? '',
      );
    } on DioException catch (e) {
      // 400: şirkette olmayan depo — sunucu hangileri olduğunu `unknown`
      // dizisinde veriyor; mesaja eklenir ki admin neyin reddedildiğini görsün.
      final body = e.response?.data;
      final unknown = body is Map && body['unknown'] is List
          ? (body['unknown'] as List).map((g) => g.toString()).join(', ')
          : '';
      final message = describeApiError(e);
      throw unknown.isEmpty ? message : '$message ($unknown)';
    } catch (e) {
      throw describeApiError(e);
    }
  }

  @override
  Future<void> updateErpSource(String id, ErpSourceUpdateDto dto) async {
    final body = dto.toJson();
    if (body.isEmpty) return;

    try {
      final response = await dio.put('${getEndpoint()}/$id', data: body);

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? 'Şirket güncellenemedi';
      }
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<SyncRunModel>?> getLatestSyncRuns() async {
    try {
      final response = await dio.get('sync-runs/latest');

      if (_succeeded(response.data)) {
        final list = (response.data['data'] ?? response.data['Data'] ?? []) as List<dynamic>;
        return list
            .map((json) => SyncRunModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      return null;
    } on DioException catch (e) {
      // Faz 9 deploy edilmemişse uç yok — ekran bu alana bağlanmıyor,
      // özet gizleniyor ve geri kalan çalışmaya devam ediyor.
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<String> triggerSync(String id) async {
    try {
      // Arka plan kipi: kilit ve koşu satırı istek içinde alınıyor, iş sonra
      // sürüyor. Uzun koşuda panelin isteği zaman aşımına düşmesin diye.
      final response = await dio.post('${getEndpoint()}/$id/sync?background=true');

      if (_succeeded(response.data)) {
        return _message(response.data) ?? 'Senkron arka planda başlatıldı.';
      }

      throw _message(response.data) ?? 'Senkron başlatılamadı';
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

  /// API'nin kendi hata mesajını (409 "koşu sürüyor", 400 "kategori bu şirkete
  /// ait değil" gibi) kullanıcıya taşır; yoksa genel çeviriye düşer.
  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null && message.isNotEmpty) return message;
    }
    return handleException(e);
  }
}
