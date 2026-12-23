import 'package:dio/dio.dart';

import '../../../features/product_management/models/bulk_sale_model.dart';
import '../../abstract/dio_client.dart';
import 'bulk_sales_repository.dart';

/// [BulkSalesRepository]'nin REST uygulaması. Uç, varyant gruplarındaki gibi
/// küçük harfli `success` / `data` / `message` anahtarlarıyla cevap verir.
class ApiBulkSalesRepository implements BulkSalesRepository {
  final Dio dio = DioClient.instance;

  static const String _endpoint = 'bulk-sale-groups';

  @override
  Future<List<BulkSaleGroupModel>> fetchGroups() async {
    final data = await _send(() => dio.get(_endpoint)) as List<dynamic>;
    return data
        .map((json) => BulkSaleGroupModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<BulkSaleGroupModel> fetchGroup(String id) async {
    final data = await _send(() => dio.get('$_endpoint/$id'));
    return BulkSaleGroupModel.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> saveGroup({
    String? id,
    required String name,
    required String description,
    required bool isActive,
    required int sortOrder,
    required List<BulkSaleItemModel> items,
  }) async {
    final body = {
      'name': name,
      'description': description,
      'isActive': isActive,
      'sortOrder': sortOrder,
      'items': items.map((item) => item.toJson()).toList(),
    };

    await _send(() => id == null
        ? dio.post(_endpoint, data: body)
        : dio.put('$_endpoint/$id', data: body));
  }

  @override
  Future<void> setActive(String id, bool isActive) =>
      _send(() => dio.put('$_endpoint/$id', data: {'isActive': isActive}));

  @override
  Future<void> deleteGroup(String id) => _send(() => dio.delete('$_endpoint/$id'));

  /// İsteği gönderir ve `data`'yı döndürür. Hata, sunucunun mesajıyla
  /// (`String`) fırlatılır; ekranlar onu olduğu gibi gösterir.
  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Request failed';
      }
      return response.data['data'];
    } on DioException catch (e) {
      final data = e.response?.data;
      final message = data is Map ? data['message'] : null;
      if (message != null) throw message.toString();

      throw switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Connection timeout. Please check your internet connection.',
        DioExceptionType.connectionError =>
          'No internet connection. Please check your network.',
        _ => 'Request failed with status code: ${e.response?.statusCode}',
      };
    }
  }
}
