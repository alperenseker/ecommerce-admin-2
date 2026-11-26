import '../../product_management/models/sales_unit_model.dart';

/// FAZ 43 — müşteri × ürün kuralları (K35.7–K35.10, K35.15) ve fiyat listesi
/// önerisi (K35.11): Faz 42 uçlarının panel modelleri.
///
/// Uçlar PascalCase döndürüyor ve `WhenWritingNull` yüzünden **null alan
/// yanıtta hiç yok** — her okuma "yoksa null / varsayılan" der. camelCase de
/// karşılanıyor (öteki modellerle aynı).
///
/// Kuralın asıl yeri sunucu (`Services/CustomerCatalogRules.cs`,
/// `CustomerProductRuleService.cs`); buradaki sınırlar ve görünürlük aynası
/// yalnız form doğrulaması ve ekrandaki önizleme içindir. Sunucu her yazmayı
/// yeniden doğrular, tek satır bile hatalıysa hiçbirini yazmaz.

/// `customer_product_rules.visibility` değerleri.
class CatalogVisibility {
  CatalogVisibility._();

  /// Kural görünürlüğe dokunmuyor (genel katalog ne diyorsa o).
  static const String byDefault = 'default';

  /// Ürün bu müşteriden gizli.
  static const String hidden = 'hidden';

  /// "Her zaman göster": taslak ya da stoksuz olsa da müşteri görür (K35.10).
  static const String visible = 'visible';

  static const List<String> all = [byDefault, hidden, visible];

  /// Boş ya da tanınmayan → `default` (sunucu da boşu `default` sayar).
  static String normalize(String? value) {
    final v = value?.trim().toLowerCase() ?? '';
    return all.contains(v) ? v : byDefault;
  }
}

/// `user_company_settings.catalog_mode` değerleri (K35.8).
class CatalogMode {
  CatalogMode._();

  /// Genel katalog (+ "her zaman göster" ürünler). Satır yoksa da bu.
  static const String full = 'full';

  /// Müşteri bu şirkette YALNIZ "her zaman göster" işaretli ürünleri görür.
  static const String selectedOnly = 'selected_only';

  static String normalize(String? value) =>
      value?.trim().toLowerCase() == selectedOnly ? selectedOnly : full;
}

/// Sipariş kanalı (`erp_sources.order_channel`, Faz 41). Özel fiyat yalnız
/// `script` kanalında 1C belgesine geçer (K35.15).
class OrderChannel {
  OrderChannel._();

  static const String httpCreate = 'http_create';
  static const String script = 'script';
}

/// Müşterinin bir üründeki kuralı (`GET`/`PUT …/product-rules` satırı).
///
/// Panelde "arama → ekle" ile gelen, henüz kaydedilmemiş satır da bu
/// sınıfla taşınır ([CustomerProductRule.draft]); kaydedilince sunucunun
/// döndürdüğü satır onun yerine geçer.
class CustomerProductRule {
  final String productId;
  final String productName;
  final String? sku;

  /// Ürünün şirket KODU (`products.erpsource`).
  final String? erpSource;

  /// Ürün genel katalogda yayında mı (`products.isactive`).
  final bool isActive;
  final String? status;
  final String? syncStatus;

  final String? baseUnit;
  final String? salesUnitName;
  final double? salesUnitSize;

  /// Müşterinin listesinden TABAN birim fiyatı (özel fiyat hariç).
  /// `null` = müşterinin listesinde bu ürünün fiyatı yok.
  final double? listPrice;
  final String? listPriceCategoryCode;

  /// Müşterinin o şirketteki listesinin para birimi (özel fiyat da bu birimde).
  final String? currency;

  /// TABAN birim başına özel fiyat; `null` = özel fiyat yok.
  final double? specialPrice;

  /// Özel fiyat ŞU AN uygulanıyor mu (şirketin kanalı `script`). `false`
  /// iken satır durur ama müşteri liste fiyatını görür.
  final bool specialPriceActive;

  /// Satış birimi varsa ambalaj başına özel fiyat (sunucu hesabı).
  final double? specialUnitPrice;

  final String visibility;

  /// Sunucunun hesabı: kural + katalog modu + ürün durumuyla müşteri bu
  /// ürünü katalogda görüyor mu.
  final bool visibleToCustomer;

