import 'dart:convert';
import 'package:cwt_ecommerce_admin_panel/data/repositories/authentication/authentication_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/chat/chat_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_model.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t_utils/t_utils.dart';

import '../../../features/authentication/controllers/account_switch_controller.dart';
import '../../../features/personalization/controllers/user_controller.dart';
import '../../../routes/routes.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/text_strings.dart';

class AuthSession {
  final String token;
  final UserModel user;

  const AuthSession({
    required this.token,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userData = json['user'] ?? {};
    return AuthSession(
      token: json['token']?.toString() ?? '',
      user: UserModel.fromJson(userData['userId']?.toString() ?? '', userData),
    );
  }

  @override
  String toString() {
    return 'AuthSession(token: $token, user: ${user.email})';
  }
}

class ApiAuthenticationRepository extends GetxController
    implements AuthenticationRepository {
  static ApiAuthenticationRepository get instance => Get.find();

  // 🔴 /ecommerce2 öneki dahil. İkiz sabit: dio_client.dart -> baseUrl.
  // İkisi AYNI adresi göstermeli.
  static const String _baseUrl = 'https://ecom.aycom.kz:5006/ecommerce2/api';

  // Storage keys
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';

  String? _authToken;
  String? _userId;
  String? _userEmail;

  UserModel? _authUser;

  @override
  UserModel? get authUser => _authUser;

  @override
  bool get isAuthenticated => _authToken != null && _authToken!.isNotEmpty;

  @override
  void onReady() {
    super.onReady();
    loadStoredAuth();
  }

  /// Load stored authentication data from SharedPreferences
  ///
  /// Faz 32 — `main()` bunu `runApp`'ten **önce** bekliyor: hesap değiştirme
  /// paneli baştan yüklediği için oturum, ilk kare çizilmeden yerinde olmalı
  /// (aynısı sayfa yenilemesi için de geçerli).
  Future<void> loadStoredAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString(_tokenKey);
      _userId = prefs.getString(_userIdKey);
      _userEmail = prefs.getString(_userEmailKey);

      // Faz 32 — oturumu depodan geri kur. Yalnız jetonu okumak yetmiyordu:
      // `authUser` boş kaldığı için UserController profili boş kimlikle
      // çekmeye çalışıyordu. Buradaki model bir **tohum**; tam profil yine
      // `fetchUserDetails()` ile API'den geliyor.
      if (_authToken != null && _authToken!.isNotEmpty && (_userId?.isNotEmpty ?? false)) {
        _authUser = UserModel(
          id: _userId!,
          email: _userEmail ?? '',
          isEmailVerified: true,
        );
      }
    } catch (e) {
      print('Error loading stored auth: $e');
    }
  }

  /// Save authentication data to SharedPreferences
  Future<void> _saveAuth(String token, String userId, String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userIdKey, userId);
      await prefs.setString(_userEmailKey, email);
      _authToken = token;
      _userId = userId;
      _userEmail = email;
    } catch (e) {
      print('Error saving auth: $e');
    }
  }

  /// Clear stored authentication data
  Future<void> _clearAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userEmailKey);
      _authToken = null;
      _userId = null;
      _userEmail = null;
    } catch (e) {
      print('Error clearing auth: $e');
    }
  }

  /// Get authorization headers
  Map<String, String> _getHeaders({bool includeAuth = true}) {
    final headers = {'Content-Type': 'application/json'};
    if (includeAuth && _authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  @override
  void screenRedirect() async {
    if (isAuthenticated) {
      try {
        final userController = Get.put(UserController());
        if (userController.user.value.id.isEmpty) {
          await userController.fetchUserDetails();
        }

        // Faz 22: superAdmin de panele girebiliyor. Buraya kadar rolü
        // `demo`/`admin` olmayan herkes çıkışa düşüyordu; superAdmin şirket
        // seçicisinin (ve Faz 23'ün atama ekranının) sahibi olduğu için
        // listeye eklendi. Rolün ne yapabildiğini API belirliyor.
        final role = userController.user.value.role;
        if (role == AppRole.demo ||
            role == AppRole.admin ||
            role == AppRole.superAdmin) {
          Get.offAllNamed(TRoutes.dashboard);
        } else {
          logout();
        }
      } catch (e) {
        print('Error in screenRedirect: $e');
      }
    } else {
      TFullScreenLoader.stopLoading();
      Get.offAllNamed(TRoutes.login);
    }
  }

  @override
  Future<AuthSession> loginWithEmailAndPassword(
      String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({
          'Email': email,
          'Password': password,
          'TwoFactorCode': '',
          'TwoFactorRecoveryCode': '',
        }),
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Login failed (${response.statusCode}), response: ${response.body}');
      }

      if (response.body.isEmpty) {
        throw const FormatException('Empty response body');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['success'] != true) {
        throw Exception(data['message'] ?? 'Login failed');
      }

      Get.find<ChatRepository>().connectSignalR(data['user']['userId']);

      // ✅ Build AuthSession from API response
      final session = AuthSession.fromJson(data);

      // ✅ Persist auth
      _authUser = session.user;
      await _saveAuth(
        session.token,
        session.user.id,
        session.user.email,
      );

      print(session);
      return session;
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  /// Alternative login method that returns the user data directly
  Future<Map<String, dynamic>> loginAndGetUser(
      String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({
          'Email': email,
          'Password': password,
          'TwoFactorCode': '',
          'TwoFactorRecoveryCode': '',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Save authentication data
        await _saveAuth(
          data['token'],
          data['user']['userId'],
          data['user']['email'],
        );

        return data['user'];
      } else {
        throw Exception(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  @override
  Future<AuthSession> registerWithEmailAndPassword(
      String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/register'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({
          'Name': '',
          'Surname': '',
          'Email': email,
          'Phone': '',
          'Password': password,
          'ProfileImage': '',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Note: AuthSession is Firebase-specific
        throw UnimplementedError(
          'AuthSession is Firebase-specific. Handle registration response directly.',
        );
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  /// Alternative registration method with full user details
  Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    String name = '',
    String surname = '',
    String phone = '',
    String profileImage = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/register'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({
          'Name': name,
          'Surname': surname,
          'Email': email,
          'Phone': phone,
          'Password': password,
          'ProfileImage': profileImage,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'userId': data['userId'],
          'email': data['email'],
          'message': data['message'],
        };
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  @override
  Future<AuthSession> registerUserByAdmin(String email, String password) async {
    // This would require an admin endpoint in your API
    // Example: POST /api/admin/users/create
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/admin/users/create'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({
          'Email': email,
          'Password': password,
          'Name': '',
          'Surname': '',
          'Phone': '',
          'ProfileImage': '',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        throw UnimplementedError(
          'AuthSession is Firebase-specific. Handle admin registration response directly.',
        );
      } else {
        throw Exception(data['message'] ?? 'User creation failed');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    // This would require an endpoint in your API
    // Example: POST /api/auth/send-verification-email
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/send-verification-email'),
        headers: _getHeaders(includeAuth: true),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['message'] ?? 'Failed to send verification email');
      }
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    // This would require an endpoint in your API
    // Example: POST /api/auth/forgot-password
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/forgot-password'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({'Email': email}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(
            data['message'] ?? 'Failed to send password reset email');
      }
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<void> reAuthenticateWithEmailAndPassword(
      String email, String password) async {
    // For API-based auth, we can just attempt to login again
    try {
      await loginAndGetUser(email, password);
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<void> assignAdminRoleInAuthentication(String email) async {
    // This would require an admin endpoint in your API
    // Example: POST /api/admin/roles/assign
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/admin/roles/assign'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({
          'Email': email,
          'Role': 'admin',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['message'] ?? 'Failed to assign admin role');
      }

      // Refresh the current user's token if needed
      if (_userEmail == email) {
        // You might need to refresh the token or re-login
      }
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<void> assignInvokerRole(String adminEmail) async {
    // This would require an admin endpoint in your API
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/admin/roles/assign-invoker'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({'AdminEmail': adminEmail}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        print(data['message']);
      } else {
        throw Exception(data['message'] ?? 'Failed to assign invoker role');
      }
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<String> createUser(String email, String password) async {
    // This would require an admin endpoint in your API
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/admin/users/create'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({
          'Email': email,
          'Password': password,
          'Name': '',
          'Surname': '',
          'Phone': '',
          'ProfileImage': '',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['userId'];
      } else {
        throw Exception(data['message'] ?? 'Failed to create user');
      }
    } catch (e) {
      handleAuthException(e);
      return '';
    }
  }

  @override
  Future<void> deleteUserViaHttp(String uid) async {
    // This would require an admin endpoint in your API
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/admin/users/$uid'),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode != 200) {
        print('Failed to delete user: ${response.body}');
      }
    } catch (e) {
      print('Error calling deleteUser endpoint: $e');
    }
  }

  @override
  Future<void> logout() async {
    try {
      final loggedOutUserId = _userId;

      // Optional: Call logout endpoint if your API has one
      try {
        await http.post(
          Uri.parse('$_baseUrl/auth/logout'),
          headers: _getHeaders(includeAuth: true),
        );
      } catch (_) {
        // Ignore logout endpoint errors
      }

      // Faz 32 — çıkış yapılan hesabın saklı parolası bu cihazda kalmasın:
      // ortak bir bilgisayarda "çıkış yaptım" demek, listeden de düştü demek.
      // Diğer hesaplar listede kalır, tek tıkla geçiş bozulmaz.
      AccountSwitchController.liveInstance?.forgetOnLogout(loggedOutUserId);

      // Clear local authentication data
      await _clearAuth();
      UserController.instance.user.value = UserModel.empty();
      Get.offAllNamed(TRoutes.login);
    } catch (e) {
      handleAuthException(e);
    }
  }

  @override
  Future<void> deleteAccount() async {
    // This would require an endpoint in your API
    // Example: DELETE /api/auth/account
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/auth/account'),
        headers: _getHeaders(includeAuth: true),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['message'] ?? 'Failed to delete account');
      }

      // Clear local data after successful deletion
      await _clearAuth();
      UserController.instance.user.value = UserModel.empty();
      Get.offAllNamed(TRoutes.login);
    } catch (e) {
      handleAuthException(e);
    }
  }

  /// Get current user details from API
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/auth/user'),
        headers: _getHeaders(includeAuth: true),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['user'];
      } else {
        throw Exception(data['message'] ?? 'Failed to get user details');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  /// Refresh authentication token
  Future<void> refreshToken() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/refresh-token'),
        headers: _getHeaders(includeAuth: true),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        await _saveAuth(
          data['token'],
          _userId ?? '',
          _userEmail ?? '',
        );
      } else {
        throw Exception(data['message'] ?? 'Failed to refresh token');
      }
    } catch (e) {
      handleAuthException(e);
      rethrow;
    }
  }

  void handleAuthException(dynamic e) {
    if (e is PlatformException) {
      throw TPlatformException(e.code).message;
    } else if (e is FormatException) {
      throw const TFormatException();
    } else if (e is http.ClientException) {
      throw 'Network error. Please check your connection.';
    } else if (e is Exception) {
      throw e.toString().replaceAll('Exception: ', '');
    } else {
      print(e.message);
      throw TTexts.somethingWentWrong.tr;
    }
  }
}
