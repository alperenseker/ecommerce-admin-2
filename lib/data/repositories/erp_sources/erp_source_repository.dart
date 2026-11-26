import '../../../features/erp_management/models/erp_source_model.dart';
import '../../../features/erp_management/models/sync_run_model.dart';
import '../../../features/erp_management/models/warehouse_model.dart';

/// Şirket (1C bağlantısı) kayıt defteri uçları — hepsi `admin,superAdmin`.
abstract class ErpSourceRepository {
  /// `GET /api/erp-sources` — pasifler dahil, `sortOrder`'a göre sıralı.
  Future<List<ErpSourceModel>> getErpSources();

  /// `PUT /api/erp-sources/{id}` — yalnız gövdede gönderilen alanlar değişir.
  Future<void> updateErpSource(String id, ErpSourceUpdateDto dto);

  /// `PATCH /api/erp-sources/{id}/guest-prices` — Faz 28.
  ///
  /// Misafire fiyat gizleme anahtarı **şirket başına**. `PUT` ucundan farklı
  /// olarak `admin`'e de açık: bağlantı ve senkron alanlarına yaklaşmayan
  /// **tek alanlı** dar uç.
  ///
  /// [useGlobal] true gönderilirse şirket kendi kararını bırakır ve genel
  /// ayardaki `hidePricesForGuests` yedeğine döner.
  Future<void> setGuestPriceVisibility(
    String id, {
    bool? hidePricesForGuests,
    bool useGlobal = false,
  });

  /// `PATCH /api/erp-sources/{id}/default-price-category` — Faz 33.
  ///
  /// Şirketin **misafir varsayılan fiyat listesi**. `PUT` ucundan farklı
  /// olarak `admin`'e de açık: varsayılan liste ortak kaynak değil, o
  /// şirketin kendi ticari kararı (K33.1).
  ///
  /// [priceCategoryId] **zorunlu** ve o şirketin aktif bir listesi olmalı.
  /// Bu uç varsayılanı **temizleyemez** (K33.4) — boş değer 400 döner.
  Future<void> setDefaultPriceCategory(String id, String priceCategoryId);

  /// `PATCH /api/erp-sources/{id}/stock-warehouses` — FAZ 46 (K46.4).
  ///
  /// Site stoğunun hangi depolardan hesaplanacağı, **şirket başına**. Dar uç
  /// (`guest-prices` / `default-price-category` deseni): `admin` kendi
  /// şirketinde, `superAdmin` hepsinde; kapsam dışı 404.
  ///
  /// [warehouseGuids] **boş** = bütün depolar (ayar kapalı, bugünkü davranış).
  /// [dryRun] açıkken hiçbir şey yazılmaz, yalnız önizleme döner. Etki bir
  /// sonraki senkronda. Şirkette olmayan GUID → 400 (mesaja eklenir).
  Future<StockWarehousesResult> setStockWarehouses(
    String id,
    List<String> warehouseGuids, {
    required bool dryRun,
  });

  /// `GET /api/sync-runs/latest` — her şirketin son koşusu.
  /// Uç yoksa (Faz 9 deploy edilmemişse) **null** döner, hata fırlatmaz.
  Future<List<SyncRunModel>?> getLatestSyncRuns();

  /// `POST /api/erp-sources/{id}/sync?background=true` — manuel tetik.
  /// O şirkette bir koşu sürüyorsa API 409 döner ve mesajı yukarı taşınır.
  Future<String> triggerSync(String id);
}
