/// Models for the Variant Groups admin feature (api/variant-groups).
/// Note: unlike most endpoints, variant-groups responds with camelCase keys
/// (`success`/`data`), same as bank-details.
library;

/// A variant group summary row (GET api/variant-groups).
class VariantGroupModel {
  VariantGroupModel({
    required this.parentProductId,
    required this.parentName,
    this.parentImage,
    required this.memberCount,
    required this.hasManualEdits,
    this.erpSource,
  });

  final String parentProductId;
  final String parentName;
  final String? parentImage;
  int memberCount;
  bool hasManualEdits;

  /// **Grubun şirketi** = parent ürünün şirketi (Faz 20: grup tek şirketli).
  /// Üye seçicisi bunu kullanıyor — başka şirketin ürünü eklenirse API 400.
  final String? erpSource;

  factory VariantGroupModel.fromJson(Map<String, dynamic> json) {
    return VariantGroupModel(
      parentProductId: json['parentProductId'] ?? '',
      parentName: json['parentName'] ?? '',
      parentImage: json['parentImage'],
      memberCount: (json['memberCount'] ?? 0) is int
          ? json['memberCount'] ?? 0
          : int.tryParse(json['memberCount'].toString()) ?? 0,
      hasManualEdits: json['hasManualEdits'] ?? false,
      erpSource: json['erpSource'],
    );
  }

  static VariantGroupModel empty() => VariantGroupModel(
      parentProductId: '', parentName: '', memberCount: 0, hasManualEdits: false);
}

/// A member of a variant group (GET api/variant-groups/{parentProductId}).
class VariantGroupMemberModel {
  VariantGroupMemberModel({
    required this.productId,
    required this.name,
    this.sku,
    this.design,
    this.color,
    required this.stockAmount,
    this.mainImage,
    required this.sortOrder,
    required this.isManual,
    required this.isParent,
    this.erpSource,
    this.salesUnitName,
    this.salesUnitSize,
  });

  final String productId;
  final String name;
  final String? sku;
  final String? design;
  final String? color;

  /// FAZ 36/37 — üyenin satış birimi ("Комплект 33 кг"). Aynı ürünün
  /// ambalajları varyant grubuyla elle gruplanır; sitedeki seçenek etiketi
  /// bu addır (K35.6). Satış birimsiz üyede `null` (API alanı yazmıyor).
  final String? salesUnitName;
  final double? salesUnitSize;
  final int stockAmount;
  final String? mainImage;
  int sortOrder;
  final bool isManual;
  final bool isParent;

  /// Üyenin şirketi. Grup tek şirketli olduğu için pratikte hepsinde aynı;
  /// parent'ınki grubun şirketi sayılıyor.
  final String? erpSource;

  factory VariantGroupMemberModel.fromJson(Map<String, dynamic> json) {
    return VariantGroupMemberModel(
      productId: json['productId'] ?? '',
      name: json['name'] ?? '',
      sku: json['sku'],
      design: json['design'],
      color: json['color'],
      stockAmount: json['stockAmount'] ?? 0,
      mainImage: json['mainImage'],
      sortOrder: json['sortOrder'] ?? 0,
      isManual: json['isManual'] ?? false,
      isParent: json['isParent'] ?? false,
      erpSource: json['erpSource'],
      salesUnitName: json['salesUnitName'],
      salesUnitSize: (json['salesUnitSize'] as num?)?.toDouble(),
    );
  }
}

/// A product excluded from automatic grouping (GET api/variant-groups/exclusions).
class VariantExclusionModel {
  VariantExclusionModel({
    required this.productId,
    required this.name,
    this.sku,
    this.createdAt,
  });

  final String productId;
  final String name;
  final String? sku;
  final DateTime? createdAt;

