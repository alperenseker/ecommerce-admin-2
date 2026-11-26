import 'dart:convert';
import '../../../utils/constants/currency.dart';

//import 'package:cwt_ecommerce_admin_panel/features/product_management/models/product_review_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/models/review_model.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../utils/constants/enums.dart';
import '../../data_management/models/brand_model.dart';
//import '../../data_management/models/category_model.dart';
import '../../data_management/models/unit_model.dart';
import 'product_attribute_model.dart';
import 'product_variation_model.dart';
import 'sales_unit_model.dart';

class ProductModel {
  // Basic Information
  String id;
  String title;
  String lowerTitle;
  String? sku;
  String? description;
  double price;
  double? salePrice; // Sale or discounted price
  String? thumbnail; // Main Image
  List<String>? images; // List of image URLs
  ProductType productType; // simple, digital, variable

  // Inventory Information
  int stock; // Number of items in stock
  bool? isOutOfStock; // Whether product is out of stock
  int soldQuantity; // Total quantity sold

  // Brand & Category
  BrandModel? brand; // Associated brand
  List<String>? tags; // Multiple tags

  String? categoryId;

  // Product Unit
  UnitModel? unit; // Unit of measurement (weight, volume, etc.)

  // Product Attributes
  List<ProductAttributeModel>?
      attributes; // Product attributes (size, color, etc.)
  List<ProductVariationModel>? variations; // Variations based on attributes

  // Status & Visibility
  bool? isRecommended; // Whether product is recommended
  bool? isFeatured; // Whether product is featured
  bool? isActive; // Product visibility status (active/inactive)
  bool? isDraft; // Whether product is still in draft mode
  bool? isDeleted; // Soft delete flag

  // Promotion and Pricing
  bool? onSale; // Flag if on sale
  DateTime? saleStartDate; // Sale start date
  DateTime? saleEndDate; // Sale end date

  // Stats
  int? views; // Number of product views
  int? likes; // Number of likes or favorites

  // Ratings
  double? rating; // Average rating
  int? ratingCount; // Number of ratings
  int? reviewsCount; // Number of reviews
  List<ReviewModel>? lastReviews;
  int fiveStarCount;
  int fourStarCount;
  int threeStarCount;
  int twoStarCount;
  int oneStarCount;

  // Audit & History
  String? createdBy; // User who created the product
  DateTime? createdAt; // Creation timestamp
  String? updatedBy; // Last updated by user
  DateTime? updatedAt; // Last update timestamp

  // Api Fields
  String? erpProductId;
  String? barcode;
  String? shortDescription;
  double? oldPrice;
  String? vatRate;
  String? stockStatus;
  double? weight;
  double? depth;
  double? width;
  double? height;
  String? color;
  String? size;
  String? videoUrl;
  String? slug;
  String? metaTitle;
  String? metaDescription;
  bool? isNewArrival;
  String? status;
  DateTime? lastSyncedAt;
  String? syncStatus;
  DateTime? publishedAt;

  // New Api fields
  int? unitsPerBox;
  double? weightNet;
  double? weightGross;
  double? volume;

  /// **Ürünün şirketi** (`products.erpsource`) — Faz 23.
  ///
  /// 1C'nin alanıdır: panel yalnız **okur**, `toUpdateJson`'a girmez.
  /// Tek istisna ürün **oluşturma**: manuel ürünün hangi şirkete yazılacağını
  /// panel söyler (`POST /api/products` gövdesindeki `ErpSource` — Faz 20).
  /// Kimlik değil **kod** taşır (`fores`, `foral`).
  String? erpSource;

  // ── FAZ 36/37: satış birimi ─────────────────────────────────────────────
  // Satış birimi (salesUnitSize) DOLUYSA API'nin [price]'ı ambalaj fiyatı,
  // [stock]'u ambalaj cinsinden stoktur; 1C'nin değerleri [basePrice] ve
  // [stockBaseQty]'de. Boşsa ürün bugünkü gibidir.
  // Yazma ürün PUT'undan DEĞİL, `PUT /api/products/sales-units`'ten
  // ([salesUnitRow], [applySalesUnit]).

  /// 1C birimi (кг, шт …). Senkron yazar, panel salt okur.
  String? baseUnit;