  /// `panel` | `1c` — bu dalgada hep `panel` (K35.7).
  final String source;
  final String? note;
  final String? updatedBy;
  final DateTime? updatedAt;
  final DateTime? createdAt;

  /// Henüz sunucuda olmayan (arama ile eklenmiş) satır.
  final bool isDraft;

  const CustomerProductRule({
    required this.productId,
    required this.productName,
    this.sku,
    this.erpSource,
    this.isActive = false,
    this.status,
    this.syncStatus,
    this.baseUnit,
    this.salesUnitName,
    this.salesUnitSize,
    this.listPrice,
    this.listPriceCategoryCode,
    this.currency,
    this.specialPrice,
    this.specialPriceActive = false,
    this.specialUnitPrice,
    this.visibility = CatalogVisibility.byDefault,
    this.visibleToCustomer = false,
    this.source = 'panel',
    this.note,
    this.updatedBy,
    this.updatedAt,
    this.createdAt,
    this.isDraft = false,
  });

  bool get hasSalesUnit => (salesUnitSize ?? 0) > 0;
  bool get isDeleted => status == 'deleted';
  bool get isMissingInErp => syncStatus == 'missing_in_erp';

  /// "Her zaman göster" bu ürünü geri getiremez (silinmiş ya da 1C'de yok).
  bool get cannotForceVisible => isDeleted || isMissingInErp;

  factory CustomerProductRule.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return CustomerProductRule(
      productId: j.text('ProductId'),
      productName: j.text('ProductName'),
      sku: j.str('Sku'),
      erpSource: j.str('ErpSource'),
      isActive: j.flag('IsActive'),
      status: j.str('Status'),
      syncStatus: j.str('SyncStatus'),
      baseUnit: j.str('BaseUnit'),
      salesUnitName: j.str('SalesUnitName'),
      salesUnitSize: j.number('SalesUnitSize'),
      listPrice: j.number('ListPrice'),
      listPriceCategoryCode: j.str('ListPriceCategoryCode'),
      currency: j.str('Currency'),
      specialPrice: j.number('SpecialPrice'),
      specialPriceActive: j.flag('SpecialPriceActive'),
      specialUnitPrice: j.number('SpecialUnitPrice'),
      visibility: CatalogVisibility.normalize(j.str('Visibility')),
      visibleToCustomer: j.flag('VisibleToCustomer'),
      source: j.str('Source') ?? 'panel',
      note: j.str('Note'),
      updatedBy: j.str('UpdatedBy'),
      updatedAt: j.date('UpdatedAt'),
      createdAt: j.date('CreatedAt'),
    );
  }

  /// Arama sonucundan eklenen, henüz kaydedilmemiş satır. Liste fiyatı
  /// müşteri adına çözülmüş arama sonucundan gelir (kaydedince sunucunun
  /// değeri geçer).
  factory CustomerProductRule.draft({
    required String productId,
    required String productName,
    String? sku,
    String? erpSource,
    bool isActive = false,
    String? status,
    String? syncStatus,
    String? baseUnit,
    String? salesUnitName,
    double? salesUnitSize,
    double? listPrice,
    String? currency,
    String visibility = CatalogVisibility.byDefault,
  }) =>
      CustomerProductRule(
        productId: productId,
        productName: productName,
        sku: sku,
        erpSource: erpSource,
        isActive: isActive,
        status: status,
        syncStatus: syncStatus,
        baseUnit: baseUnit,
        salesUnitName: salesUnitName,
        salesUnitSize: salesUnitSize,
        listPrice: listPrice,
        currency: currency,
        visibility: visibility,
        isDraft: true,
      );
}

/// `GET …/product-rules` yanıtının şirket bloğu: müşterinin o şirketteki
/// bağlamı (kanal, katalog modu, fiyat listesi) ve kuralları.
class CustomerProductRuleCompany {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  /// `http_create` | `script` (Faz 41).
  final String orderChannel;

  /// K35.15 — bu şirkette özel fiyat girilebilir mi.
  final bool specialPriceAllowed;

  /// Sunucunun gerekçe cümlesi (Türkçe). Panel kendi çevirisini yazar;
  /// bu alan yalnız günlük/destek için taşınıyor.
  final String? specialPriceBlockedReason;

