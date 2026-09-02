import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';
import '../../../routes/routes.dart';

class DioClient {
  static final Dio _dio = Dio(BaseOptions(
    // 🔴 API-2 /ecommerce2 önekinin ARKASINDA yaşıyor (aynı sunucu, aynı
    // port, aynı sertifika; yönlendirmeyi API-1'deki YARP yapıyor).
    // Aynı adres api_authentication_repository.dart içinde de sabit —
    // birini değiştirip diğerini unutursan giriş bir API'ye, geri kalan
    // her istek ötekine gider ve hata "401" gibi görünür.
    baseUrl: 'https://ecom.aycom.kz:5006/ecommerce2/api/',
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ))..interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
    onError: (error, handler) {
      if (error.response?.statusCode == 401) {
        Get.offAllNamed(TRoutes.login);
      }
      return handler.next(error);
    },
  ));

  static Dio get instance => _dio;
}