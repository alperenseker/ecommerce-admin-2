import 'dart:convert';

import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/products/products_repository.dart';
// GetX'in Response/FormData sınıflarıyla çakışmasın diye önekli.
import 'package:dio/dio.dart' as dio_pkg;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../features/product_management/models/product_bulk_activation_model.dart';
import '../../../features/product_management/models/product_import_result_model.dart';
import '../../../features/product_management/models/product_model.dart';
import '../../../features/product_management/models/sales_unit_model.dart';
import 'package:t_utils/t_utils.dart';
import '../../../utils/constants/text_strings.dart';

class ApiProductRepository extends TApiRepositoryController<ProductModel>
    implements ProductRepository {
  static ApiProductRepository get instance => Get.find();

  ApiProductRepository()
      : super(
          fromJson: (json) => ProductModel.fromJson(json),
          toJson: (item) => {
            'Name': item.title,
            // 'LowerTitle': item.lowerTitle,
            'Description': item.description ?? '',
            'Sku': item.sku ?? '',
            'Price': item.price,
            // 'SalePrice': item.salePrice,
            'MainImage': item.thumbnail ?? '',
            'Images': item.images?.join(',') ?? '',
            // 'ProductType': item.productType.name,
            'StockAmount': item.getStockTotal,
            // 'IsOutOfStock': !item.isInStock,
            // 'SoldQuantity': item.soldQuantity,
            // 'Brand': item.brand?.toJson(),
            // 'Tags': item.tags,
            // 'CategoryIds': item.categoryIds,
            // 'Categories': item.categories?.map((c) => c.toJson()).toList(),
            // 'Unit': item.unit?.toJson(),
            // 'Attributes': item.attributes?.map((attr) => attr.toJson()).toList(),
            // 'Variations':
            //     item.variations?.map((variation) => variation.toJson()).toList(),
            // 'IsRecommended': item.isRecommended,
            'IsFeatured': item.isFeatured ?? false,
            'IsActive': item.isActive ?? true,
            // 'IsDraft': item.isDraft,
            // 'IsDeleted': item.isDeleted,
            // 'OnSale': item.isOnSale,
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
            'CategoryId': item.categoryId ?? '',
            'ErpProductId': item.erpProductId ?? '',
            'Barcode': item.barcode ?? '',
            'ShortDescription': item.shortDescription ?? '',
            'OldPrice': item.oldPrice ?? 0,
            'VatRate': item.vatRate?.toString() ?? '',
            'StockStatus': item.stockStatus?.toString() ?? '',
            'Weight': item.weight ?? 0,
            'Depth': item.depth ?? 0,
            'Width': item.width ?? 0,
            'Height': item.height ?? 0,
            'Color': item.color ?? '',
            'Size': item.size ?? '',
            'VideoUrl': item.videoUrl ?? '',
            'Slug': item.slug ?? '',
            'MetaTitle': item.metaTitle ?? '',
            'MetaDescription': item.metaDescription ?? '',
            'IsNewArrival': item.isNewArrival ?? true,
            'Status': item.status ?? '',
            // 'LastSyncedAt': lastSyncedAt?.toIso8601String(),
            // 'SyncStatus': syncStatus,
            // 'PublishedAt': publishedAt?.toIso8601String(),
          },
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'products';

  @override
  Future<String> addItem(ProductModel item) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: item.toJson(),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data['Success'] == true) {
          // Return the ProductId from the created product
          return data['Data']['ProductId'] ?? '';
        } else {
          throw Exception(data['Message'] ?? 'Failed to create product');
        }
      } else {
        throw Exception('Failed to create product: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  /// Faz 23 — panelin ürün listesi **yönetim bağlamında** okunur.
  ///
  /// `admin=true` olmadan API kapsamı uygulamıyor (Faz 20 kararı: müşteri
  /// çıktısı değişmesin diye yönetim bağlamı ayrı bir parametreyle
  /// isteniyor) — yani bu parametre gitmezse panel kapsam dışı ürünleri
  /// **görmeye** devam ederdi. [erpSource] yalnız superAdmin'in üst çubuktaki
  /// süzgeci; kapsamın yerine geçmez, üstüne biner.
  @override
  Future<List<ProductModel>> fetchAllItems({String? erpSource}) async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          // FAZ 46: 3500 → 10000. Süzgeçler (depo dahil) istemcide
          // uygulanıyor; liste tek seferde gelmeli (Fores ~3.200 ürün).
          'pageSize': 10000,
          'admin': true,
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .toList();
        } else {
          throw Exception(data['Message'] ?? 'Failed to fetch products');
        }
      } else {
        throw Exception('Failed to fetch products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  @override
  Future<List<ProductModel>> fetchPaginatedItems(int limit) async {
    try {
      // Yönetim bağlamı: kapsam sunucuda uygulansın (Faz 20).
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {'page': 1, 'pageSize': limit, 'admin': true},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .toList();
        } else {
          throw Exception(data['Message'] ?? 'Failed to fetch products');
        }
      } else {
        throw Exception('Failed to fetch products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      print(e.toString());
      throw TTexts.somethingWentWrong.tr;
    }
  }

@override
  Future<List<ProductModel>> fetchPaginatedItemsWithPageAndLimit(
      int page, int limit) async {
    try {
      // Yönetim bağlamı: kapsam sunucuda uygulansın (Faz 20).
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {'page': page, 'pageSize': limit, 'admin': true},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .toList();
        } else {
          throw Exception(data['Message'] ?? 'Failed to fetch products');
        }
      } else {
        throw Exception('Failed to fetch products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      print(e.toString());
      throw TTexts.somethingWentWrong.tr;
    }
  }

  /// Yönetim bağlamı: kapsam dışı ürün burada **404** döner (Faz 20).
  /// Müşteri tarafı `admin=true` göndermediği için etkilenmiyor.
  @override
  Future<ProductModel> fetchSingleItem(String id) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/$id',
        queryParameters: {'admin': true},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          return ProductModel.fromJson(data['Data']);
        } else {
          throw Exception(data['Message'] ?? 'Failed to fetch product');
        }
      } else {
        throw Exception('Failed to fetch product: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  @override
  Future<void> updateItem(ProductModel item) async {
    try {
      final encodedId = Uri.encodeComponent(item.id);

      print(encodedId);

      // PUT gövdesi yalnız panelin sahibi olduğu 10 alan (Faz 2 API kilidi).
      // toJson() geniştir ve POST'ta kullanılıyor — burada kullanılmaz,
      // yoksa API 1C'nin alanlarını gördüğü için 400 döner.
      final data = item.toUpdateJson();

      print(data);

      print('${getEndpoint()}/$encodedId');

      final response = await dio.put(
        '${getEndpoint()}/$encodedId',
        data: data,
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        final data = response.data;
        throw Exception(data['Message'] ?? 'Failed to update product');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      print(e.toString());
      throw TTexts.somethingWentWrong.tr;
    }
  }

  @override
  Future<void> updateItemRecord(ProductModel item) async {
    try {
      return await updateItem(item);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    try {
      // **Kısmi PUT.** API'nin ürün gövdesindeki her alan nullable: yalnız
      // gönderilen alanlar yazılır. Bu yüzden tek bir anahtarı çevirmek için
      // ürünü önce okuyup tam gövdeyle geri yazmaya gerek yok.
      //
      // Eskiden öyle yapılıyordu (fetch → toJson → fromJson → toUpdateJson) ve
      // bu tur, değeri olmayan alanları sıfıra çeviriyordu: listede "öne çıkan"
      // anahtarını çevirmek, ürünün boş olan ölçülerini 0 olarak yazardı.
      // Doğrudan göndermek bu sınıf hataları tümden ortadan kaldırıyor.
      //
      // Çağıranlar yalnız API'nin tanıdığı anahtarları veriyor
      // (IsActive / IsFeatured / IsNewArrival / CategoryId); tanımadığı bir
      // anahtar gelirse API 400 ile açıkça reddeder, sessizce yutmaz.
      final encodedId = Uri.encodeComponent(id);

      final response = await dio.put('${getEndpoint()}/$encodedId', data: json);

      if (response.statusCode != 200 && response.statusCode != 204) {
        final data = response.data;
        throw Exception(data['Message'] ?? 'Failed to update product');
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> deleteItem(ProductModel item) async {
    try {
      final response = await dio.delete('${getEndpoint()}/${item.id}');

      if (response.statusCode != 200 && response.statusCode != 204) {
        final data = response.data;
        throw Exception(data['Message'] ?? 'Failed to delete product');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  @override
  Future<List<ProductModel>> getAllRetailerProducts(String retailerId) async {
    try {
      // Assuming there's a retailerId query parameter
      final response = await dio.get('${getEndpoint()}?retailerId=$retailerId');

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .toList();
        } else {
          throw Exception(
              data['Message'] ?? 'Failed to fetch retailer products');
        }
      } else {
        throw Exception(
            'Failed to fetch retailer products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  /// Faz 22 — sipariş düzenlemedeki ürün seçicisi. `admin=true` kapsamı,
  /// `erpSource` ise **siparişin şirketini** uyguluyor; ikisi de sunucuda.
  /// Pasif ürünler de listeleniyor: admin bir siparişe elle eklerken ürünün
  /// sitede yayında olması gerekmiyor.
  @override
  Future<List<ProductModel>> searchProductsByErpSource(
    String query,
    String erpSource, {
    String? userId,
    int limit = 20,
  }) async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'search': query,
          'erpSource': erpSource,
          'admin': true,
          'page': 1,
          'pageSize': limit,
          // Fiyat siparişin müşterisine göre çözülsün: admin kendi fiyat
          // listesini değil, müşterinin göreceği fiyatı görmeli.
          if (userId != null && userId.isNotEmpty) 'userId': userId,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .toList();
        } else {
          throw Exception(data['Message'] ?? 'Failed to search products');
        }
      } else {
        throw Exception('Failed to search products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<List<ProductModel>> searchProducts(String query) async {
    try {
      final response = await dio
          .get('${getEndpoint()}?search=$query&pageSize=5&isActive=true');

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['Success'] == true) {
          final List<dynamic> productsJson = data['Data'] ?? [];
          return productsJson
              .map((json) => ProductModel.fromJson(json))
              .take(5)
              .toList();
        } else {
          throw Exception(data['Message'] ?? 'Failed to search products');
        }
      } else {
        throw Exception('Failed to search products: ${response.statusCode}');
      }
    } on FormatException catch (_) {
      throw const TFormatException();
    } on PlatformException catch (e) {
      throw TPlatformException(e.code).message;
    } catch (e) {
      throw TTexts.somethingWentWrong.tr;
    }
  }

  // ── Excel ile toplu düzenleme ───────────────────────────────────────────

  @override
  Future<ProductExportFile> exportExcel(
    ProductExportFilter filter, {
    required Map<String, String> labels,
    required String sheetName,
  }) async {
    try {
      final response = await dio.post<List<int>>(
        '${getEndpoint()}/excel/export',
        data: {
          ...filter.toJson(),
          'SheetName': sheetName,
          'Labels': labels,
        },
        options: dio_pkg.Options(responseType: dio_pkg.ResponseType.bytes),
      );

      final bytes = response.data ?? const <int>[];
      if (bytes.isEmpty) throw Exception('Boş dosya döndü');

      int header(String name, int fallback) =>
          int.tryParse(response.headers.value(name) ?? '') ?? fallback;

      return ProductExportFile(
        bytes: bytes,
        fileName: _fileNameFrom(response.headers.value('content-disposition')),
        totalCount: header('x-total-count', 0),
        page: header('x-page', filter.page),
        pageSize: header('x-page-size', filter.pageSize),
      );
    } on dio_pkg.DioException catch (e) {
      throw _messageFromBytes(e) ?? handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<ProductImportResult> importExcel(
    Uint8List bytes,
    String fileName, {
    required bool dryRun,
  }) async {
    try {
      final formData = dio_pkg.FormData.fromMap({
        'file': dio_pkg.MultipartFile.fromBytes(bytes, filename: fileName),
      });

      final response = await dio.post(
        '${getEndpoint()}/excel/import',
        data: formData,
        queryParameters: {'dryRun': dryRun},
        options: dio_pkg.Options(contentType: 'multipart/form-data'),
      );

      final data = response.data;
      if (data['Success'] != true) {
        throw Exception(data['Message'] ?? 'İçe aktarım başarısız');
      }

      return ProductImportResult.fromJson(data['Data'] as Map<String, dynamic>);
    } on dio_pkg.DioException catch (e) {
      // Sunucunun açıkladığı hatayı kullanıcıya olduğu gibi göster: "bu sütun
      // silinmiş", "başka şirketin dosyası" gibi mesajların genel bir
      // "bir şeyler ters gitti"ye dönüşmesi kullanıcıyı çaresiz bırakır.
      final message = e.response?.data is Map
          ? (e.response!.data as Map)['Message']?.toString()
          : null;
      throw message ?? handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  // ── FAZ 37: satış birimi ────────────────────────────────────────────────

  @override
  Future<List<SalesUnitRow>> updateSalesUnits(List<SalesUnitRow> rows) async {
    if (rows.isEmpty) return const [];
    if (rows.length > SalesUnitRules.maxRowsPerRequest) {
      throw SalesUnitWriteException(TTexts.salesUnitTooManyRows
          .trParams({'max': '${SalesUnitRules.maxRowsPerRequest}'}));
    }

    try {
      final response = await dio.put(
        '${getEndpoint()}/sales-units',
        data: rows.map((r) => r.toJson()).toList(),
      );

      final data = response.data;
      if (data is! Map || data['Success'] != true) {
        throw SalesUnitWriteException(
            (data is Map ? data['Message'] : null)?.toString() ??
                TTexts.somethingWentWrong.tr);
      }

      return ((data['Data'] ?? []) as List)
          .map((e) => SalesUnitRow.fromJson(e as Map<String, dynamic>))
          .toList();
    } on dio_pkg.DioException catch (e) {
      throw _salesUnitError(e);
    } on SalesUnitWriteException {
      rethrow;
    } catch (e) {
      throw SalesUnitWriteException(handleException(e));
    }
  }

  /// Uç hep ya hiç: hata ne olursa olsun HİÇBİR satır yazılmadı. Sunucunun
  /// mesajı olduğu gibi gösterilir — "3 ürün bulunamadı ya da şirketinize
  /// ait değil: …" gibi bir açıklamanın genel "kayıt yok"a dönüşmesi, adminin
  /// hangi ürünün sorun olduğunu bulmasını imkânsızlaştırırdı.
  SalesUnitWriteException _salesUnitError(dio_pkg.DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final message = body is Map ? body['Message']?.toString() : null;

    if (status == 400 && body is Map && body['ErrorDetails'] is List) {
      final issues = (body['ErrorDetails'] as List)
          .whereType<Map>()
          .map((x) => SalesUnitIssue.fromJson(Map<String, dynamic>.from(x)))
          .toList();
      return SalesUnitWriteException(
          message ?? TTexts.salesUnitValidationFailed.tr,
          issues: issues);
    }

    if (status == 403) return SalesUnitWriteException(TTexts.accessForbidden.tr);
    if ((status == 400 || status == 404) && message != null && message.isNotEmpty) {
      return SalesUnitWriteException(message);
    }

    return SalesUnitWriteException(handleException(e));
  }

  @override
  Future<SalesUnitSuggestionResult> fetchSalesUnitSuggestions(
      {String? erpSource}) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/sales-unit-suggestions',
        queryParameters: {
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      final data = response.data;
      if (data is! Map || data['Success'] != true) {
        throw (data is Map ? data['Message'] : null)?.toString() ??
            TTexts.somethingWentWrong.tr;
      }

      return SalesUnitSuggestionResult(
        items: ((data['Data'] ?? []) as List)
            .map((e) => SalesUnitSuggestion.fromJson(e as Map<String, dynamic>))
            .toList(),
        message: (data['Message'] ?? '').toString(),
      );
    } catch (e) {
      throw handleException(e);
    }
  }

  // ── FAZ 46: toplu aç / satıştan kaldır ─────────────────────────────────

  @override
  Future<ProductBulkActivationResult> bulkActivation({
    required List<String> productIds,
    required ProductBulkAction action,
    required bool dryRun,
  }) async {
    try {
      final response = await dio.post(
        '${getEndpoint()}/bulk-activation',
        data: {
          'ProductIds': productIds,
          'Action': action.apiValue,
          'DryRun': dryRun,
        },
        // Uygulama 10.000 ürüne kadar tek transaction; genel 30 sn'lik
        // okuma sınırı büyük seçimde dar kalabilir.
        options: dio_pkg.Options(receiveTimeout: const Duration(minutes: 2)),
      );

      return ProductBulkActivationResult.fromJson(_bulkData(response.data));
    } on dio_pkg.DioException catch (e) {
      throw _bulkError(e);
    } on ProductBulkActivationException {
      rethrow;
    } catch (e) {
      throw ProductBulkActivationException(describeApiError(e));
    }
  }

  @override
  Future<ProductBulkUndoResult> undoBulkActivation(String runId) async {
    try {
      final response = await dio.post(
        '${getEndpoint()}/bulk-activation/${Uri.encodeComponent(runId)}/undo',
        options: dio_pkg.Options(receiveTimeout: const Duration(minutes: 2)),
      );

      return ProductBulkUndoResult.fromJson(_bulkData(response.data));
    } on dio_pkg.DioException catch (e) {
      throw _bulkError(e);
    } on ProductBulkActivationException {
      rethrow;
    } catch (e) {
      throw ProductBulkActivationException(describeApiError(e));
    }
  }

  @override
  Future<List<ProductBulkRun>> fetchBulkActivationRuns({int limit = 10}) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/bulk-activation/runs',
        queryParameters: {'limit': limit},
      );

      final data = response.data;
      if (data is! Map || data['Success'] != true) {
        throw ProductBulkActivationException(
            (data is Map ? data['Message'] : null)?.toString() ??
                TTexts.somethingWentWrong.tr);
      }

      return ((data['Data'] ?? const []) as List)
          .whereType<Map>()
          .map((row) => ProductBulkRun.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } on dio_pkg.DioException catch (e) {
      throw _bulkError(e);
    } on ProductBulkActivationException {
      rethrow;
    } catch (e) {
      throw ProductBulkActivationException(describeApiError(e));
    }
  }

  /// Başarılı cevabın `Data` nesnesi; `Success != true` ise sunucunun mesajı.
  Map<String, dynamic> _bulkData(dynamic data) {
    if (data is! Map || data['Success'] != true) {
      throw ProductBulkActivationException(
          (data is Map ? data['Message'] : null)?.toString() ??
              TTexts.somethingWentWrong.tr);
    }
    final payload = data['Data'];
    return payload is Map ? Map<String, dynamic>.from(payload) : <String, dynamic>{};
  }

  /// Sunucunun mesajı olduğu gibi gösterilir; durum kodu da taşınır (geri
  /// almada 404 ile 409 ayrı anlatılıyor). Uç hiç yoksa (API henüz
  /// yayımlanmadı) 404/405 gelir — kullanıcıya "özellik sunucuda yok" denir.
  ProductBulkActivationException _bulkError(dio_pkg.DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final message = body is Map ? body['Message']?.toString() : null;

    if (message != null && message.isNotEmpty) {
      return ProductBulkActivationException(message, statusCode: status);
    }
    if (status == 403) {
      return ProductBulkActivationException(TTexts.accessForbidden.tr,
          statusCode: status);
    }
    if (status == 404 || status == 405) {
      return ProductBulkActivationException(TTexts.bulkNotAvailable.tr,
          statusCode: status);
    }
    return ProductBulkActivationException(describeApiError(e), statusCode: status);
  }

  /// `attachment; filename="products-fores-20260917-1030.xlsx"` → dosya adı.
  String _fileNameFrom(String? contentDisposition) {
    const fallback = 'products.xlsx';
    if (contentDisposition == null) return fallback;

    final match =
        RegExp(r'filename\*?=(?:UTF-8'')?"?([^";]+)"?').firstMatch(contentDisposition);
    final name = match?.group(1)?.trim();

    return (name == null || name.isEmpty) ? fallback : Uri.decodeFull(name);
  }

  /// Dışa aktarımda yanıt baytlarla istendiği için hata gövdesi de bayt gelir;
  /// JSON mesajını okunur hâle getirir.
  String? _messageFromBytes(dio_pkg.DioException e) {
    final data = e.response?.data;
    if (data is Map) return data['Message']?.toString();
    if (data is List<int>) {
      try {
        final decoded = jsonDecode(utf8.decode(data));
        if (decoded is Map) return decoded['Message']?.toString();
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