  /// `full` | `selected_only`.
  final String catalogMode;

  /// Müşterinin bu şirkette fiyat gördüğü liste (atama ya da şirket varsayılanı).
  final String? priceCategoryId;
  final String? priceCategoryCode;
  final String? priceCategoryName;
  final String? priceCurrency;

  /// `user` (atanmış) | `default` (şirket varsayılanı) | null (liste yok).
  final String? priceOrigin;

  final int ruleCount;
  final List<CustomerProductRule> rules;

  const CustomerProductRuleCompany({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.orderChannel = OrderChannel.httpCreate,
    this.specialPriceAllowed = false,
    this.specialPriceBlockedReason,
    this.catalogMode = CatalogMode.full,
    this.priceCategoryId,
    this.priceCategoryCode,
    this.priceCategoryName,
    this.priceCurrency,
    this.priceOrigin,
    this.ruleCount = 0,
    this.rules = const [],
  });

  String get displayName => erpSourceName.isNotEmpty ? erpSourceName : erpSourceCode;
  bool get isSelectedOnly => catalogMode == CatalogMode.selectedOnly;

  /// Kural sayıları (kartın özeti ve "yalnız seçilenler" uyarısı için).
  int get visibleCount => rules.where((r) => r.visibility == CatalogVisibility.visible).length;
  int get hiddenCount => rules.where((r) => r.visibility == CatalogVisibility.hidden).length;
  int get specialPriceCount => rules.where((r) => r.specialPrice != null).length;

  /// "Her zaman göster" işaretli ama müşteriye gerçekten görünebilecek
  /// (silinmemiş, 1C'de var) ürün sayısı — `selected_only` uyarısı bunu sayar.
  int get effectiveVisibleCount => rules
      .where((r) => r.visibility == CatalogVisibility.visible && !r.cannotForceVisible)
      .length;

  factory CustomerProductRuleCompany.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    final rules = j.list('Rules').map(CustomerProductRule.fromJson).toList();
    return CustomerProductRuleCompany(
      erpSourceId: j.text('ErpSourceId'),
      erpSourceCode: j.text('ErpSourceCode'),
      erpSourceName: j.text('ErpSourceName'),
      orderChannel: j.str('OrderChannel') ?? OrderChannel.httpCreate,
      specialPriceAllowed: j.flag('SpecialPriceAllowed'),
      specialPriceBlockedReason: j.str('SpecialPriceBlockedReason'),
      catalogMode: CatalogMode.normalize(j.str('CatalogMode')),
      priceCategoryId: j.str('PriceCategoryId'),
      priceCategoryCode: j.str('PriceCategoryCode'),
      priceCategoryName: j.str('PriceCategoryName'),
      priceCurrency: j.str('PriceCurrency'),
      priceOrigin: j.str('PriceOrigin'),
      ruleCount: j.integer('RuleCount') ?? rules.length,
      rules: rules,
    );
  }
}

/// `PUT …/product-rules` gövdesinin tek satırı — kuralın **bütünü**.
///
/// Yalnız görünürlük değişse bile özel fiyat ve not da gönderilir (eksik alan
/// sunucuda "boş" demektir). `specialPrice == null` + `default` → kural silinir.
class CustomerProductRuleInput {
  final String productId;
  final double? specialPrice;
  final String visibility;
  final String? note;

  const CustomerProductRuleInput({
    required this.productId,
    this.specialPrice,
    this.visibility = CatalogVisibility.byDefault,
    this.note,
  });

  bool get isEmpty => specialPrice == null && visibility == CatalogVisibility.byDefault;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        // null AÇIKÇA gidiyor: "özel fiyat yok" bir değer.
        'specialPrice': specialPrice,
        'visibility': visibility,
        'note': (note == null || note!.trim().isEmpty) ? null : note!.trim(),
      };
}

/// `PUT …/product-rules` sonucu.
class CustomerProductRuleSaveResult {
  final int inserted;
  final int updated;
  final int deleted;
  final int unchanged;

  /// Yazmadan sonra ilgili ürünlerin kuralları (silinenler YOK).
  final List<CustomerProductRule> rules;

