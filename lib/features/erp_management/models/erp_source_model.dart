/// Bir şirket (1C bağlantısı) — API'deki `erp_sources` tablosunun bir satırı.
///
/// **Bağlantı alanları panelden değiştirilemez:** `code` `products.erpsource`
/// ile bağlı, şifre sunucudaki `appsettings`'te durur. Bu yüzden `baseUrl`,
/// `username`, `passwordRef` burada yalnız **gösterim** için taşınıyor;
/// [ErpSourceUpdateDto] onları içermiyor.
class ErpSourceModel {
  final String id;
  final String code;
  final String displayName;
  final String baseUrl;
  final String? username;
  final String? passwordRef;
  final int timeoutSeconds;

  /// Misafir ziyaretçinin göreceği fiyat listesi. Seçilmemişse **null** —
  /// API bu alanı null iken yanıta hiç koymuyor (JSON `WhenWritingNull`).
  final String? defaultPriceCategoryId;

  /// Faz 28 — misafire (giriş yapmamış ziyaretçi) bu şirketin fiyatları
  /// gizlensin mi. **null = şirket karar vermedi** → genel ayardaki
  /// `hidePricesForGuests` yedeğine düşülür.
  final bool? hidePricesForGuests;

  /// FAZ 46 (K46.4) — site stoğunun hesaplandığı 1C depolarının GUID'leri.
  /// **null = bütün depolar** (bugünkü davranış). API bu alanı null iken
  /// yazmıyor; eski API'de de alan yok — ikisi de null okunur.
  final List<String>? stockWarehouses;

  final bool syncEnabled;
  final int syncHour;
  final bool isDefault;
  final bool isActive;
  final int sortOrder;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ErpSourceModel({
    required this.id,
    required this.code,
    required this.displayName,
    this.baseUrl = '',
    this.username,
    this.passwordRef,
    this.timeoutSeconds = 0,
    this.defaultPriceCategoryId,
    this.hidePricesForGuests,
    this.stockWarehouses,
    this.syncEnabled = false,
    this.syncHour = 3,
    this.isDefault = false,
    this.isActive = true,
    this.sortOrder = 100,
    this.createdAt,
    this.updatedAt,
  });

  /// Misafir varsayılanı seçilmiş mi.
  bool get hasDefaultPriceCategory =>
      defaultPriceCategoryId != null && defaultPriceCategoryId!.isNotEmpty;

  static ErpSourceModel empty() => ErpSourceModel(id: '', code: '', displayName: '');

  /// `GET /api/erp-sources` camelCase döndürüyor (anonim nesne), fiyat
  /// kategorisi uçları PascalCase (tipli model) — ikisi de karşılanıyor.
  factory ErpSourceModel.fromJson(Map<String, dynamic> json) {
    return ErpSourceModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      code: (json['code'] ?? json['Code'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['DisplayName'] ?? '').toString(),
      baseUrl: (json['baseUrl'] ?? json['BaseUrl'] ?? '').toString(),
      username: json['username'] ?? json['Username'],
      passwordRef: json['passwordRef'] ?? json['PasswordRef'],
      timeoutSeconds: _parseInt(json['timeoutSeconds'] ?? json['TimeoutSeconds']) ?? 0,
      defaultPriceCategoryId: _emptyToNull(json['defaultPriceCategoryId'] ?? json['DefaultPriceCategoryId']),
      hidePricesForGuests: json['hidePricesForGuests'] ?? json['HidePricesForGuests'],
      stockWarehouses: _parseStringList(json['stockWarehouses'] ?? json['StockWarehouses']),
      syncEnabled: json['syncEnabled'] ?? json['SyncEnabled'] ?? false,
      syncHour: _parseInt(json['syncHour'] ?? json['SyncHour']) ?? 3,
      isDefault: json['isDefault'] ?? json['IsDefault'] ?? false,
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
      sortOrder: _parseInt(json['sortOrder'] ?? json['SortOrder']) ?? 100,
      createdAt: _parseDate(json['createdAt'] ?? json['CreatedAt']),
      updatedAt: _parseDate(json['updatedAt'] ?? json['UpdatedAt']),
    );
  }

  /// Site stoğu bu şirkette seçili depolardan mı hesaplanıyor (K46.4).
  bool get hasStockWarehouses => stockWarehouses?.isNotEmpty == true;

  static List<String>? _parseStringList(dynamic value) {
    if (value is! List) return null;
    return value.map((item) => item.toString()).toList();
  }

  static String? _emptyToNull(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

/// `PUT /api/erp-sources/{id}` gövdesi — **kısmi**: yalnız null olmayan alanlar
/// gönderilir, gönderilmeyen alana API dokunmaz.
///
/// [defaultPriceCategoryId] için **boş dize** "kategoriyi kaldır" demektir
/// (null "değiştirme" demek), bu yüzden ikisi ayrı anlam taşıyor.
///
/// `code`, `baseUrl`, `username`, `passwordRef`, `sortOrder` bilerek yok:
/// bunları API zaten kabul etmiyor (`sortOrder` senkron sırasını taşıyor).
class ErpSourceUpdateDto {
  final String? displayName;
  final String? defaultPriceCategoryId;
  final bool? syncEnabled;
  final int? syncHour;
  final bool? isActive;

  ErpSourceUpdateDto({
    this.displayName,
    this.defaultPriceCategoryId,
    this.syncEnabled,
    this.syncHour,
    this.isActive,
  });

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (displayName != null) data['displayName'] = displayName;
    if (defaultPriceCategoryId != null) data['defaultPriceCategoryId'] = defaultPriceCategoryId;
    if (syncEnabled != null) data['syncEnabled'] = syncEnabled;
    if (syncHour != null) data['syncHour'] = syncHour;
    if (isActive != null) data['isActive'] = isActive;
    return data;
  }
}
