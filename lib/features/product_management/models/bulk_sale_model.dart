import 'dart:math';

import 'variant_group_model.dart';

/// FAZ 49 — toplu satış grubu (`api/bulk-sale-groups`).
///
/// Grupta **fiyat tutulmaz**: her müşteri sitede kendi fiyat listesindeki
/// fiyatı görür ve onunla satın alır.
class BulkSaleGroupModel {
  BulkSaleGroupModel({
    required this.id,
    required this.name,
    this.description = '',
    this.isActive = true,
    this.sortOrder = 0,
    this.itemCount = 0,
    this.visibleCount = 0,
    this.erpSources = const [],
    this.images = const [],
    this.items = const [],
  });

  final String id;
  final String name;
  final String description;

  /// Sitede gösteriliyor mu. Kapalı grup silinmez, yalnız panelde durur.
  final bool isActive;

  /// Sitedeki sıra: küçük olan üstte.
  final int sortOrder;

  /// Liste ucundan gelir: ürün sayısı ve kaçının sitede göründüğü.
  final int itemCount;
  final int visibleCount;

  /// Gruptaki ürünlerin şirket kodları ve ilk birkaç görseli (liste ekranı).
  final List<String> erpSources;
  final List<String> images;

  /// Yalnız tek grup ucundan gelir (düzenleme ekranı).
  final List<BulkSaleItemModel> items;

  factory BulkSaleGroupModel.fromJson(Map<String, dynamic> json) {
    return BulkSaleGroupModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      isActive: json['isActive'] ?? true,
      sortOrder: json['sortOrder'] ?? 0,
      itemCount: json['itemCount'] ?? 0,
      visibleCount: json['visibleCount'] ?? 0,
      erpSources: List<String>.from(json['erpSources'] ?? const []),
      images: List<String>.from(json['images'] ?? const []),
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((item) => BulkSaleItemModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  BulkSaleGroupModel copyWith({bool? isActive}) {
    return BulkSaleGroupModel(
      id: id,
      name: name,
      description: description,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder,
      itemCount: itemCount,
      visibleCount: visibleCount,
      erpSources: erpSources,
      images: images,
      items: items,
    );
  }
}

/// Gruptaki bir ürün ve gruptaki adedi.
class BulkSaleItemModel {
  BulkSaleItemModel({
    required this.productId,
    required this.name,
    required this.quantity,
    this.sku,
    this.mainImage,
    this.erpSource,
    this.salesUnitName,
    this.minOrderQty,
    this.orderStep,
    this.stockAmount = 0,
    this.isVisible = true,
  });

  final String productId;
  final String name;
  final String? sku;
  final String? mainImage;

  /// Ürünün şirketi (kod). Bir grupta farklı şirketlerin ürünleri olabilir.
  final String? erpSource;

  final int quantity;

  /// Satış birimi ve adet kuralı (FAZ 36). Boşsa ürün tek tek satılır.
  final String? salesUnitName;
  final int? minOrderQty;
  final int? orderStep;

  final int stockAmount;

  /// Satışta olmayan ürün grupta durabilir ama müşteri onu görmez.
  final bool isVisible;

  int get minQty => max(1, minOrderQty ?? 1);
  int get step => max(1, orderStep ?? 1);

  /// Sunucudaki kuralın aynısı (`SalesUnitRules.Validate`).
  bool get hasValidQuantity => quantity >= minQty && (quantity - minQty) % step == 0;

  /// +/- düğmelerinin gideceği adetler; elle yazılmış geçersiz adetten de
  /// en yakın geçerli adede götürür.
  int get nextQuantity => quantity < minQty
      ? minQty
      : minQty + ((quantity - minQty) ~/ step + 1) * step;

  int get previousQuantity => quantity <= minQty
      ? minQty
      : minQty + ((quantity - minQty - 1) ~/ step) * step;

  factory BulkSaleItemModel.fromJson(Map<String, dynamic> json) {
    return BulkSaleItemModel(
      productId: json['productId'] ?? '',
      name: json['name'] ?? '',
      sku: json['sku'],
      mainImage: json['mainImage'],
      erpSource: json['erpSource'],
      quantity: json['quantity'] ?? 1,
      salesUnitName: json['salesUnitName'],
      minOrderQty: json['minOrderQty'],
      orderStep: json['orderStep'],
      stockAmount: json['stockAmount'] ?? 0,
      isVisible: json['isVisible'] ?? true,
    );
  }

  /// Ürün seçicisinden gruba eklenen ürün: adet, ürünün en az adediyle başlar.
  factory BulkSaleItemModel.fromPick(VariantProductPickModel product) {
    return BulkSaleItemModel(
      productId: product.productId,
      name: product.name,
      sku: product.sku,
      mainImage: product.mainImage,
      erpSource: product.erpSource,
      quantity: max(1, product.minOrderQty ?? 1),
      salesUnitName: product.salesUnitName,
      minOrderQty: product.minOrderQty,
      orderStep: product.orderStep,
      stockAmount: product.stockAmount,
      isVisible: product.isActive,
    );
  }

  BulkSaleItemModel withQuantity(int value) {
    return BulkSaleItemModel(
      productId: productId,
      name: name,
      sku: sku,
      mainImage: mainImage,
      erpSource: erpSource,
      quantity: value,
      salesUnitName: salesUnitName,
      minOrderQty: minOrderQty,
      orderStep: orderStep,
      stockAmount: stockAmount,
      isVisible: isVisible,
    );
  }

  Map<String, dynamic> toJson() => {'productId': productId, 'quantity': quantity};
}