  const CustomerProductRuleSaveResult({
    this.inserted = 0,
    this.updated = 0,
    this.deleted = 0,
    this.unchanged = 0,
    this.rules = const [],
  });

  factory CustomerProductRuleSaveResult.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return CustomerProductRuleSaveResult(
      inserted: j.integer('Inserted') ?? 0,
      updated: j.integer('Updated') ?? 0,
      deleted: j.integer('Deleted') ?? 0,
      unchanged: j.integer('Unchanged') ?? 0,
      rules: j.list('Rules').map(CustomerProductRule.fromJson).toList(),
    );
  }
}

/// Reddedilen yazma — **hiçbir satır yazılmamıştır** (uç hep ya hiç).
class CustomerProductRuleWriteException implements Exception {
  /// `validation_failed` | `special_price_channel` | `not_found` | null.
  final String? code;

  /// Sunucunun mesajı (gösterim için çağıran kendi çevirisini tercih eder).
  final String message;

  /// 400 `validation_failed`: gövdedeki sıra (`Index`) → sunucunun cümlesi.
  final Map<int, String> rowErrors;

  /// 409 `special_price_channel`: K35.15'e takılan ürünler.
  final List<String> blockedProductIds;

  const CustomerProductRuleWriteException(
    this.message, {
    this.code,
    this.rowErrors = const {},
    this.blockedProductIds = const [],
  });

  bool get isChannelConflict => code == 'special_price_channel';
  bool get isValidation => code == 'validation_failed';
  bool get isNotFound => code == 'not_found';

  @override
  String toString() => message;
}

// ─── Excel ──────────────────────────────────────────────────────────────────

/// İndirilen kural dosyası.
class CustomerRuleExportFile {
  final List<int> bytes;
  final String fileName;

  const CustomerRuleExportFile({required this.bytes, required this.fileName});
}

/// İçe aktarımın satır sonucu (önizleme ve uygulama).
class CustomerRuleImportChange {
  final int row;
  final String? productId;
  final String? productName;

  /// `insert` | `update` | `delete` | `unchanged` | `error`.
  final String action;

  final double? oldSpecialPrice;
  final double? newSpecialPrice;
  final String oldVisibility;
  final String newVisibility;
  final String? oldNote;
  final String? newNote;

  final List<String> errors;
  final List<String> warnings;

  const CustomerRuleImportChange({
    required this.row,
    this.productId,
    this.productName,
    this.action = 'unchanged',
    this.oldSpecialPrice,
    this.newSpecialPrice,
    this.oldVisibility = CatalogVisibility.byDefault,
    this.newVisibility = CatalogVisibility.byDefault,
    this.oldNote,
    this.newNote,
    this.errors = const [],
    this.warnings = const [],
  });

  bool get isError => action == 'error';

  factory CustomerRuleImportChange.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return CustomerRuleImportChange(
      row: j.integer('Row') ?? 0,
      productId: j.str('ProductId'),
      productName: j.str('ProductName'),
      action: j.str('Action') ?? 'unchanged',
      oldSpecialPrice: j.number('OldSpecialPrice'),
      newSpecialPrice: j.number('NewSpecialPrice'),
      oldVisibility: CatalogVisibility.normalize(j.str('OldVisibility')),
      newVisibility: CatalogVisibility.normalize(j.str('NewVisibility')),
      oldNote: j.str('OldNote'),
      newNote: j.str('NewNote'),
      errors: j.strings('Errors'),
      warnings: j.strings('Warnings'),
    );
  }
}

class CustomerRuleImportResult {
  final bool dryRun;
  final bool applied;
  final String? erpSource;
  final int rowsRead;
  final int inserted;
  final int updated;
  final int deleted;
  final int unchanged;
  final int errorCount;

  /// Dosya düzeyinde hata (başka müşterinin dosyası, sürüm …) — hiçbir şey yazılmaz.
  final List<String> fileErrors;
  final List<CustomerRuleImportChange> changes;

  const CustomerRuleImportResult({
    this.dryRun = true,
    this.applied = false,
    this.erpSource,
    this.rowsRead = 0,
    this.inserted = 0,
    this.updated = 0,
    this.deleted = 0,
    this.unchanged = 0,
    this.errorCount = 0,
    this.fileErrors = const [],
    this.changes = const [],
  });

