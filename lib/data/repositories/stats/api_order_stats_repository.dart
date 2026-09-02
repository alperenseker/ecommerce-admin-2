import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/dashboard/models/order_stats_by_status_model.dart.dart';
import 'package:cwt_ecommerce_admin_panel/features/dashboard/models/order_stats_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/dashboard/models/source_stats_model.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'order_stats_repository.dart';

/// Repository for order statistics (read-only, dynamically calculated)
///
/// Faz 24: tüm okuma yolları isteğe bağlı `erpSourceId` gönderiyor
/// (superAdmin'in şirket seçicisi) ve genel toplam ucu tarih aralığı alıyor.
/// Boş/`null` değerler sorgu dizesine **hiç konmuyor** — bugünkü davranış
/// (filtresiz = kapsamın tamamı) korunuyor.
class ApiOrderStatsRepository extends TApiRepositoryController<OrderStatsModel>
    implements OrderStatsRepository {

  static ApiOrderStatsRepository get instance => Get.find();

  ApiOrderStatsRepository() : super(
    fromJson: (json) => OrderStatsModel.fromJson(json['id'] ?? 'stats', json),
    toJson: (stats) => stats.toJson(),
    getId: (stats) => stats.id,
  );

  @override
  String getEndpoint() => 'order-stats';

  /// Ortak sorgu parametreleri. Şirket filtresi `AppScopeController`'dan
  /// geliyor ve superAdmin dışında **her zaman null** olur.
  Map<String, dynamic> _query({
    String? erpSourceId,
    DateTime? start,
    DateTime? end,
  }) {
    final params = <String, dynamic>{};
    if (erpSourceId != null && erpSourceId.isNotEmpty) {
      params['erpSourceId'] = erpSourceId;
    }
    if (start != null) params['startDate'] = start.toIso8601String();
    if (end != null) params['endDate'] = end.toIso8601String();
    return params;
  }

  // ==================== READ OPERATIONS ====================

  /// Get overall order statistics
  @override
  Future<OrderStatsModel> fetchOrderStats({
    String? erpSourceId,
    DateTime? start,
    DateTime? end,
  }) async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: _query(erpSourceId: erpSourceId, start: start, end: end),
      );

      if (response.data['success'] == true) {
        return OrderStatsModel.fromJson(
          response.data['data']['id'] ?? 'stats',
          response.data['data']
        );
      } else {
        throw response.data['message'] ?? 'Failed to fetch order stats';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Get order statistics by status
  @override
  Future<OrderStatsByStatusModel> fetchOrderStatsByStatus({String? erpSourceId}) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/by-status',
        queryParameters: _query(erpSourceId: erpSourceId),
      );

      if (response.data['success'] == true) {
        return OrderStatsByStatusModel.fromJson(
          response.data['data']['id'] ?? 'stats-by-status',
          response.data['data']
        );
      } else {
        throw response.data['message'] ?? 'Failed to fetch order stats by status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<OrderStatsModel> fetchDailyStats(DateTime date, {String? erpSourceId}) async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final response = await dio.get(
        '${getEndpoint()}/daily/$dateStr',
        queryParameters: _query(erpSourceId: erpSourceId),
      );

      if (response.data['success'] == true) {
        return OrderStatsModel.fromJson(
          response.data['data']['id'] ?? 'daily_stats',
          response.data['data']
        );
      } else {
        throw response.data['message'] ?? 'Failed to fetch daily stats';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Faz 24 — şirket kırılımı. Şirket filtresi **gönderilmiyor**: kırılımın
  /// amacı zaten şirketleri yan yana göstermek; daralma kapsamdan geliyor.
  @override
  Future<List<SourceStatsModel>> fetchStatsBySource({
    DateTime? start,
    DateTime? end,
  }) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/by-source',
        queryParameters: _query(start: start, end: end),
      );

      if (response.data['success'] == true) {
        final List<dynamic> rows = response.data['data'] ?? [];
        return rows
            .map((row) => SourceStatsModel.fromJson(Map<String, dynamic>.from(row)))
            .toList();
      } else {
        throw response.data['message'] ?? 'Failed to fetch stats by source';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  // ==================== UNSUPPORTED CRUD OPERATIONS ====================
  // Stats are dynamically calculated from orders, so these operations are not supported

  @override
  Future<String> addItem(OrderStatsModel item) async {
    throw UnsupportedError('Stats are calculated dynamically from orders');
  }

  @override
  Future<List<OrderStatsModel>> fetchAllItems() async {
    final stats = await fetchOrderStats();
    return [stats];
  }

  /// ⚠️ Kimliği **yok sayar** ve genel toplamı döndürür. Faz 24'ten önce
  /// dashboard "bu yıl"/"geçen yıl" kartlarını bununla dolduruyordu, yani dört
  /// kart da aynı (tüm zamanlar) sayıyı gösteriyor ve yüzde farkı **her zaman
  /// 0** çıkıyordu. Dönemli okuma artık [fetchOrderStats] `start`/`end` ile
  /// yapılıyor; bu yöntem yalnız temel arayüz sözleşmesi için duruyor.
  @override
  Future<OrderStatsModel> fetchSingleItem(String id) async {
    return await fetchOrderStats();
  }

  @override
  Future<void> updateItem(OrderStatsModel item) async {
    throw UnsupportedError('Stats are calculated dynamically from orders');
  }

  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    throw UnsupportedError('Stats are calculated dynamically from orders');
  }

  @override
  Future<void> deleteItem(OrderStatsModel item) async {
    throw UnsupportedError('Stats are calculated dynamically from orders');
  }
}
