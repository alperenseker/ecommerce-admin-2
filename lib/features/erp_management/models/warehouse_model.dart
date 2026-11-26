/// FAZ 46 — bir şirketin 1C deposu (`erp_warehouses`) ve depodaki anlık
/// ürün sayısı.
///
/// `GET /api/warehouses` PascalCase döndürüyor; şirket uçlarındaki gibi
/// camelCase de karşılanıyor (sözleşme değişirse panel düşmesin).
class WarehouseModel {
  WarehouseModel({
    required this.erpSourceId,
    required this.erpSourceCode,
    required this.guid,
    required this.name,
    this.productsInStock = 0,
    this.isStockSource = false,
    this.lastSeenAt,
  });

  final String erpSourceId;
  final String erpSourceCode;

  /// 1C deposunun GUID'i. Sunucuya **olduğu gibi** geri gönderilir (harf
  /// büyüklüğü dahil); yalnız karşılaştırmalar büyük/küçük harf duyarsız.
  final String guid;
  final String name;

  /// Depoda şu an fiziksel stoğu olan ürün sayısı (K46.2).
  final int productsInStock;

  /// Şirketin "site stoğu" ayarında seçili mi (K46.4).
  final bool isStockSource;
  final DateTime? lastSeenAt;

  /// Gruplama anahtarı: şirket kimliği, yoksa kodu.
  String get sourceKey => erpSourceId.isNotEmpty ? erpSourceId : erpSourceCode;

  factory WarehouseModel.fromJson(Map<String, dynamic> json) {
    dynamic read(String pascal) =>
        json[pascal] ?? json[pascal[0].toLowerCase() + pascal.substring(1)];

    return WarehouseModel(
      erpSourceId: (read('ErpSourceId') ?? '').toString(),
      erpSourceCode: (read('ErpSourceCode') ?? '').toString(),
      guid: (read('Guid') ?? '').toString(),
      name: (read('Name') ?? '').toString(),
      productsInStock: _toInt(read('ProductsInStock')),
      isStockSource: read('IsStockSource') == true,
      lastSeenAt: DateTime.tryParse((read('LastSeenAt') ?? '').toString()),
    );
  }

  /// Depoları API'nin sırasını bozmadan şirket şirket gruplar
  /// (sunucu zaten şirket sırasıyla döndürüyor).
  static List<MapEntry<String, List<WarehouseModel>>> groupBySource(
      Iterable<WarehouseModel> warehouses) {
    final groups = <String, List<WarehouseModel>>{};
    for (final warehouse in warehouses) {
      groups.putIfAbsent(warehouse.sourceKey, () => []).add(warehouse);
    }
    return groups.entries.toList();
  }
}

/// `GET /api/warehouses` cevabı. FAZ 46 SQL'i koşulmamışsa sunucu boş liste
/// ve bir [message] döndürüyor; boş liste ile "henüz senkron yok" ayrılsın
/// diye mesaj da taşınıyor.
class WarehouseList {
  const WarehouseList({required this.items, this.message = ''});

  final List<WarehouseModel> items;
  final String message;
}

/// `GET /api/warehouses/products` satırı: seçili depolardan en az birinde
/// stoğu olan ürün, seçili depolar üzerinden toplamlarla.
class WarehouseProductStock {
  const WarehouseProductStock({
    required this.productId,
    this.qtyOnHand = 0,
    this.qtyReserved = 0,
  });

  final String productId;
  final double qtyOnHand;
  final double qtyReserved;

  factory WarehouseProductStock.fromJson(Map<String, dynamic> json) {
    return WarehouseProductStock(
      productId: (json['ProductId'] ?? json['productId'] ?? '').toString(),
      qtyOnHand: _toDouble(json['QtyOnHand'] ?? json['qtyOnHand']),
      qtyReserved: _toDouble(json['QtyReserved'] ?? json['qtyReserved']),
    );
  }
}

/// `PATCH /api/erp-sources/{id}/stock-warehouses` önizlemesi: ayar
/// kaydedilirse site stoğu nasıl değişir.
class StockWarehousesPreview {
  const StockWarehousesPreview({
    this.products = 0,
    this.inStockNow = 0,
    this.inStockAfter = 0,
    this.stockChanged = 0,
  });

  /// Şirketin ürün sayısı.
  final int products;

  /// Bugün sitede stokta görünen ürün sayısı.
  final int inStockNow;

  /// Ayar uygulanınca stokta görünecek ürün sayısı.
  final int inStockAfter;

  /// Stoğu değişecek ürün sayısı.
  final int stockChanged;

  factory StockWarehousesPreview.fromJson(Map<String, dynamic> json) {
    return StockWarehousesPreview(
      products: _toInt(json['products'] ?? json['Products']),
      inStockNow: _toInt(json['inStockNow'] ?? json['InStockNow']),
      inStockAfter: _toInt(json['inStockAfter'] ?? json['InStockAfter']),
      stockChanged: _toInt(json['stockChanged'] ?? json['StockChanged']),
    );
  }
}

/// `PATCH /api/erp-sources/{id}/stock-warehouses` cevabının `data` kısmı.
/// Bu denetleyici camelCase döndürüyor (şirket uçlarının hepsi gibi).
class StockWarehousesResult {
  const StockWarehousesResult({
    required this.erpSourceId,
    required this.warehouseGuids,
    required this.active,
    required this.dryRun,
    this.preview,
    this.message = '',
  });

  final String erpSourceId;

  /// Sunucunun kaydettiği (ya da önizlemede kaydedeceği) depolar.
  /// Boş = bütün depolar (ayar kapalı).
  final List<String> warehouseGuids;
  final bool active;
  final bool dryRun;
  final StockWarehousesPreview? preview;
  final String message;

  factory StockWarehousesResult.fromJson(Map<String, dynamic> json,
      {String message = ''}) {
    final guids = json['warehouseGuids'] ?? json['WarehouseGuids'];
    final preview = json['preview'] ?? json['Preview'];

    return StockWarehousesResult(
      erpSourceId: (json['erpSourceId'] ?? json['ErpSourceId'] ?? '').toString(),
      warehouseGuids:
          guids is List ? guids.map((g) => g.toString()).toList() : const [],
      active: (json['active'] ?? json['Active']) == true,
      dryRun: (json['dryRun'] ?? json['DryRun']) == true,
      preview: preview is Map
          ? StockWarehousesPreview.fromJson(Map<String, dynamic>.from(preview))
          : null,
      message: message,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