  /// 1C'nin kesin stoğu, taban birimde (712,8 kg).
  double? stockBaseQty;

  /// Taban birim fiyatı (821 ₸/кг). Satış birimi yoksa [price] ile aynı.
  double? basePrice;

  /// Satış birimi adı ("Комплект 33 кг").
  String? salesUnitName;

  /// 1 satış birimi = kaç taban birim (33). `null` = satış birimi yok.
  double? salesUnitSize;

  /// En az sipariş adedi (satış birimi cinsinden). `null` = 1.
  int? minOrderQty;

  /// Adet adımı. `null` = 1.
  int? orderStep;

  /// Bir palette kaç satış birimi — yalnız bilgi.
  int? unitsPerPallet;

  ProductModel({
    required this.id,
    required this.title,
    required this.lowerTitle,
    this.description = '',
    this.sku,
    required this.price,
    this.salePrice,
    this.thumbnail,
    this.images,
    this.productType = ProductType.simple,
    this.stock = 0,
    this.isOutOfStock,
    this.soldQuantity = 0,
    this.brand,
    this.tags,
    this.categoryId,
    this.unit,
    this.attributes,
    this.variations,
    this.isRecommended = false,
    this.isFeatured = true,
    this.isActive = true,
    this.isDraft = true,
    this.isDeleted = false,
    this.onSale,
    this.saleStartDate,
    this.saleEndDate,
    this.views = 0,
    this.rating = 0.0,
    this.ratingCount = 0,
    this.reviewsCount = 0,
    // Initialize new review distribution fields to 0
    this.fiveStarCount = 0,
    this.fourStarCount = 0,
    this.threeStarCount = 0,
    this.twoStarCount = 0,
    this.oneStarCount = 0,
    this.likes = 0,
    this.createdBy,
    this.createdAt,
    this.updatedBy,
    this.updatedAt,

    // Api Fields
    this.erpProductId,
    this.barcode,
    this.shortDescription,
    this.oldPrice,
    this.vatRate,
    this.stockStatus,
    this.weight,
    this.depth,
    this.width,
    this.height,
    this.color,
    this.size,
    this.videoUrl,
    this.slug,
    this.metaTitle,
    this.metaDescription,
    this.isNewArrival = true,
    this.status,
    this.lastSyncedAt,
    this.syncStatus,
    this.publishedAt,
    this.unitsPerBox,
    this.weightNet,
    this.weightGross,
    this.volume,
    this.erpSource,
    this.baseUnit,
    this.stockBaseQty,
    this.basePrice,
    this.salesUnitName,
    this.salesUnitSize,
    this.minOrderQty,
    this.orderStep,
    this.unitsPerPallet,
  });

  /// Ürünün satış birimi var mı (API kuralı: miktar dolu ve pozitif).
  bool get hasSalesUnit => (salesUnitSize ?? 0) > 0;

  /// Ürünün kayıtlı satış birimi, `PUT sales-units` satırı olarak.
  SalesUnitRow get salesUnitRow => hasSalesUnit
      ? SalesUnitRow(
          productId: id,
          salesUnitName: salesUnitName,
          salesUnitSize: salesUnitSize,
          minOrderQty: minOrderQty,
          orderStep: orderStep,
          unitsPerPallet: unitsPerPallet,
        )
      : SalesUnitRow.clear(id);

  /// Yazılmış satış birimini modele işler (sunucunun döndürdüğü satır).
  ///
  /// [price] ve [stock] **görüntü için** yeniden hesaplanır: API ürün
  /// yanıtında bunları satış birimine göre veriyor (ambalaj fiyatı/stoğu)
  /// ve liste yenilenene kadar eski birimde kalmasınlar. Kural sunucudakinin
  /// aynısı (`SalesUnitRules.UnitPrice` / `UnitsInStock`); liste
  /// yenilendiğinde değerler zaten sunucudan gelir.
  void applySalesUnit(SalesUnitRow row) {
    final size = row.salesUnitSize;
    final hasUnit = (size ?? 0) > 0;

    salesUnitName = hasUnit ? row.salesUnitName : null;
    salesUnitSize = hasUnit ? size : null;
    minOrderQty = hasUnit ? row.minOrderQty : null;
    orderStep = hasUnit ? row.orderStep : null;
    unitsPerPallet = hasUnit ? row.unitsPerPallet : null;

    // Faz 36 öncesi API yanıtında taban değerler yok — tahmin yürütme.
    if (basePrice != null) price = hasUnit ? basePrice! * size! : basePrice!;
    if (stockBaseQty != null) {
      stock = hasUnit
          ? SalesUnitRules.unitsInStock(stockBaseQty!, size!)
          : stockBaseQty!.floor();
    }
  }