  /// Uygulanınca bir şey değişecek mi (hata yoksa).
  bool get hasChanges => inserted + updated + deleted > 0;
  bool get hasErrors => errorCount > 0 || fileErrors.isNotEmpty;

  factory CustomerRuleImportResult.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return CustomerRuleImportResult(
      dryRun: j.flag('DryRun', true),
      applied: j.flag('Applied'),
      erpSource: j.str('ErpSource'),
      rowsRead: j.integer('RowsRead') ?? 0,
      inserted: j.integer('Inserted') ?? 0,
      updated: j.integer('Updated') ?? 0,
      deleted: j.integer('Deleted') ?? 0,
      unchanged: j.integer('Unchanged') ?? 0,
      errorCount: j.integer('ErrorCount') ?? 0,
      fileErrors: j.strings('FileErrors'),
      changes: j.list('Changes').map(CustomerRuleImportChange.fromJson).toList(),
    );
  }
}

// ─── Fiyat listesi önerisi (K35.11) ─────────────────────────────────────────

/// Öneri durumları (`user_price_suggestions.status`).
class PriceSuggestionStatus {
  PriceSuggestionStatus._();

  static const String pending = 'pending';
  static const String applied = 'applied';
  static const String dismissed = 'dismissed';
}

/// Müşterinin bir şirketteki fiyat listesi önerisi: 1C sözleşmesindeki fiyat
/// tipi + bugünkü atama. Kapsamdaki her aktif şirket döner; önerisi olmayan
/// şirkette [hasSuggestion] false.
class UserPriceSuggestion {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  final bool hasSuggestion;

  /// `pending` | `applied` | `dismissed`.
  final String? status;

  /// 1C'deki fiyat tipi.
  final String? onecGuid;
  final String? onecName;

  /// Öneriye karşılık gelen liste; kategori senkronu o tipi getirmediyse null.
  final String? priceCategoryId;
  final String? priceCategoryCode;
  final String? priceCategoryName;
  final String? priceCategoryCurrency;

  /// Eşleşen liste aktif mi (pasif liste atanamaz). Yoksa null.
  final bool? priceCategoryActive;

  final DateTime? fetchedAt;
  final DateTime? decidedAt;
  final String? decidedBy;

  final String? currentPriceCategoryId;
  final String? currentPriceCategoryCode;
  final String? currentPriceCategoryName;

  /// `manual` | `erp` | `default`; atama yoksa null.
  final String? currentAssignedBy;

  /// Önerilen liste zaten atanmış ("Uygula" vurgulanmaz).
  final bool matchesCurrent;

  const UserPriceSuggestion({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.hasSuggestion = false,
    this.status,
    this.onecGuid,
    this.onecName,
    this.priceCategoryId,
    this.priceCategoryCode,
    this.priceCategoryName,
    this.priceCategoryCurrency,
    this.priceCategoryActive,
    this.fetchedAt,
    this.decidedAt,
    this.decidedBy,
    this.currentPriceCategoryId,
    this.currentPriceCategoryCode,
    this.currentPriceCategoryName,
    this.currentAssignedBy,
    this.matchesCurrent = false,
  });

  bool get isPending => hasSuggestion && status == PriceSuggestionStatus.pending;
  bool get isApplied => hasSuggestion && status == PriceSuggestionStatus.applied;
  bool get isDismissed => hasSuggestion && status == PriceSuggestionStatus.dismissed;

  /// Öneri sitede bir listeye karşılık geliyor ve o liste atanabilir.
  bool get canApply =>
      hasSuggestion && priceCategoryId != null && priceCategoryActive != false;

  /// Kartta vurgulanacak mı: bekliyor ve önerilen liste henüz atanmamış.
  bool get needsAttention => isPending && !matchesCurrent;

  /// Gösterim adı: eşleşen listenin adı, yoksa 1C'deki ad.
  String get label {
    final onec = onecName?.trim() ?? '';
    final name = priceCategoryName?.trim() ?? '';
    if (name.isNotEmpty && name != onec) return '$onec  →  $name';
    return onec.isNotEmpty ? onec : name;
  }

