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
  });

  final String productId;
  final String name;
  final String? sku;
  final String? design;
  final String? color;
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
  var base = name;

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

/// Lightweight product row used by the product picker dialogs.
/// Parsed from GET api/products (PascalCase keys).
class VariantProductPickModel {
  VariantProductPickModel({
    required this.productId,
    required this.name,
    this.sku,
    this.mainImage,
    this.erpSource,
  });

  final String productId;
  final String name;
  final String? sku;
  final String? mainImage;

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
    );
  }
}
