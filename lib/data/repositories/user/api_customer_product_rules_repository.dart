import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
// GetX'in kendi FormData/MultipartFile'ı dio'nunkilerle çakışıyor.
import 'package:get/get.dart' hide FormData, MultipartFile;

import '../../../features/personalization/models/customer_product_rule_model.dart';
import '../../abstract/api_base_repository.dart';
import 'customer_product_rules_repository.dart';

/// [CustomerProductRulesRepository]'nin REST uygulaması.
///
/// Desen `ApiCompanySettingsRepository` ile aynı: yanıt hem PascalCase hem
/// camelCase karşılanıyor, API'nin kendi hata mesajı olduğu gibi taşınıyor.
/// Kural yazmada hata koduna (`validation_failed`, `special_price_channel`)
/// göre satır bilgisi ayrıca çıkarılıyor ki tablo hangi satırın reddedildiğini
/// gösterebilsin.
class ApiCustomerProductRulesRepository extends TApiRepositoryController<CustomerProductRuleCompany>
    implements CustomerProductRulesRepository {
  static ApiCustomerProductRulesRepository get instance => Get.find();

  ApiCustomerProductRulesRepository()
      : super(
          fromJson: (json) => CustomerProductRuleCompany.fromJson(json),
          // Satırlar yalnız toplu uçtan yazılıyor; taban sınıfın tekil
          // POST/PUT yolları bu kaynakta kullanılmıyor.
          toJson: (_) => <String, dynamic>{},
          getId: (block) => block.erpSourceId,
        );

  @override
  String getEndpoint() => 'product-rules';

  // ── Kurallar ────────────────────────────────────────────────────────────

  @override
  Future<List<CustomerProductRuleCompany>> getRules(String userId, {String? erpSource}) async {
    try {
      final response = await dio.get(
        'users/$userId/product-rules',
        queryParameters: {
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      if (_succeeded(response.data)) {
        return _dataList(response.data).map(CustomerProductRuleCompany.fromJson).toList();
      }
      throw _message(response.data) ?? 'Müşterinin ürün kuralları alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<CustomerProductRuleSaveResult> saveRules(
    String userId,
    List<CustomerProductRuleInput> rows,
  ) async {
    if (rows.isEmpty) return const CustomerProductRuleSaveResult();

    try {
      final response = await dio.put(
        'users/$userId/product-rules',
        data: {'rules': rows.map((r) => r.toJson()).toList()},
      );

      if (_succeeded(response.data)) {
        final data = _data(response.data);
        return CustomerProductRuleSaveResult.fromJson(
          data is Map ? data.cast<String, dynamic>() : <String, dynamic>{},
        );
      }
      throw CustomerProductRuleWriteException(
        _message(response.data) ?? 'Kurallar kaydedilemedi',
      );
    } on DioException catch (e) {
      throw _writeException(e);
    } on CustomerProductRuleWriteException {
      rethrow;
    } catch (e) {
      throw CustomerProductRuleWriteException(handleException(e));
    }
  }

  /// 400 / 404 / 409 gövdesini satır bilgisine çevirir.
  CustomerProductRuleWriteException _writeException(DioException e) {
    final body = e.response?.data;
    final status = e.response?.statusCode;
    final message = _message(body) ?? handleException(e);
    final code = body is Map ? (body['ErrorCode'] ?? body['errorCode'])?.toString() : null;
    final details = body is Map ? (body['ErrorDetails'] ?? body['errorDetails']) : null;

    if (code == 'validation_failed' && details is List) {
      final rowErrors = <int, String>{};
      for (final d in details.whereType<Map>()) {
        final index = d['Index'] ?? d['index'];
        final text = (d['Message'] ?? d['message'])?.toString() ?? '';
        if (index is num) {
          final i = index.toInt();
          rowErrors[i] = rowErrors.containsKey(i) ? '${rowErrors[i]} · $text' : text;
        }
      }
      return CustomerProductRuleWriteException(message, code: code, rowErrors: rowErrors);
    }

    if (code == 'special_price_channel' && details is List) {
      final ids = details
          .whereType<Map>()
          .map((d) => (d['ProductId'] ?? d['productId'])?.toString())
          .whereType<String>()
          .toList();
      return CustomerProductRuleWriteException(message, code: code, blockedProductIds: ids);
    }

    return CustomerProductRuleWriteException(
      message,
      code: status == 404 ? 'not_found' : code,
    );
  }

  // ── Excel ───────────────────────────────────────────────────────────────

  @override
  Future<CustomerRuleExportFile> exportExcel(
    String userId, {
    required String erpSource,
    required bool allProducts,
    required Map<String, String> labels,
  }) async {
    try {
      final response = await dio.post<List<int>>(
        'users/$userId/product-rules/excel/export',
        data: {
          'erpSource': erpSource,
          'allProducts': allProducts,
          'labels': labels,
        },
        options: Options(responseType: ResponseType.bytes),
      );

      final bytes = response.data ?? const <int>[];
      if (bytes.isEmpty) throw 'Boş dosya döndü';

      return CustomerRuleExportFile(
        bytes: bytes,
        fileName: _fileNameFrom(
          response.headers.value('content-disposition'),
          fallback: 'kurallar-$erpSource.xlsx',
        ),
      );
    } on DioException catch (e) {
      throw _messageFromBytes(e) ?? handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<CustomerRuleImportResult> importExcel(
    String userId,
    Uint8List bytes,
    String fileName, {
    required bool dryRun,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });

      final response = await dio.post(
        'users/$userId/product-rules/excel/import',
        data: formData,
        queryParameters: {'dryRun': dryRun},
        options: Options(contentType: 'multipart/form-data'),
      );

      // Satır hatası olan önizleme 200 + Success=false döner: sonuç yine
      // gösterilir (hangi satır neden reddedildi).
      final data = _data(response.data);
      if (data is Map) {
        return CustomerRuleImportResult.fromJson(data.cast<String, dynamic>());
      }
      throw _message(response.data) ?? 'İçe aktarım başarısız';
    } on DioException catch (e) {
      // Dosya düzeyindeki hata (başka müşterinin dosyası, eski sürüm, kapsam
      // dışı şirket) — sunucunun cümlesi olduğu gibi.
      throw _message(e.response?.data) ?? handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  // ── Fiyat listesi önerisi ───────────────────────────────────────────────

  @override
  Future<List<UserPriceSuggestion>> getPriceSuggestions(String userId) async {
    try {
      final response = await dio.get('users/$userId/price-suggestions');
      if (_succeeded(response.data)) {
        return _dataList(response.data).map(UserPriceSuggestion.fromJson).toList();
      }
      throw _message(response.data) ?? 'Fiyat listesi önerileri alınamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<PriceSuggestionRefreshResult> refreshPriceSuggestions(
    String userId, {
    required String erpSource,
  }) async {
    try {
      final response = await dio.post(
        'users/$userId/price-suggestions/refresh',
        queryParameters: {'erpSource': erpSource},
      );

      if (_succeeded(response.data)) {
        final data = _data(response.data);
        final map = data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
        List<Map<String, dynamic>> rows(String pascal) {
          final v = map[pascal] ?? map[pascal[0].toLowerCase() + pascal.substring(1)];
          return v is List
              ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
              : const [];
        }

        return PriceSuggestionRefreshResult(
          refreshed: rows('Refreshed').map(PriceSuggestionRefreshRow.fromJson).toList(),
          suggestions: rows('Suggestions').map(UserPriceSuggestion.fromJson).toList(),
        );
      }
      throw _message(response.data) ?? 'Öneri 1C\'den yenilenemedi';
    } on DioException catch (e) {
      // `iin_missing` (400) gibi kodları çağıran çevirebilsin.
      final body = e.response?.data;
      final code = body is Map ? (body['ErrorCode'] ?? body['errorCode'])?.toString() : null;
      if (code == 'iin_missing') throw const PriceSuggestionIinMissing();
      throw _describe(e);
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<List<UserPriceSuggestion>> dismissPriceSuggestion(String userId, String erpSource) async {
    try {
      final response = await dio.post('users/$userId/price-suggestions/$erpSource/dismiss');
      if (_succeeded(response.data)) {
        return _dataList(response.data).map(UserPriceSuggestion.fromJson).toList();
      }
      throw _message(response.data) ?? 'Öneri yok sayılamadı';
    } catch (e) {
      throw _describe(e);
    }
  }

  // ── yardımcılar ─────────────────────────────────────────────────────────

  dynamic _data(dynamic body) => body is Map ? (body['Data'] ?? body['data']) : null;

  List<Map<String, dynamic>> _dataList(dynamic body) {
    final data = _data(body);
    if (data is! List) return const [];
    return data.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  bool _succeeded(dynamic data) {
    if (data is! Map) return false;
    return (data['success'] ?? data['Success']) == true;
  }

  String? _message(dynamic data) {
    if (data is! Map) return null;
    final message = data['message'] ?? data['Message'];
    final text = message?.toString();
    return (text == null || text.isEmpty) ? null : text;
  }

  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null) return message;
    }
    return handleException(e);
  }

  String _fileNameFrom(String? contentDisposition, {required String fallback}) {
    if (contentDisposition == null) return fallback;
    final match =
        RegExp(r'filename\*?=(?:UTF-8'')?"?([^";]+)"?').firstMatch(contentDisposition);
    final name = match?.group(1)?.trim();
    return (name == null || name.isEmpty) ? fallback : Uri.decodeFull(name);
  }

  /// Bayt istenen yanıtta hata gövdesi de bayt gelir; JSON mesajını okur.
  String? _messageFromBytes(DioException e) {
    final data = e.response?.data;
    if (data is Map) return _message(data);
    if (data is List<int>) {
      try {
        return _message(jsonDecode(utf8.decode(data)));
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