  /// Helper Function
  ///
  /// CHECK IF STOCK EXIST
  bool get isInStock {
    if (productType == ProductType.simple) return stock > 0 ? true : false;

    if (productType == ProductType.variable) {
      if (variations == null || variations!.isEmpty) return false;
      return variations!.any((variation) => variation.stock > 0 ? true : false);
    }

    return false;
  }

  /// Helper Function
  ///
  /// CHECK IF PRODUCT ON SALE
  bool get isOnSale {
    bool productOnSale = false;

    if (productType == ProductType.simple) {
      productOnSale = (salePrice != null && salePrice! > 0) ? true : false;
    } else {
      if (variations == null || variations!.isEmpty) return false;
      productOnSale = variations!
          .any((variation) => variation.salePrice > 0 ? true : false);
    }

    return productOnSale;
  }

  /// Helper Function
  ///
  /// CHECK STOCK TOTAL
  int get getStockTotal {
    if (productType == ProductType.simple) {
      return stock;
    } else {
      if (variations == null || variations!.isEmpty) return 0;
      return variations!.fold<int>(
          0, (previousValue, newValue) => previousValue + newValue.stock);
    }
  }

  /// Helper Function
  ///
  /// GET PRODUCT PRICE OR PRICE RANGE
  String get getProductPrice {
    double smallestPrice = double.infinity;
    double largestPrice = 0.0;

    // If no variations exist, return the simple price or sale price
    if (productType.name == ProductType.simple.name || variations!.isEmpty) {
      return AppCurrency.format(((salePrice ?? 0) > 0.0 ? salePrice : price) as double);
    } else {
      // Calculate the smallest and largest prices among variations
      for (var variation in variations!) {
        // Determine the price to consider (sale price if available, otherwise regular price)
        double priceToConsider =
            variation.salePrice > 0.0 ? variation.salePrice : variation.price;

        // Update smallest and largest prices
        if (priceToConsider < smallestPrice) {
          smallestPrice = priceToConsider;
        }

        if (priceToConsider > largestPrice) {
          largestPrice = priceToConsider;
        }
      }

      // If smallest and largest prices are the same, return a single price
      if (smallestPrice.isEqual(largestPrice)) {
        return largestPrice.toString();
      } else {
        // Otherwise, return a price range
        return '${AppCurrency.format(smallestPrice)} - ${AppCurrency.format(largestPrice)}';
      }
    }
  }

  /// GET PRODUCT SALE PRICE OR PRICE RANGE
  String get getProductPriceWithoutSalePrice {
    double smallestPrice = double.infinity;
    double largestPrice = 0.0;

    // If no variations exist, return the simple price or sale price
    if (productType.name == ProductType.simple.name || variations!.isEmpty) {
      return AppCurrency.format(price);
    } else {
      // Calculate the smallest and largest prices among variations
      for (var variation in variations!) {
        // Determine the price to consider (sale price if available, otherwise regular price)
        double priceToConsider = variation.price;

        // Update smallest and largest prices
        if (priceToConsider < smallestPrice) {
          smallestPrice = priceToConsider;
        }

        if (priceToConsider > largestPrice) {
          largestPrice = priceToConsider;
        }
      }

      if (largestPrice == 0) return '';

      // If smallest and largest prices are the same, return a single price
      if (smallestPrice.isEqual(largestPrice)) {
        return largestPrice.toString();
      } else {
        // Otherwise, return a price range
        return '${AppCurrency.format(smallestPrice)} - ${AppCurrency.format(largestPrice)}';
      }
    }
  }