  factory UserPriceSuggestion.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return UserPriceSuggestion(
      erpSourceId: j.text('ErpSourceId'),
      erpSourceCode: j.text('ErpSourceCode'),
      erpSourceName: j.text('ErpSourceName'),
      hasSuggestion: j.flag('HasSuggestion'),
      status: j.str('Status'),
      onecGuid: j.str('OnecGuid'),
      onecName: j.str('OnecName'),
      priceCategoryId: j.str('PriceCategoryId'),
      priceCategoryCode: j.str('PriceCategoryCode'),
      priceCategoryName: j.str('PriceCategoryName'),
      priceCategoryCurrency: j.str('PriceCategoryCurrency'),
      priceCategoryActive: j.flagOrNull('PriceCategoryActive'),
      fetchedAt: j.date('FetchedAt'),
      decidedAt: j.date('DecidedAt'),
      decidedBy: j.str('DecidedBy'),
      currentPriceCategoryId: j.str('CurrentPriceCategoryId'),
      currentPriceCategoryCode: j.str('CurrentPriceCategoryCode'),
      currentPriceCategoryName: j.str('CurrentPriceCategoryName'),
      currentAssignedBy: j.str('CurrentAssignedBy'),
      matchesCurrent: j.flag('MatchesCurrent'),
    );
  }
}

/// `POST …/price-suggestions/refresh` sonucunun şirket satırı.
class PriceSuggestionRefreshRow {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  /// `created` · `changed` · `unchanged` · `no_price_type` · `not_found`.
  final String outcome;

  /// Sunucunun cümlesi (Türkçe) — panel [outcome]'u çevirir.
  final String message;

  const PriceSuggestionRefreshRow({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.outcome = '',
    this.message = '',
  });

  factory PriceSuggestionRefreshRow.fromJson(Map<String, dynamic> json) {
    final j = _Json(json);
    return PriceSuggestionRefreshRow(
      erpSourceId: j.text('ErpSourceId'),
      erpSourceCode: j.text('ErpSourceCode'),
      erpSourceName: j.text('ErpSourceName'),
      outcome: j.text('Outcome'),
      message: j.text('Message'),
    );
  }
}

class PriceSuggestionRefreshResult {
  final List<PriceSuggestionRefreshRow> refreshed;
  final List<UserPriceSuggestion> suggestions;

  const PriceSuggestionRefreshResult({this.refreshed = const [], this.suggestions = const []});
}

// ─── Panel tarafındaki kural aynası ─────────────────────────────────────────

/// Sunucudaki sınırların ve görünürlük kuralının **aynası** — form doğrulaması
/// ve ekrandaki önizleme için. Asıl kural sunucuda; orası değişirse burası da.
class CustomerRuleLogic {
  CustomerRuleLogic._();

  /// `CustomerProductRuleService.MaxNoteLength`.
  static const int maxNoteLength = 1000;

  /// NUMERIC(14,4) tavanı (`MaxSpecialPrice`).
  static const double maxSpecialPrice = 9999999999;

  /// 1C `Цена` 2 ondalık tutuyor (`CheckSpecialPrice`).
  static const int maxPriceDecimals = 2;

  /// Tek istekte en fazla satır (`MaxRows`).
  static const int maxRowsPerRequest = 5000;

  static final RegExp _pricePattern = RegExp(r'^\d+(\.\d+)?$');

  static String _normalize(String text) =>
      text.trim().replaceAll(' ', '').replaceAll('\u00A0', '').replaceAll(',', '.');

  /// "821,5" / "1 250" → sayı; boş → `null`; geçersiz → `NaN`.
  static double? parsePrice(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return null;
    if (!_pricePattern.hasMatch(normalized)) return double.nan;
    return double.tryParse(normalized) ?? double.nan;
  }

