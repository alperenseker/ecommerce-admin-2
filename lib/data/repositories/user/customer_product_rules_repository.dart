import 'dart:typed_data';

import '../../../features/personalization/models/customer_product_rule_model.dart';

/// FAZ 43 — müşteri kartının Faz 42 uçları: müşteri × ürün kuralları, kural
/// Excel'i ve fiyat listesi önerisi (K35.11).
///
/// Bütün uçlar `admin,superAdmin` istiyor ve **kapsamlı**: admin yalnız kendi
/// şirketinin ürünlerine ve müşterinin o şirketteki bilgisine dokunur; kapsam
/// dışı şirket ya da ürün 404 (403 değil — varlık sızmasın).
///
/// Katalog modu burada DEĞİL: `PUT /api/users/{id}/company-settings`
/// gövdesindeki `catalogMode` ([CompanySettingsRepository]). Öneriyi
/// "Uygula" mevcut `PUT /api/users/{id}/price-categories`'tir
/// ([PriceCategoryRepository]); atanan liste bekleyen öneriyle aynıysa sunucu
/// öneriyi kendiliğinden `applied` yapar.
abstract class CustomerProductRulesRepository {
  /// `GET /api/users/{userId}/product-rules?erpSource=` — kapsamdaki şirket
  /// başına blok. Yalnız kuralı olan ürünler gelir.
  Future<List<CustomerProductRuleCompany>> getRules(String userId, {String? erpSource});

  /// `PUT /api/users/{userId}/product-rules` — toplu upsert, **hep ya hiç**.
  /// Reddedilirse [CustomerProductRuleWriteException] (hiçbir satır yazılmadı).
  Future<CustomerProductRuleSaveResult> saveRules(
    String userId,
    List<CustomerProductRuleInput> rows,
  );

  /// `POST …/product-rules/excel/export` — müşteri × şirket dosyası.
  /// [allProducts]: şirketin bütün ürünleri (taslaklar dahil, silinmişler hariç).
  Future<CustomerRuleExportFile> exportExcel(
    String userId, {
    required String erpSource,
    required bool allProducts,
    required Map<String, String> labels,
  });

  /// `POST …/product-rules/excel/import?dryRun=` — satır hataları sonuçta
  /// döner (tek satır hatalıysa hiçbir şey yazılmaz); dosya düzeyindeki hata
  /// (başka müşterinin dosyası, kapsam dışı şirket …) fırlatılır.
  Future<CustomerRuleImportResult> importExcel(
    String userId,
    Uint8List bytes,
    String fileName, {
    required bool dryRun,
  });

  /// `GET /api/users/{userId}/price-suggestions`.
  Future<List<UserPriceSuggestion>> getPriceSuggestions(String userId);

  /// `POST …/price-suggestions/refresh?erpSource=` — müşterinin IIN'iyle 1C'de
  /// **okuma** script'i (`client-by-iin`). 1C'ye yazmaz, atama yapmaz.
  Future<PriceSuggestionRefreshResult> refreshPriceSuggestions(
    String userId, {
    required String erpSource,
  });

  /// `POST …/price-suggestions/{erpSource}/dismiss`.
  Future<List<UserPriceSuggestion>> dismissPriceSuggestion(String userId, String erpSource);
}

/// `POST …/price-suggestions/refresh` → 400 `iin_missing`: müşterinin IIN/BIN'i
/// yok, 1C'de aranamaz. Panel kendi dilinde yazar.
class PriceSuggestionIinMissing implements Exception {
  const PriceSuggestionIinMissing();
}