  /// Helper Function
  ///
  /// GET MAX SALE OF SIMPLE OR VARIABLE PRODUCT
  String? get getMaxDiscountPercentage {
    double maxDiscountPercentage = 0.0;

    // If no variations exist, calculate discount for simple product
    if (productType == ProductType.simple || variations!.isEmpty) {
      return getSimpleProductSalePercentage;
    } else {
      // Loop through each variation to find the maximum discount percentage
      for (var variation in variations!) {
        if (variation.salePrice > 0.0 && variation.price > 0.0) {
          double discountPercentage =
              ((variation.price - variation.salePrice) / variation.price) * 100;

          // Update maxDiscountPercentage if the current variation has a higher discount
          if (discountPercentage > maxDiscountPercentage) {
            maxDiscountPercentage = discountPercentage;
          }
        }
      }

      // Return the highest discount percentage found
      return maxDiscountPercentage > 0.0
          ? maxDiscountPercentage.toStringAsFixed(0)
          : null;
    }
  }

  /// Helper Function
  ///
  /// GET PRODUCT SALE PERCENTAGE OR PRICE RANGE
  String get getSimpleProductSalePercentage {
    if (salePrice == null || salePrice! <= 0.0) return '';
    if (price <= 0) return '';

    double percentage = ((price - salePrice!) / price) * 100;
    return percentage.toStringAsFixed(0);
  }

  /// Helper Function
  ///
  /// GET PRODUCT SOLD QUANTITY
  String get getSoldQuantity {
    return productType.name == ProductType.simple.name
        ? soldQuantity.toString()
        : variations!
            .fold<int>(
                0,
                (previousValue, element) =>
                    previousValue + element.soldQuantity)
            .toString();
  }

  /// Calculates and updates the average rating based on previous and new ratings.
  /// Additionally, it updates the star distribution counts.
  void updateAverageRating(double newRating) {
    if (ratingCount == null || ratingCount == 0) {
      // If there are no existing ratings, the new rating becomes the average.
      rating = newRating;
    } else {
      // Calculate the new average using the previous total and the new rating.
      double totalRatingSum = (rating! * ratingCount!);
      rating = (totalRatingSum + newRating) / (ratingCount! + 1);
    }

    // Increment the rating count as a new rating has been added.
    ratingCount = (ratingCount ?? 0) + 1;

    // --- New Logic for Updating Star Distribution ---
    int intRating = newRating.toInt();
    if (intRating >= 5) {
      fiveStarCount++;
    } else if (intRating == 4) {
      fourStarCount++;
    } else if (intRating == 3) {
      threeStarCount++;
    } else if (intRating == 2) {
      twoStarCount++;
    } else if (intRating <= 1) {
      oneStarCount++;
    }
  }

  String get formattedDate => TFormatter.formatDate(createdAt);

  String get formattedUpdatedAtDate => TFormatter.formatDate(updatedAt);

  // toJson method to convert model to JSON format
  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'ProductId': id,
        'Name': title,
        // 'LowerTitle': lowerTitle,
        'Description': description ?? '',
        'Sku': sku ?? '',
        'Price': price,
        // 'SalePrice': salePrice,
        'MainImage': thumbnail ?? '',
        'Images': images?.join(',') ?? '',
        // 'ProductType': productType.name,
        'StockAmount': getStockTotal,
        // 'IsOutOfStock': !isInStock,
        // 'SoldQuantity': soldQuantity,
        // 'Brand': brand?.toJson(),
        // 'Tags': tags,
        // 'CategoryIds': categoryIds,
        // 'Categories': categories?.map((c) => c.toJson()).toList(),
        // 'Unit': unit?.toJson(),
        // 'Attributes': attributes?.map((attr) => attr.toJson()).toList(),
        // 'Variations':
        //     variations?.map((variation) => variation.toJson()).toList(),
        // 'IsRecommended': isRecommended,
        'IsFeatured': isFeatured ?? false,
        'IsActive': isActive ?? true,
        // 'IsDraft': isDraft,
        // 'IsDeleted': isDeleted,
        // 'OnSale': isOnSale,
        // 'SaleStartDate': saleStartDate?.toIso8601String(),
        // 'SaleEndDate': saleEndDate?.toIso8601String(),
        // 'Views': views,
        // 'Rating': rating,
        // 'RatingCount': ratingCount,
        // 'ReviewsCount': reviewsCount,
        // 'Likes': likes,
        // New review distribution fields
        // 'FiveStarCount': fiveStarCount,
        // 'FourStarCount': fourStarCount,
        // 'ThreeStarCount': threeStarCount,
        // 'TwoStarCount': twoStarCount,
        // 'OneStarCount': oneStarCount,
        // 'CreatedBy': createdBy,
        // 'CreatedAt': createdAt?.toIso8601String(),
        // 'UpdatedBy': updatedBy,
        // 'UpdatedAt': updatedAt?.toIso8601String(),