  /// Fiyat metni geçerli mi? Geçerliyse (ya da boşsa) `null`, değilse hata
  /// türü: `invalid`, `positive`, `decimals`, `max`.
  static String? checkPrice(String text) {
    final value = parsePrice(text);
    if (value == null) return null;
    if (value.isNaN) return 'invalid';
    if (value <= 0) return 'positive';
    final normalized = _normalize(text);
    final dot = normalized.indexOf('.');
    if (dot >= 0 &&
        normalized.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '').length >
            maxPriceDecimals) {
      return 'decimals';
    }
    if (value > maxSpecialPrice) return 'max';
    return null;
  }

  /// İki fiyat aynı mı (kuruş düzeyinde) — "değişti mi" sorusu için.
  static bool samePrice(double? a, double? b) {
    if (a == null || b == null) return a == b;
    return (a * 100).round() == (b * 100).round();
  }

  /// `CustomerCatalogRules.VisibleToCustomer` aynası: kural izni (gizli değil;
  /// "yalnız seçilenler"de yalnız `visible`) **ve** bu müşteriye yayında
  /// (`isactive` ya da silinmemiş + 1C'de olan "her zaman göster").
  /// Sunucu `missing_in_erp` ürünü müşteriye hiç göstermediği için o da hayır.
  static bool visibleToCustomer({
    required String visibility,
    required bool selectedOnly,
    required bool isActive,
    String? status,
    String? syncStatus,
  }) {
    if (syncStatus == 'missing_in_erp') return false;
    if (visibility == CatalogVisibility.hidden) return false;
    if (selectedOnly && visibility != CatalogVisibility.visible) return false;
    final forceVisible = visibility == CatalogVisibility.visible && status != 'deleted';
    return isActive || forceVisible;
  }

  /// Düzenleme alanına yazılacak hâl: binlik ayraçsız, virgüllü (`821,5`).
  static String editText(double value) {
    final rounded = (value * 100).round() / 100;
    var text = rounded.toStringAsFixed(maxPriceDecimals);
    text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return text.replaceAll('.', ',');
  }

  /// Para + birim: `27 093 ₸`, `12,50 $`; birim bilinmiyorsa yalnız sayı.
  static String formatMoney(double value, String? currency) {
    final code = (currency ?? '').trim().toUpperCase();
    if (code.isEmpty || code == 'KZT') {
      final text = SalesUnitRules.formatMoney(value);
      return code.isEmpty ? text.replaceAll('\u00A0₸', '').trim() : text;
    }
    final rounded = (value * 100).round() / 100;
    final isInt = rounded == rounded.truncateToDouble();
    // Binlik ayraç ₸ biçimiyle aynı: bölünmez boşluk.
    final number = (isInt ? SalesUnitRules.formatQty(rounded) : _withDecimals(rounded))
        .replaceAll(' ', '\u00A0');
    return '$number\u00A0${_symbol(code)}';
  }

  static String _withDecimals(double value) {
    final whole = value.truncateToDouble();
    final cents = ((value - whole).abs() * 100).round().toString().padLeft(2, '0');
    return '${SalesUnitRules.formatQty(whole)},$cents';
  }

  static String _symbol(String code) => switch (code) {
        'USD' => r'$',
        'EUR' => '€',
        'RUB' => '₽',
        _ => code,
      };
}

// ─── JSON okuma yardımcısı ──────────────────────────────────────────────────

/// PascalCase anahtarı okur, yoksa camelCase'e bakar.
class _Json {
  _Json(this._m);

  final Map<String, dynamic> _m;

  dynamic _v(String pascal) {
    final v = _m[pascal];
    if (v != null) return v;
    return _m[pascal.isEmpty ? pascal : pascal[0].toLowerCase() + pascal.substring(1)];
  }

  String? str(String key) {
    final v = _v(key);
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  String text(String key) => str(key) ?? '';

  bool flag(String key, [bool fallback = false]) => flagOrNull(key) ?? fallback;

  bool? flagOrNull(String key) {
    final v = _v(key);
    if (v is bool) return v;
    if (v is String) {
      if (v.toLowerCase() == 'true') return true;
      if (v.toLowerCase() == 'false') return false;
    }
    return null;
  }

  double? number(String key) {
    final v = _v(key);
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  int? integer(String key) {
    final v = _v(key);
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  DateTime? date(String key) => DateTime.tryParse(_v(key)?.toString() ?? '');

  List<Map<String, dynamic>> list(String key) {
    final v = _v(key);
    if (v is! List) return const [];
    return v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  List<String> strings(String key) {
    final v = _v(key);
    if (v is! List) return const [];
    return v.where((e) => e != null).map((e) => e.toString()).toList();
  }
}
