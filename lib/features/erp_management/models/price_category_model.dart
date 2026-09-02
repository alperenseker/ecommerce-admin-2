/// Bir şirketin fiyat listesi — `price_categories` tablosunun bir satırı.
///
/// **Gerçek anahtar [onecGuid]'dir** (1C `Справочник.ВидыЦен`). [onecName] 1C'deki
/// ham addır ve müşteri 1C'de yeniden adlandırırsa değişir; [code] bir kez
/// üretilir ve **donar** (`products.pricedata` JSON anahtarı odur). Panelden
/// yalnız [displayName], [isVisible] ve [sortOrder] düzenlenir.
class PriceCategoryModel {
  final String id;
  final String erpSourceId;
  final String erpSourceCode;

  /// 1C GUID'i — gerçek anahtar.
  final String onecGuid;

  /// 1C'deki ham ad, **sondaki boşluklar dahil**. Panelde salt okunur.
  final String onecName;

  /// `pricedata` JSON anahtarı; üretildikten sonra sabit.
  final String code;

  /// Müşteriye gösterilen ad; panelden düzenlenir, senkron dokunmaz.
  final String displayName;

  final String currency;

  /// Müşteriye seçenek olarak sunulsun mu.
  final bool isVisible;

  final int sortOrder;

  /// 1C'de silinen kategori `false` olur; **satır silinmez**, listede soluk görünür.
  final bool isActive;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  PriceCategoryModel({
    required this.id,
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.onecGuid = '',
    this.onecName = '',
    this.code = '',
    this.displayName = '',
    this.currency = 'KZT',
    this.isVisible = true,
    this.sortOrder = 100,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  /// Listede gösterilecek ad: görünen ad boşsa 1C adına düşer.
  String get label => displayName.trim().isNotEmpty ? displayName : onecName.trim();

  /// Tipli uçlar PascalCase, anonim uçlar camelCase döndürüyor — ikisi de karşılanıyor.
  factory PriceCategoryModel.fromJson(Map<String, dynamic> json) {
    return PriceCategoryModel(
      id: (json['Id'] ?? json['id'] ?? '').toString(),
      erpSourceId: (json['ErpSourceId'] ?? json['erpSourceId'] ?? '').toString(),
      erpSourceCode: (json['ErpSourceCode'] ?? json['erpSourceCode'] ?? '').toString(),
      onecGuid: (json['OnecGuid'] ?? json['onecGuid'] ?? '').toString(),
      onecName: (json['OnecName'] ?? json['onecName'] ?? '').toString(),
      code: (json['Code'] ?? json['code'] ?? '').toString(),
      displayName: (json['DisplayName'] ?? json['displayName'] ?? '').toString(),
      currency: (json['Currency'] ?? json['currency'] ?? 'KZT').toString(),
      isVisible: json['IsVisible'] ?? json['isVisible'] ?? true,
      isActive: json['IsActive'] ?? json['isActive'] ?? true,
      sortOrder: _parseInt(json['SortOrder'] ?? json['sortOrder']) ?? 100,
      createdAt: _parseDate(json['CreatedAt'] ?? json['createdAt']),
      updatedAt: _parseDate(json['UpdatedAt'] ?? json['updatedAt']),
    );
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

/// `PUT /api/price-categories/{id}` gövdesi — yalnız gönderilen alan güncellenir.
/// `onecGuid`, `onecName`, `code` ve `currency` bu uçtan **değiştirilemez**.
class PriceCategoryUpdateDto {
  final String? displayName;
  final bool? isVisible;
  final int? sortOrder;

  PriceCategoryUpdateDto({this.displayName, this.isVisible, this.sortOrder});

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    if (displayName != null) data['displayName'] = displayName;
    if (isVisible != null) data['isVisible'] = isVisible;
    if (sortOrder != null) data['sortOrder'] = sortOrder;
    return data;
  }
}

/// `POST /api/erp-sources/{id}/price-categories/sync` özeti.
class PriceCategorySyncResultModel {
  final String erpSourceCode;
  final int fetchedFromErp;
  final int added;
  final int renamed;
  final int reactivated;
  final int deactivated;
  final int activeTotal;

  PriceCategorySyncResultModel({
    this.erpSourceCode = '',
    this.fetchedFromErp = 0,
    this.added = 0,
    this.renamed = 0,
    this.reactivated = 0,
    this.deactivated = 0,
    this.activeTotal = 0,
  });

  factory PriceCategorySyncResultModel.fromJson(Map<String, dynamic> json) {
    int read(String pascal, String camel) {
      final value = json[pascal] ?? json[camel];
      if (value == null) return 0;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString()) ?? 0;
    }

    return PriceCategorySyncResultModel(
      erpSourceCode: (json['ErpSourceCode'] ?? json['erpSourceCode'] ?? '').toString(),
      fetchedFromErp: read('FetchedFromErp', 'fetchedFromErp'),
      added: read('Added', 'added'),
      renamed: read('Renamed', 'renamed'),
      reactivated: read('Reactivated', 'reactivated'),
      deactivated: read('Deactivated', 'deactivated'),
      activeTotal: read('ActiveTotal', 'activeTotal'),
    );
  }
}

/// Bir müşterinin **tek bir şirketteki** fiyat listesi ataması.
/// Atama yoksa kategori alanları null döner — panelde "atanmadı" demektir.
class UserPriceCategoryAssignment {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  /// Atama yoksa null.
  final String? priceCategoryId;
  final String? code;
  final String? displayName;
  final String? currency;

  /// `manual` / `erp` / `default`. Atama yoksa null.
  final String? assignedBy;

  final DateTime? updatedAt;
  final String? updatedBy;

  /// Şirketin misafir varsayılanı — atama yokken fiyatın nereden geleceğini gösterir.
  final String? defaultPriceCategoryId;

  UserPriceCategoryAssignment({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.priceCategoryId,
    this.code,
    this.displayName,
    this.currency,
    this.assignedBy,
    this.updatedAt,
    this.updatedBy,
    this.defaultPriceCategoryId,
  });

  bool get isAssigned => priceCategoryId != null && priceCategoryId!.isNotEmpty;

  factory UserPriceCategoryAssignment.fromJson(Map<String, dynamic> json) {
    String? text(String pascal, String camel) {
      final value = json[pascal] ?? json[camel];
      if (value == null) return null;
      final result = value.toString();
      return result.isEmpty ? null : result;
    }

    return UserPriceCategoryAssignment(
      erpSourceId: (json['ErpSourceId'] ?? json['erpSourceId'] ?? '').toString(),
      erpSourceCode: (json['ErpSourceCode'] ?? json['erpSourceCode'] ?? '').toString(),
      erpSourceName: (json['ErpSourceName'] ?? json['erpSourceName'] ?? '').toString(),
      priceCategoryId: text('PriceCategoryId', 'priceCategoryId'),
      code: text('Code', 'code'),
      displayName: text('DisplayName', 'displayName'),
      currency: text('Currency', 'currency'),
      assignedBy: text('AssignedBy', 'assignedBy'),
      updatedBy: text('UpdatedBy', 'updatedBy'),
      defaultPriceCategoryId: text('DefaultPriceCategoryId', 'defaultPriceCategoryId'),
      updatedAt: DateTime.tryParse((json['UpdatedAt'] ?? json['updatedAt'] ?? '').toString()),
    );
  }
}

/// `PUT /api/users/{userId}/price-categories` gövdesindeki tek satır.
/// [priceCategoryId] boş/null gönderilirse o şirketteki atama **silinir**.
class UserPriceCategoryItem {
  final String erpSourceId;
  final String? priceCategoryId;

  UserPriceCategoryItem({required this.erpSourceId, this.priceCategoryId});

  Map<String, dynamic> toJson() => {
        'erpSourceId': erpSourceId,
        'priceCategoryId': priceCategoryId,
      };
}
