import '../../../features/erp_management/models/warehouse_model.dart';

/// FAZ 46 — şirketlerin 1C depoları (`WarehousesController`, `admin,superAdmin`,
/// kapsam sunucuda).
abstract class WarehouseRepository {
  /// `GET /api/warehouses[?erpSource={kod|id}]` — kapsamdaki depolar; sıra:
  /// şirket sırası, sonra stoklu ürün sayısı azalan, ad. Kapsam dışı şirket
  /// istenirse 404. FAZ 46 SQL'i koşulmamışsa boş liste + mesaj.
  Future<WarehouseList> getWarehouses({String? erpSource});

  /// `GET /api/warehouses/products?warehouses=g1,g2[&erpSource=]` — seçili
  /// depolardan **en az birinde** şu an fiziksel stoğu olan kapsamdaki
  /// ürünler (K46.2).
  Future<List<WarehouseProductStock>> getProductsInWarehouses(
    List<String> warehouseGuids, {
    String? erpSource,
  });
}
