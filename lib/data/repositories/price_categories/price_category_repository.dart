import '../../../features/erp_management/models/price_category_model.dart';

/// Fiyat listesi ve müşteri ataması uçları.
///
/// Okuma uçları giriş yapmış herkese açık; yazma uçları ve müşteri ataması
/// `admin,superAdmin` istiyor.
abstract class PriceCategoryRepository {
  /// `GET /api/erp-sources/{id}/price-categories`
  ///
  /// [includeInactive] 1C'de silinmiş kategorileri de getirir (yalnız admin).
  /// [onlyVisible] yalnız müşteriye sunulanları getirir.
  Future<List<PriceCategoryModel>> getByErpSource(
    String erpSourceId, {
    bool includeInactive = false,
    bool onlyVisible = false,
  });

  /// `PUT /api/price-categories/{id}` — görünen ad, görünürlük, sıra.
  Future<void> updatePriceCategory(String id, PriceCategoryUpdateDto dto);

  /// `POST /api/erp-sources/{id}/price-categories/sync` — kategorileri 1C'den
  /// tazeler. **1C'ye hiçbir şey yazılmaz**, `Справочник.ВидыЦен` okunur.
  Future<PriceCategorySyncResultModel> syncFromErp(String erpSourceId);

  /// `GET /api/users/{userId}/price-categories` — ataması olmayan şirket de
  /// listede döner (kategori alanları null).
  Future<List<UserPriceCategoryAssignment>> getUserAssignments(String userId);

  /// `PUT /api/users/{userId}/price-categories` — topluca kaydeder.
  /// Listede olmayan şirkete dokunulmaz; `priceCategoryId` boş gönderilen
  /// şirketin ataması **silinir**.
  Future<List<UserPriceCategoryAssignment>> saveUserAssignments(
    String userId,
    List<UserPriceCategoryItem> assignments,
  );
}
