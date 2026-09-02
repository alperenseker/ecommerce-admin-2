import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/authentication/authentication_repository.dart';
import '../../../../utils/constants/image_strings.dart';
import '../../../utils/constants/text_strings.dart';
import 'account_switch_controller.dart';
/// Controller for handling login functionality
class LoginController extends GetxController {
  static LoginController get instance => Get.find();

  /// Whether the password should be hidden
  final hidePassword = true.obs;

  /// Whether the user has selected "Remember Me"
  final rememberMe = false.obs;

  /// Local storage instance for remembering email and password
  final localStorage = GetStorage();

  /// Text editing controller for the email field
  final email = TextEditingController();

  /// Text editing controller for the password field
  final password = TextEditingController();

  /// Form key for the login form
  final loginFormKey = GlobalKey<FormState>();

  @override
  void onInit() {
    // Faz 32 — "hesap ekle" kipinde giriş ekranı, açık oturumun üstüne
    // ikinci bir hesap eklemek için açılıyor: "beni hatırla" ile başka bir
    // hesabın bilgilerini doldurmak yanlış olur.
    final switcher = AccountSwitchController.liveInstance;
    if (switcher != null && switcher.addAccountMode.value) {
      email.text = switcher.pendingEmail.value ?? '';
      password.text = '';
    } else {
      // Retrieve stored email and password if "Remember Me" is selected
      email.text = localStorage.read('REMEMBER_ME_EMAIL') ?? '';
      password.text = localStorage.read('REMEMBER_ME_PASSWORD') ?? '';
    }
    super.onInit();
  }

  /// Handles email and password sign-in process
  Future<void> emailAndPasswordSignIn() async {
    try {
      // Start Loading
      TFullScreenLoader.openLoadingDialog(TTexts.loggingYouIn.tr, TImages.ridingIllustration);

      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // Form Validation
      if (!loginFormKey.currentState!.validate()) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // Save Data if Remember Me is selected
      if (rememberMe.value) {
        localStorage.write('REMEMBER_ME_EMAIL', email.text.trim());
        localStorage.write('REMEMBER_ME_PASSWORD', password.text.trim());
      }

      // Login user using Email & Password Authentication
      final session = await Get.find<AuthenticationRepository>().loginWithEmailAndPassword(email.text.trim(), password.text.trim());

      // Note: Fetching of user data on login and Settings info has been moved to OnInit()

      // Faz 32 — hesabı hızlı geçiş listesine yaz. Kayıt bu cihazda kalır;
      // aynı hesaba ait eski kayıt varsa parolası tazelenir.
      //
      // Buradaki `Get.find` denetleyiciyi kurabilir; giriş başarılı olduğu
      // için artık sakıncası yok (`screenRedirect` de hemen ardından
      // UserController'ı kuruyor).
      // Kimlik **girişin döndürdüğü oturumdan** alınıyor: hesap eklerken
      // UserController hâlâ önceki hesabın profilini tutuyor, oradan okunsa
      // yeni hesabın bilgileri eski hesabın satırına yazılırdı.
      final switcher = Get.find<AccountSwitchController>();
      switcher.rememberAccount(
        userId: session.user.id,
        email: email.text.trim(),
        password: password.text.trim(),
      );

      // Hesap ekleme kipinde giriş: panele **temiz** dönmek gerekiyor, çünkü
      // ayaktaki denetleyiciler hâlâ önceki hesabın verisini tutuyor.
      // Rol denetimi orada `screenRedirect` ile aynı şekilde yapılıyor.
      if (switcher.addAccountMode.value) {
        await switcher.finishAddAccount();
        return;
      }

      // Redirect
      Get.find<AuthenticationRepository>().screenRedirect();
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TNotificationOverlay.error(context: Get.context!, title: e.toString());
    }
  }

  /// Handles registration of admin user
  // Future<void> registerAdmin() async {
  //   try {
  //     // Start Loading
  //     TFullScreenLoader.openLoadingDialog(TTexts.registeringAdminAccount.tr, TImages.ridingIllustration);

  //     // Check Internet Connectivity
  //     final isConnected = await NetworkManager.instance.isConnected();
  //     if (!isConnected) {
  //       TFullScreenLoader.stopLoading();
  //       return;
  //     }

  //     // Register user using Email & Password Authentication
  //     await Get.find<AuthenticationRepository>().registerWithEmailAndPassword(email.text.trim(), password.text.trim());

  //     // Assign Admin Role in Authentication
  //     await Get.find<AuthenticationRepository>().assignAdminRoleInAuthentication(email.text.trim());

  //     // Create admin record in the Firestore
  //     final userRepository = Get.find<UserRepository>();
  //     final user = UserModel(
  //       id: Get.find<AuthenticationRepository>().authUser!.uid,
  //       firstName: 'Super',
  //       lastName: 'Admin',
  //       email: email.text.trim(),
  //       role: AppRole.superAdmin,
  //       isEmailVerified: true,
  //       isProfileActive: true,
  //       orderCount: 0,
  //       points: 0,
  //       verificationStatus: VerificationStatus.approved,
  //       createdAt: DateTime.now(),
  //       updatedAt: DateTime.now(),
  //     );
  //     await userRepository.addItem(user);

  //     // Create settings record in the Firestore
  //     final settingsRepository = Get.put(SettingsRepository());
  //     await settingsRepository.registerSettings(SettingsModel(
  //       appLogo: '',
  //       appName: 'T-Store',
  //       taxRate: 0,
  //       shippingCost: 0,
  //       freeShippingThreshold: 0,
  //       pointsPerPurchase: 0,
  //       pointsPerRating: 0,
  //       pointsPerReview: 0,
  //       pointsToDollarConversion: 0,
  //     ));

  //     await RoleController.instance.addDefaultRolesAndPermissions();

  //     // Redirect
  //     Get.find<AuthenticationRepository>().screenRedirect();
  //   } catch (e) {
  //     TFullScreenLoader.stopLoading();
  //     TNotificationOverlay.error(context: Get.context!, title: e.toString());
  //   }
  // }
}
