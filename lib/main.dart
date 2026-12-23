import 'package:cwt_ecommerce_admin_panel/data/repositories/address/address_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/admin_users/admin_user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/admin_users/api_admin_user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/address/api_address_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/attributes/attributes_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/bank_details/api_bank_details_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/bank_details/bank_details_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/chat/api_chat_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/erp_sources/api_erp_source_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/erp_sources/erp_source_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/price_categories/api_price_category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/price_categories/price_category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/warehouses/api_warehouse_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/warehouses/warehouse_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/setting/api_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/setting/setting_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/notification/notifications_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/authentication/api_authentication_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/banners/banners_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/categories/api_category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/categories/category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/chat/chat_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/media/api_media_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/media/media_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/order/api_order_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/products/api_products_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/products/products_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/reviews/api_reviews_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/reviews/reviews_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/role_repositories/role_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/stats/order_stats_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_customer_registration_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/customer_registration_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_company_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_credit_limit_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_customer_product_rules_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/customer_product_rules_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/api_user_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/company_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/credit_limit_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/user_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/bulk_sales/api_bulk_sales_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/bulk_sales/bulk_sales_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/variant_groups/api_variant_groups_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/variant_groups/variant_groups_repository.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/repositories/attributes/api_attribute_repository.dart';
import 'data/repositories/authentication/authentication_repository.dart';
import 'data/repositories/banners/api_banner_repository.dart';
import 'data/repositories/notification/api_notification_repository.dart';
import 'data/repositories/order/order_repository.dart';
import 'data/repositories/role_repositories/api_role_repository.dart';
import 'data/repositories/stats/api_order_stats_repository.dart';
import 'utils/constants/colors.dart';

/// Entry point of Flutter App
Future<void> main() async {
  // Ensure that widgets are initialized
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    print('🔴 ERROR LOCATION: ${details.exception}');
    print('🔴 STACK TRACE:');
    print(details.stack);
    FlutterError.presentError(details);
  };

  // Initialize GetX Local Storage
  await GetStorage.init();

  // Remove # sign from url
  usePathUrlStrategy();

  // Initialize Colors and Sizes
  TAdminColors.override();
  TAdminSizes.override();

  
  // Faz 32 — oturum, ilk kare çizilmeden önce depodan geri kurulmalı.
  // Hesap değiştirme paneli baştan yüklüyor (jeton değişti, bellek temiz):
  // açılışta jeton/kullanıcı hazır olmazsa UserController profili boş
  // kimlikle çekmeye çalışır. Aynısı normal sayfa yenilemesi için de geçerli.
  final authenticationRepository = ApiAuthenticationRepository();
  Get.put<AuthenticationRepository>(authenticationRepository);
  await authenticationRepository.loadStoredAuth();

  // Repository injection
  Get.put<AttributeRepository>(ApiAttributeRepository());
  Get.put<NotificationRepository>(ApiNotificationRepository());
  Get.put<RoleRepository>(ApiRoleRepository());
  Get.put<BannerRepository>(ApiBannerRepository());
  Get.put<BankDetailsRepository>(ApiBankDetailsRepository());
  Get.put<ChatRepository>(ApiChatRepository());
  Get.put<CategoryRepository>(ApiCategoryRepository());
  Get.put<MediaRepository>(ApiMediaRepository());
  Get.put<OrderRepository>(ApiOrderRepository());
  Get.put<ProductRepository>(ApiProductRepository());
  Get.put<VariantGroupsRepository>(ApiVariantGroupsRepository());
  Get.put<BulkSalesRepository>(ApiBulkSalesRepository()); // FAZ 49
  Get.put<ReviewRepository>(ApiReviewsRepository());
  Get.put<OrderStatsRepository>(ApiOrderStatsRepository());
  Get.put<UserRepository>(ApiUserRepository());
  // Panelden hızlı müşteri kaydı: sicil sorgusu (`company/{iin}`) + `auth/register`.
  // Kayıt ekranının akışının aynısı, OTP adımı olmadan.
  Get.put<CustomerRegistrationRepository>(ApiCustomerRegistrationRepository());
  Get.put<UserSettingsRepository>(ApiUserSettingsRepository());
  // Faz 28 — müşterinin ŞİRKET BAŞINA kredisi. user_settings'in kredi
  // alanları öldü; kredi üçlüsü artık bu uçlardan yönetiliyor.
  Get.put<CreditLimitRepository>(ApiCreditLimitRepository());
  // Müşterinin ŞİRKET BAŞINA ayarları: stoksuz sipariş, özel indirim, minimum
  // sipariş tutarı. user_settings'in bu üç kolonu da öldü; sahibi bu uçlar.
  Get.put<CompanySettingsRepository>(ApiCompanySettingsRepository());
  // FAZ 43 — müşteri × ürün kuralları, kural Excel'i ve fiyat listesi önerisi
  // (Faz 42 uçları). Katalog modu yukarıdaki şirket ayarları ucunda.
  Get.put<CustomerProductRulesRepository>(ApiCustomerProductRulesRepository());
  Get.put<AddressRepository>(ApiAddressRepository());
  // Faz 23 — yönetici ↔ şirket ataması ekranı (uçlar superAdmin'e kilitli).
  Get.put<AdminUserRepository>(ApiAdminUserRepository());

  // Faz 10 — şirketler, fiyat listeleri ve genel ayar anahtarları.
  // SettingsRepository burada kaydediliyor ki ErpSourceController iki genel
  // anahtarı okuyabilsin; SettingsController zaten kendi Get.put'unu yapıyor.
  Get.put<ErpSourceRepository>(ApiErpSourceRepository());
  Get.put<PriceCategoryRepository>(ApiPriceCategoryRepository());
  Get.put<SettingsRepository>(ApiSettingsRepository());
  // FAZ 46 — 1C depoları: ürün listesinin depo süzgeci, Excel'in depo
  // süzgeci ve şirket kartındaki "site stoğu depoları" ayarı.
  Get.put<WarehouseRepository>(ApiWarehouseRepository());

  // Main App Starts here...
  runApp(const App());
}
