import 'package:cwt_ecommerce_admin_panel/features/personalization/controllers/settings_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/order/order_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/review/review_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
import 'package:get/get.dart';
import 'package:t_utils/utils/helpers/network_manager.dart';
import '../features/authentication/controllers/account_switch_controller.dart';
import '../features/dashboard/controllers/dashboard_controller.dart';
import '../features/erp_management/controllers/app_scope_controller.dart';
import '../features/personalization/controllers/user_controller.dart';
import '../localization/localization_helper.dart';


class GeneralBindings extends Bindings {
  @override
  void dependencies() {
    /// -- Core
    Get.lazyPut(() => NetworkManager(), fenix: true);
    Get.lazyPut(() => UserController(), fenix: true);
    // Faz 22 — oturumun şirket bağlamı. Şirkete duyarlı her ekran bunu okur.
    Get.lazyPut(() => AppScopeController(), fenix: true);
    // Faz 32 — bu cihazda saklı hesaplar ve aralarında hızlı geçiş.
    Get.lazyPut(() => AccountSwitchController(), fenix: true);
    Get.lazyPut(() => SettingsController(), fenix: true);
    Get.lazyPut(() => RoleController(), fenix: true);
    Get.lazyPut(() => ReviewController(), fenix: true);
    Get.lazyPut(() => OrderController(), fenix: true);
    Get.lazyPut(() => DashboardController(), fenix: true);
    Get.put(TLocalizationHelper());
  }
}
