import 'package:get/get.dart';

import '../../../features/erp_management/models/warehouse_model.dart';
import '../../../utils/constants/text_strings.dart';
import '../../abstract/api_base_repository.dart';
import 'warehouse_repository.dart';

/// FAZ 46 — `WarehousesController` uçlarının REST uygulaması.
///
/// Bu uçlar API'nin varsayılan JSON ayarıyla **PascalCase** döndürüyor
/// (`Success`, `Data`, `Message`); `null` alan yazılmıyor.
class ApiWarehouseRepository extends TApiRepositoryController<WarehouseModel>
    implements WarehouseRepository {
  static ApiWarehouseRepository get instance => Get.find();

  ApiWarehouseRepository()
      : super(
          fromJson: (json) => WarehouseModel.fromJson(json),
          // Depolar panelden oluşturulmuyor: satırların sahibi 1C senkronu.
          toJson: (_) => <String, dynamic>{},
          getId: (warehouse) => warehouse.guid,
        );

  @override
  String getEndpoint() => 'warehouses';

  @override
  Future<WarehouseList> getWarehouses({String? erpSource}) async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      final data = response.data;
      if (!_succeeded(data)) {
        throw _message(data) ?? TTexts.somethingWentWrong.tr;
      }

      return WarehouseList(
        items: _rows(data).map(WarehouseModel.fromJson).toList(),
        message: _message(data) ?? '',
      );
    } catch (e) {
      throw describeApiError(e);
    }
  }

  @override
  Future<List<WarehouseProductStock>> getProductsInWarehouses(
    List<String> warehouseGuids, {
    String? erpSource,
  }) async {
    if (warehouseGuids.isEmpty) return const [];

    try {
      final response = await dio.get(
        '${getEndpoint()}/products',
        queryParameters: {
          'warehouses': warehouseGuids.join(','),
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      final data = response.data;
      if (!_succeeded(data)) {
        throw _message(data) ?? TTexts.somethingWentWrong.tr;
      }

      return _rows(data).map(WarehouseProductStock.fromJson).toList();
    } catch (e) {
      throw describeApiError(e);
    }
  }

  bool _succeeded(dynamic data) =>
      data is Map && (data['Success'] ?? data['success']) == true;

  String? _message(dynamic data) {
    if (data is! Map) return null;
    final message = (data['Message'] ?? data['message'])?.toString();
    return (message == null || message.isEmpty) ? null : message;
  }

  Iterable<Map<String, dynamic>> _rows(dynamic data) {
    final list = data is Map ? (data['Data'] ?? data['data']) : null;
    if (list is! List) return const [];
    return list.whereType<Map>().map((row) => Map<String, dynamic>.from(row));
  }
}
