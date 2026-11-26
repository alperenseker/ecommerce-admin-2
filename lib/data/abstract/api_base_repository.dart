import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:cwt_ecommerce_admin_panel/data/abstract/dio_client.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';

/// An API-specific implementation of the base repository controller.
/// This class provides REST API functionalities for handling data operations.
abstract class TApiRepositoryController<T>
    extends TBaseRepositoryController<T> {
  final Dio dio;
  final T Function(Map<String, dynamic>) fromJson;
  final Map<String, dynamic> Function(T) toJson;
  final String Function(T) getId;

  TApiRepositoryController({
    required this.fromJson,
    required this.toJson,
    required this.getId,
    Dio? dio,
  }) : dio = dio ?? DioClient.instance;

  // Variable to store pagination info
  int currentPage = 1;
  int pageSize = 10;
  int totalCount = 0;

  /// Abstract method to get the API endpoint path (e.g., 'categories', 'products')
  String getEndpoint();

  /// Method to set authorization token if needed
  void setAuthToken(String token) {
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  @override
  Future<List<T>> fetchPaginatedItems(int limit) async {
    try {
      pageSize = limit;

      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'page': currentPage,
          'pageSize': pageSize,
        },
      );

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;
        totalCount = response.data['TotalCount'] ?? 0;
        currentPage++;

        return dataList
            .map((json) => fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch items';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<List<T>> fetchAllItems() async {
    try {
      final response = await dio.get(getEndpoint());

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;
        return dataList
            .map((json) => fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch items';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<T> fetchSingleItem(String id) async {
    try {
      final response = await dio.get('${getEndpoint()}/$id');

      if (response.data['Success'] == true) {
        return fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        throw response.data['Message'] ?? 'Failed to fetch item';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<String> addItem(T item) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: toJson(item),
      );

      if (response.data['Success'] == true) {
        final data = response.data['Data'];
        return data['Id'].toString();
      } else {
        throw response.data['Message'] ?? 'Failed to add item';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateItem(T item) async {
    try {
      final id = getId(item);
      final response = await dio.put(
        '${getEndpoint()}/$id',
        data: toJson(item),
      );

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to update item';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/$id',
        data: json,
      );

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to update field';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> deleteItem(T item) async {
    try {
      final id = getId(item);
      final response = await dio.delete('${getEndpoint()}/$id');

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to delete item';
      }
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  // Get single item
  @override
  Future<T> getSingleItem(String id) async {
    try {
      return await fetchSingleItem(id);
    } catch (e) {
      throw handleException(e);
    }
  }

  // Get all items
  @override
  Future<List<T>> getAllItems() async {
    try {
      return await fetchAllItems();
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateSingleItemRecord(
      String id, Map<String, dynamic> json) async {
    try {
      return await updateSingleField(id, json);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> deleteItemRecord(T item) async {
    try {
      return await deleteItem(item);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<String> addNewItem(T item) async {
    try {
      return await addItem(item);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateItemRecord(T item) async {
    try {
      return await updateItem(item);
    } catch (e) {
      throw handleException(e);
    }
  }

  String _handleDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timeout. Please check your internet connection.';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) {
          return 'Unauthorized. Please login again.';
        } else if (statusCode == 403) {
          // Faz 22: rol yetmiyor demek — teknik hata değil.
          return TTexts.accessForbidden.tr;
        } else if (statusCode == 404) {
          // Faz 22: kapsam dışı kayıt da 404 dönüyor (karar K8, 403 kaydın
          // varlığını sızdırırdı). Kullanıcıya "bulunamadı" denir; bu bir
          // sistem hatası gibi gösterilmez.
          return TTexts.recordNotFound.tr;
        } else if (statusCode == 500) {
          return 'Server error. Please try again later.';
        }
        return e.response?.data['Message'] ??
            'Request failed with status code: $statusCode';
      case DioExceptionType.cancel:
        return 'Request cancelled.';
      case DioExceptionType.connectionError:
        return 'No internet connection. Please check your network.';
      default:
        return 'An unexpected error occurred.';
    }
  }

  String handleException(e) {
    if (e is DioException) {
      return _handleDioException(e);
    } else if (e is FormatException) {
      return 'Invalid data format.';
    } else if (e is String) {
      return e;
    } else {
      return 'Something went wrong. Please try again';
    }
  }

  /// FAZ 46 — sunucunun açıkladığı hatayı (`Message` / `message`) olduğu gibi
  /// taşır; yoksa [handleException]'a düşer.
  ///
  /// [handleException] alışılmadık durum kodlarında gövdeyi Map sanıp
  /// `data['Message']` okuyor; gövdesi JSON olmayan bir hata (ör. düz metin
  /// 405) orada **çökerdi**. Burada önce gövdenin türüne bakılıyor.
  String describeApiError(Object e) {
    if (e is String) return e;
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final message = (data['Message'] ?? data['message'])?.toString();
        if (message != null && message.isNotEmpty) return message;
      }
      final status = e.response?.statusCode;
      if (e.type == DioExceptionType.badResponse &&
          data is! Map &&
          !const [401, 403, 404, 500].contains(status)) {
        return '${TTexts.somethingWentWrong.tr} ($status)';
      }
    }
    return handleException(e);
  }
}
