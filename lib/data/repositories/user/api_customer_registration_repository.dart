import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/personalization/models/company_model.dart';
import '../../abstract/dio_client.dart';
import 'customer_registration_repository.dart';

/// [CustomerRegistrationRepository]'nin REST uygulaması.
///
/// Gövdeler PascalCase gönderiliyor (`Name`, `Surname`, `Iin` …) — web ve
/// mobil istemciler de böyle gönderiyor, sözleşmenin tek yazımı bu.
///
/// 🔴 **`DioClient.instance` bilerek kullanılmıyor.** Paylaşılan istemcinin
/// hata yakalayıcısı her 401'de `Get.offAllNamed(login)` çağırıyor; sicil
/// sorgusu (`company/{iin}`) yetki istemesi olası bir uç ve oradan gelecek bir
/// 401, adminin yarım kalan formunu silip onu giriş ekranına atardı. Bu akış
/// kendi istemcisini kullanıyor: taban adres ve jeton aynı yerden okunuyor,
/// yalnız yönlendiren yakalayıcı yok.
class ApiCustomerRegistrationRepository extends GetxService
    implements CustomerRegistrationRepository {
  static ApiCustomerRegistrationRepository get instance => Get.find();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: DioClient.instance.options.baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  /// Oturumun jetonu — `DioClient`'ın yazdığı anahtarın aynısı.
  Future<Options> _authorized([String? overrideToken]) async {
    final token = overrideToken ?? (await SharedPreferences.getInstance()).getString('auth_token');
    if (token == null || token.isEmpty) return Options();
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  @override
  Future<CompanyModel?> getCompanyByIin(String iin, {String? fallbackEmail}) async {
    try {
      final response = await _dio.get('company/$iin', options: await _authorized());
      return _readCompany(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;

      // Sicilde yok — kayıt hatası değil, IP akışının normal girişi.
      if (status == 404) return null;

      // Uç adminin jetonunu kabul etmiyorsa web'in yolunu dene: ön kayıtla
      // alınan geçici jeton. Ön kayıt bir yan etki (e-posta için kayıt satırı
      // açar), o yüzden yalnız burada — başarılı sorguda hiç çağrılmıyor.
      if ((status == 401 || status == 403) &&
          fallbackEmail != null &&
          fallbackEmail.isNotEmpty) {
        final tempToken = await _preRegister(fallbackEmail);
        if (tempToken.isNotEmpty) return _lookupWithToken(iin, tempToken);
      }

      throw _describe(e);
    } catch (e) {
      throw _describe(e);
    }
  }

  @override
  Future<String> registerCustomer({
    required String name,
    required String surname,
    required String email,
    required String password,
    required String phone,
    required String accountType,
    String iin = '',
  }) async {
    try {
      final response = await _dio.post(
        'auth/register',
        options: await _authorized(),
        data: {
          'Name': name,
          'Surname': surname,
          'UserName': '',
          'Email': email,
          'Password': password,
          'Phone': phone,
          'ProfileImage': '',
          'DeviceToken': '',
          'AccountType': accountType,
          'Iin': iin,
        },
      );

      if (!_succeeded(response.data)) {
        throw _message(response.data) ?? 'Müşteri kaydedilemedi';
      }

      return _userId(response.data);
    } catch (e) {
      throw _describe(e);
    }
  }

  /// Geçici jetonla tekrar sorgu. Buradaki 404 de "sicilde yok" demek.
  Future<CompanyModel?> _lookupWithToken(String iin, String tempToken) async {
    try {
      final response = await _dio.get('company/$iin', options: await _authorized(tempToken));
      return _readCompany(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _describe(e);
    }
  }

  /// `POST /api/auth/pre-register` — sicil sorgusunu yetkilendiren geçici
  /// jeton. Alınamazsa boş döner; çağıran asıl hatayı fırlatır.
  Future<String> _preRegister(String email) async {
    try {
      // Anonim uç: web ve mobil de jeton göndermeden çağırıyor.
      final response = await _dio.post(
        'auth/pre-register',
        data: {
          'Email': email,
          'Name': '',
          'Surname': '',
          'AccountType': 'company',
        },
      );

      final data = response.data;
      if (data is! Map) return '';
      final token = data['tempToken'] ?? data['TempToken'] ?? (data['data'] is Map ? data['data']['tempToken'] : null);
      return token?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Gövdeyi şirkete çevirir. `success: false`, boş `data` ya da adı/müdürü
  /// olmayan kayıt "sicilde yok" sayılır — web'in `!companyRes.data` kontrolü.
  CompanyModel? _readCompany(dynamic body) {
    if (body is! Map || !_succeeded(body)) return null;

    final data = body['data'] ?? body['Data'];
    if (data is! Map) return null;

    final company = CompanyModel.fromJson(Map<String, dynamic>.from(data));
    return company.isEmpty ? null : company;
  }

  bool _succeeded(dynamic data) {
    if (data is! Map) return false;
    return (data['success'] ?? data['Success']) == true;
  }

  String? _message(dynamic data) {
    if (data is! Map) return null;
    final message = data['message'] ?? data['Message'];
    final text = message?.toString() ?? '';
    return text.isEmpty ? null : text;
  }

  String _userId(dynamic data) {
    if (data is! Map) return '';
    final id = data['userId'] ?? data['UserId'] ?? data['userID'] ?? data['UserID'];
    return id?.toString() ?? '';
  }

  /// Sunucunun kendi mesajı varsa o gösterilir ("Bu e-posta zaten kayıtlı",
  /// kayıt kapısı metni …). Admin ancak gerçek sebebi görürse ne yapacağını
  /// bilir; genel bir "işlem başarısız" yeterli değil.
  String _describe(Object e) {
    if (e is DioException) {
      final message = _message(e.response?.data);
      if (message != null) return message;

      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timeout. Please check your internet connection.';
        case DioExceptionType.connectionError:
          return 'No internet connection. Please check your network.';
        default:
          return 'Request failed with status code: ${e.response?.statusCode}';
      }
    }
    if (e is String) return e;
    return e.toString();
  }
}