  factory VariantExclusionModel.fromJson(Map<String, dynamic> json) {
    return VariantExclusionModel(
      productId: json['productId'] ?? '',
      name: json['name'] ?? '',
      sku: json['sku'],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

/// Builds a "base name" search query for suggesting sibling variants.
///
/// The API groups variants by a normalized base name (the product name with the
/// differentiating design/color/code tokens stripped). We approximate that here
/// so the picker can auto-search likely siblings via GET api/products?search=.
/// It only pre-fills a search box, so an imperfect result is harmless — the admin
/// can always refine with a manual search.
String variantBaseQuery(String name, {String? design, String? color}) {
  // FAZ 37 — ambalaj grubu (K35.6): aynı ürünün ambalajları adda yalnız
  // ambalaj parçasıyla ayrışıyor ("Герметик X (30A+3B) кг" / "(27A+2.7B)",
  // "Эмаль Y 2,8 кг" / "0,9 кг"). Arama "içerir" ile çalıştığı için o
  // parçadan ÖNCEKİ kısım aranır; yoksa yalnız ürünün kendisi bulunurdu.
  final package = _packageToken.firstMatch(name);
  var base = name;
  if (package != null && name.substring(0, package.start).trim().length >= 3) {
    base = name.substring(0, package.start);
  }

  // Remove this product's own known design/color tokens first
  if (design != null && design.trim().isNotEmpty) {
    base = base.replaceAll(RegExp(RegExp.escape(design.trim()), caseSensitive: false), ' ');
  }
  if (color != null && color.trim().isNotEmpty) {
    base = base.replaceAll(RegExp(RegExp.escape(color.trim()), caseSensitive: false), ' ');
    final digits = RegExp(r'\d{3,4}').firstMatch(color)?.group(0);
    if (digits != null) base = base.replaceAll(digits, ' ');
  }

  // Generic strip of ТН ВЭД suffixes, RAL/color codes, HS codes, known families
  base = base
      .replaceAll(RegExp(r'ТН\s*ВЭД\s*\d*', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'ТНВЭД\s*\d*', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'\bRAL\s*\d{3,4}\b', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'\b\d{10}\b'), ' ')
      .replaceAll(RegExp(r'\b\d{3,4}\b'), ' ')
      .replaceAll(RegExp(r'\b(MEGA|IKON|DELTA|EKO|ALFA|VENERA)\b', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'\b(BRONZ|BRONZE|GOLD|SILVER|SAMPANYA)\b', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Too aggressive? fall back to the full name
  return base.length >= 3 ? base : name.trim();
}

/// Addaki ambalaj parçası: iki bileşenli set `(30A+3B)` (latin/kiril A-B,
/// virgüllü ondalık) ya da ağırlık `25 кг`. Sunucunun öneri desenleriyle
/// aynı (`SalesUnitRules.cs`). Dart'ın `\b`'si kiril harfi tanımadığı için
/// ağırlığın sonu açık bakışla denetlenir ("кгм" eşleşmez).
final RegExp _packageToken = RegExp(
  r'\(\s*\d+(?:[.,]\d+)?\s*[AАaа]\s*\+\s*\d+(?:[.,]\d+)?\s*[BВbв]\s*\)'
  r'|\d+(?:[.,]\d+)?\s*(?:кг|kg)(?![A-Za-zА-Яа-яЁё0-9])',
  caseSensitive: false,
);

/// Lightweight product row used by the product picker dialogs.
/// Parsed from GET api/products (PascalCase keys).
class VariantProductPickModel {
  VariantProductPickModel({
    required this.productId,
    required this.name,
    this.sku,
    this.mainImage,
    this.erpSource,
    this.salesUnitName,
    this.minOrderQty,
    this.orderStep,
    this.stockAmount = 0,
    this.isActive = true,
  });

  final String productId;
  final String name;
  final String? sku;
  final String? mainImage;

  /// FAZ 49 — toplu satış grubu kurarken gereken alanlar: adet kuralı
  /// (en az / adım), stok ve ürünün satışta olup olmadığı.
  final int? minOrderQty;
  final int? orderStep;
  final int stockAmount;
  final bool isActive;

  /// FAZ 37 — satış birimi adı: grup kurarken aynı ürünün ambalajları
  /// ("Комплект 33 кг", "Комплект 29,7 кг") kolay seçilsin.
  final String? salesUnitName;

  /// Ürünün şirketi (`products.erpsource`, kod). Grup kurarken ilk seçilen
  /// ürün grubun şirketini belirliyor; sonraki aramalar buna daraltılıyor.
  final String? erpSource;

  factory VariantProductPickModel.fromJson(Map<String, dynamic> json) {
    return VariantProductPickModel(
      productId: json['ProductId'] ?? '',
      name: json['Name'] ?? '',
      sku: json['Sku'],
      mainImage: json['MainImage'],
      erpSource: json['ErpSource'],
      salesUnitName: json['SalesUnitName'],
      minOrderQty: json['MinOrderQty'],
      orderStep: json['OrderStep'],
      stockAmount: json['StockAmount'] ?? 0,
      isActive: json['IsActive'] ?? true,
    );
  }
}
