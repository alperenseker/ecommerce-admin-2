import 'package:cwt_ecommerce_admin_panel/features/dashboard/models/order_stats_by_status_model.dart.dart';
import '../../../features/dashboard/models/order_stats_model.dart';
import '../../../features/dashboard/models/source_stats_model.dart';

/// Sipariş istatistikleri (salt okunur, sunucuda hesaplanıyor).
///
/// **Faz 24 — şirket kapsamı.** Her okuma yolu isteğe bağlı `erpSourceId`
/// alıyor: bu **yalnız superAdmin'in şirket seçicisidir**
/// (`AppScopeController.filterSourceId`). Normal adminin daralması sunucudaki
/// kapsamdan geliyor (Faz 18) — panel kapsamı yeniden uygulamıyor. Kapsam dışı
/// bir şirket gönderilirse uç **404** döner (karar K8).
abstract class OrderStatsRepository {
  /// Genel toplamlar. [start] dâhil, [end] **hariç** — dönem sınırında iki
  /// dönem çakışmasın diye (kartlar "bu yıl" / "geçen yıl" bunu kullanıyor).
  Future<OrderStatsModel> fetchOrderStats({
    String? erpSourceId,
    DateTime? start,
    DateTime? end,
  });

  Future<OrderStatsByStatusModel> fetchOrderStatsByStatus({String? erpSourceId});

  Future<OrderStatsModel> fetchDailyStats(DateTime date, {String? erpSourceId});

  /// Faz 24 — **şirket kırılımı**: dönem içindeki ciro/sipariş sayısı şirket
  /// başına. Uç kapsamla süzülü döndüğü için `admin` yalnız kendi şirketlerini
  /// görür; panel kırılımı yine de yalnız superAdmin'e gösteriyor.
  Future<List<SourceStatsModel>> fetchStatsBySource({
    DateTime? start,
    DateTime? end,
  });

  // Generic CRUD methods (to match base repository interface)
  Future<OrderStatsModel> fetchSingleItem(String id);
  Future<List<OrderStatsModel>> fetchAllItems();
  Future<String> addItem(OrderStatsModel item);
  Future<void> updateItem(OrderStatsModel item);
  Future<void> updateSingleField(String id, Map<String, dynamic> json);
  Future<void> deleteItem(OrderStatsModel item);
}
