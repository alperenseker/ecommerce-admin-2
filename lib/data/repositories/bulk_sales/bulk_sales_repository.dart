import '../../../features/product_management/models/bulk_sale_model.dart';

/// FAZ 49 — toplu satış grupları (`api/bulk-sale-groups`).
///
/// Kapsam sunucuda: `admin` yalnız **bütün ürünleri** kendi şirketlerine ait
/// olan grupları görür ve düzenler, diğerleri için API 404 döner.
abstract class BulkSalesRepository {
  /// Bütün gruplar, sitedeki sırayla (ürün satırları olmadan).
  Future<List<BulkSaleGroupModel>> fetchGroups();

  /// Tek grup, ürünleriyle.
  Future<BulkSaleGroupModel> fetchGroup(String id);

  /// [id] boşsa yeni grup açar, doluysa günceller. [items] listenin
  /// **tamamıdır**: sıra ve adetler dahil olduğu gibi yazılır.
  Future<void> saveGroup({
    String? id,
    required String name,
    required String description,
    required bool isActive,
    required int sortOrder,
    required List<BulkSaleItemModel> items,
  });

  /// Grubu sitede gösterir / gizler; başka alanına dokunmaz.
  Future<void> setActive(String id, bool isActive);

  /// Grubu siler. Ürünlerin kendisi silinmez.
  Future<void> deleteGroup(String id);
}