        // Api Fields
        'CategoryId': categoryId ?? '',
        'ErpProductId': erpProductId ?? '',
        'Barcode': barcode ?? '',
        'ShortDescription': shortDescription ?? '',
        'OldPrice': oldPrice ?? 0,
        'VatRate': vatRate?.toString() ?? '',
        'StockStatus': stockStatus?.toString() ?? '',
        'Weight': weight ?? 0,
        'Depth': depth ?? 0,
        'Width': width ?? 0,
        'Height': height ?? 0,
        'Color': color ?? '',
        'Size': size ?? '',
        'VideoUrl': videoUrl ?? '',
        'Slug': slug ?? '',
        'MetaTitle': metaTitle ?? '',
        'MetaDescription': metaDescription ?? '',
        'IsNewArrival': isNewArrival ?? true,
        'Status': status ?? '',
        // 'LastSyncedAt': lastSyncedAt?.toIso8601String(),
        // 'SyncStatus': syncStatus,
        // 'PublishedAt': publishedAt?.toIso8601String(),

        // New Api fields
        'UnitsPerBox': unitsPerBox ?? 0,
        'WeightNet': weightNet ?? 0,
        'WeightGross': weightGross ?? 0,
        'Volume': volume ?? 0,

        // Faz 20/23 — manuel ürünün şirketi. Boş gönderilirse API, kapsamı
        // TEK şirket olan adminde o şirketi kullanır; superAdmin ya da çok
        // şirketli adminde **400** döner (sessiz varsayılan bilerek yok).
        'ErpSource': erpSource ?? '',
      };

  /// PUT /api/products/{id} gövdesi.
  /// API (Faz 2) yalnız bu 10 alanı kabul ediyor; ad, kod, fiyat, stok, ölçü
  /// gibi alanların sahibi 1C ve gövdede görünürlerse istek 400 döner.
  /// [toJson] genel amaçlıdır (POST/oluşturma) — onu daraltma.
  Map<String, dynamic> toUpdateJson() {
    final data = <String, dynamic>{
      'CategoryId': categoryId ?? '',
      'MainImage': thumbnail ?? '',
      // API virgülle ayrılmış listeyi tanıyor — biçim değiştirilmemeli
      'Images': images?.join(',') ?? '',
      'VideoUrl': videoUrl ?? '',
      'IsActive': isActive ?? true,
      'Status': status ?? '',
      'IsFeatured': isFeatured ?? false,
      'IsNewArrival': isNewArrival ?? true,
      'Description': description ?? '',
      'ShortDescription': shortDescription ?? '',
    };

    // Lojistik ölçüleri. Form bunları yazılabilir gösteriyordu ama gövdeye
    // girmiyorlardı: kullanıcı yazıyor, kaydediyor, değer sessizce
    // kayboluyordu. API de kabul etmiyordu; ikisi birlikte düzeltildi.
    //
    // **Yalnız dolu olanlar gönderilir.** Boş bırakılan alan "değiştirme"
    // demektir: null gönderip var olan değeri silmeyiz. Bir ölçüyü kasten
    // boşaltmak Excel'den `#BOŞ` ile yapılıyor.
    if (unitsPerBox != null) data['UnitsPerBox'] = unitsPerBox;
    if (weightNet != null) data['WeightNet'] = weightNet;
    if (weightGross != null) data['WeightGross'] = weightGross;
    if (volume != null) data['Volume'] = volume;

    return data;
  }

  // fromJson method to create a model instance from JSON
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['ProductId'] ?? '',
      title: json['Name'] ?? '',
      lowerTitle: (json['Name'] ?? '').toString().toLowerCase(),

      description: json['Description'] ?? '',
      sku: json['Sku'],
      price: (json['Price'] ?? 0).toDouble(),
      // salePrice: json['SalePrice']?.toDouble(),
      thumbnail: json['MainImage'] ?? '',
      // images: json['Images'] is List
      //     ? List<String>.from(json['Images'])
      //     : json['Images'] is String && (json['Images'] as String).isNotEmpty
      //         ? List<String>.from(jsonDecode(json['Images']))
      //         : [],
      images: json['Images'] is List
          ? List<String>.from(json['Images'])
          : json['Images'] is String && (json['Images'] as String).isNotEmpty
              ? () {
                  final raw = json['Images'] as String;
                  try {
                    final decoded = jsonDecode(raw);
                    if (decoded is List) return List<String>.from(decoded);
                    if (decoded is String) return [decoded];
                    return <String>[];
                  } catch (_) {
                    // Plain string like "url" (not JSON)
                    return [raw];
                  }
                }()
              : [],

      productType: json['ProductType'] != null
          ? ProductType.values.firstWhere(
              (e) => e.name == json['ProductType'],
              orElse: () => ProductType.simple,
            )
          : ProductType.simple,

      stock: json['StockAmount'] ?? 0,

      // isOutOfStock: json['IsOutOfStock'] ?? false,
      // soldQuantity: json['SoldQuantity'] ?? 0,

      // brand: json['Brand'] != null
      //     ? BrandModel.fromJson(json['Brand']['id'], json['Brand'])
      //     : null,

      // tags: json['Tags'] != null ? List<String>.from(json['Tags']) : null,
      // categoryIds: json['CategoryId'] != null ? [json['CategoryId']] : null,
      categoryId: json['CategoryId'],

      // categories: json['Categories'] != null
      //     ? (json['Categories'] as List)
      //         .map((c) => CategoryModel.fromJson(c))
      //         .toList()
      //     : null,

      // unit: json['Unit'] != null
      //     ? UnitModel.fromJson(json['Unit']['id'], json['Unit'])
      //     : null,

      // attributes: json['Attributes'] != null
      //     ? (json['Attributes'] as List)
      //         .map((attr) => ProductAttributeModel.fromJson(attr))
      //         .toList()
      //     : null,

      // variations: json['Variations'] != null
      //     ? (json['Variations'] as List)
      //         .map((v) => ProductVariationModel.fromJson(v))
      //         .toList()
      //     : null,

      // isRecommended: json['IsRecommended'] ?? false,
      isFeatured: json['IsFeatured'] ?? false,
      isActive: json['IsActive'] ?? true,
      isDraft: json['Status'] == 'draft',
      // isDeleted: json['IsDeleted'] ?? false,
      // onSale: json['OnSale'] ?? false,
      // saleStartDate: json['SaleStartDate']?.toDate(),
      // saleEndDate: json['SaleEndDate']?.toDate(),

      // saleStartDate: json['SaleStartDate'] != null
      //     ? DateTime.tryParse(json['SaleStartDate'])
      //     : null,
      // saleEndDate: json['SaleEndDate'] != null
      //     ? DateTime.tryParse(json['SaleEndDate'])
      //     : null,

      // views: json['Views'] ?? 0,
      // rating: (json['Rating'] ?? 0).toDouble(),
      // ratingCount: json['RatingCount'] ?? 0,
      // reviewsCount: json['ReviewsCount'] ?? 0,

      // fiveStarCount: json['FiveStarCount'] ?? 0,
      // fourStarCount: json['FourStarCount'] ?? 0,
      // threeStarCount: json['ThreeStarCount'] ?? 0,
      // twoStarCount: json['TwoStarCount'] ?? 0,
      // oneStarCount: json['OneStarCount'] ?? 0,

      // likes: json['Likes'] ?? 0,
      // createdBy: json['CreatedBy'],
      createdAt: json['CreatedAt'] != null
          ? DateTime.tryParse(json['CreatedAt'])
          : null,

      // updatedBy: json['UpdatedBy'],
      updatedAt: json['UpdatedAt'] != null
          ? DateTime.tryParse(json['UpdatedAt'])
          : null,
      // API fields
      erpProductId: json['ErpProductId'],
      barcode: json['Barcode'],
      shortDescription: json['ShortDescription'],
      oldPrice: json['OldPrice']?.toDouble(),
      vatRate: json['VatRate'],
      stockStatus: json['StockStatus'],
      weight: json['Weight']?.toDouble(),
      depth: json['Depth']?.toDouble(),
      width: json['Width']?.toDouble(),
      height: json['Height']?.toDouble(),
      color: json['Color'],
      size: json['Size'],
      videoUrl: json['VideoUrl'],
      slug: json['Slug'],
      metaTitle: json['MetaTitle'],
      metaDescription: json['MetaDescription'],
      isNewArrival: json['IsNewArrival'],
      status: json['Status'],
      syncStatus: json['SyncStatus'],
      lastSyncedAt: json['LastSyncedAt'] != null
          ? DateTime.tryParse(json['LastSyncedAt'])
          : null,
      publishedAt: json['PublishedAt'] != null
          ? DateTime.tryParse(json['PublishedAt'])
          : null,

      // Lojistik ölçüleri. FAZ 37 — boş değer BOŞ kalır: eskiden `?? 0` ile
      // 0 okunuyor, form kaydedilince 0 yazılıyordu (boş ≠ 0). API null
      // alanı yanıta hiç koymuyor (`WhenWritingNull`).
      unitsPerBox: (json['UnitsPerBox'] as num?)?.toInt(),
      weightNet: (json['WeightNet'] as num?)?.toDouble(),
      weightGross: (json['WeightGross'] as num?)?.toDouble(),
      volume: (json['Volume'] as num?)?.toDouble(),

      // Faz 23 — ürünün şirketi (kod). Alan yoksa null kalır; eski/kısmi
      // yanıtlarda (updateSingleField'in yeniden kurduğu harita gibi) da
      // çökmemeli.
      erpSource: (json['ErpSource'] ?? json['erpSource'])?.toString(),

      // FAZ 36 — satış birimi. Satış birimsiz üründe SalesUnit* anahtarları
      // yanıtta yok (null yazılmıyor); BasePrice ve StockBaseQty her üründe.
      baseUnit: json['BaseUnit']?.toString(),
      stockBaseQty: (json['StockBaseQty'] as num?)?.toDouble(),
      basePrice: (json['BasePrice'] as num?)?.toDouble(),
      salesUnitName: json['SalesUnitName']?.toString(),
      salesUnitSize: (json['SalesUnitSize'] as num?)?.toDouble(),
      minOrderQty: (json['MinOrderQty'] as num?)?.toInt(),
      orderStep: (json['OrderStep'] as num?)?.toInt(),
      unitsPerPallet: (json['UnitsPerPallet'] as num?)?.toInt(),
    );
  }

  static ProductModel empty() => ProductModel(
      id: '', title: '', lowerTitle: '', price: 0, thumbnail: '', stock: 0);

  int get getImagesCount {
    int count = 0;

    // Count images list safely
    if (images != null && images!.isNotEmpty) {
      count += images!.where((img) => img.isNotEmpty).length;
    }

    return count;
  }

  @override
  String toString() {
    return 'ProductModel('
        'id: $id, '
        'title: $title, '
        'lowerTitle: $lowerTitle, '
        'sku: $sku, '
        'price: $price, '
        'salePrice: $salePrice, '
        'productType: ${productType.name}, '
        'stock: $stock, '
        'soldQuantity: $soldQuantity, '
        'isInStock: $isInStock, '
        'isDraft: $isDraft, '
        'isActive: $isActive, '
        'isDeleted: $isDeleted, '
        'status: $status, '
        'brand: ${brand?.name}, '
        'categoryId: $categoryId, '
        'tags: $tags, '
        'rating: $rating ($ratingCount ratings), '
        'reviewsCount: $reviewsCount, '
        'likes: $likes, '
        'views: $views, '
        'onSale: $isOnSale, '
        'createdAt: $createdAt, '
        'updatedAt: $updatedAt'
        ')';
  }
}
