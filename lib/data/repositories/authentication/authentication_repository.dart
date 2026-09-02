import 'package:cwt_ecommerce_admin_panel/data/repositories/authentication/api_authentication_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_model.dart';

abstract class AuthenticationRepository {
  // Authenticated user
  UserModel? get authUser;

  // Check if user is authenticated
  bool get isAuthenticated;

  void screenRedirect();

  // LOGIN
  Future<AuthSession> loginWithEmailAndPassword(String email, String password);

  // REGISTER
  Future<AuthSession> registerWithEmailAndPassword(String email, String password);

  // REGISTER USER BY ADMIN
  Future<AuthSession> registerUserByAdmin(String email, String password);

  // EMAIL VERIFICATION
  Future<void> sendEmailVerification();

  // FORGOT PASSWORD
  Future<void> sendPasswordResetEmail(String email);

  // REAUTHENTICATE
  Future<void> reAuthenticateWithEmailAndPassword(String email, String password);

  // CLOUD FUNCTIONS
  Future<void> assignAdminRoleInAuthentication(String email);
  Future<void> assignInvokerRole(String adminEmail);
  Future<String> createUser(String email, String password);
  Future<void> deleteUserViaHttp(String uid);

  // LOGOUT
  Future<void> logout();

  // DELETE ACCOUNT
  Future<void> deleteAccount();
}