import 'package:cwt_ecommerce_admin_panel/features/admin_managment/screens/admin/create/create_admin.dart';
import 'package:cwt_ecommerce_admin_panel/features/admin_managment/screens/admin/view/admin.dart';
import 'package:cwt_ecommerce_admin_panel/features/admin_managment/screens/admin_erp_sources/admin_erp_sources.dart';
import 'package:cwt_ecommerce_admin_panel/features/media/controllers/media_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/controllers/customer_detail_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/order/order_detail_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/product/edit_product_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/product/product_images_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/product/sales_unit_suggestions_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/bulk_sale/bulk_sale_detail_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/variant_group/variant_group_detail_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/role_management/screens/roles_and_permissions/view/role.dart';
import 'package:get/get.dart';

import '../features/authentication/screens/forget_password/forget_password.dart';
import '../features/authentication/screens/login/login.dart';
import '../features/chat/screens/all_chats/all _chats.dart';
import '../features/chat/screens/chat_details/chat_detail.dart';
import '../features/dashboard/screens/dashboard.dart';
import '../features/erp_management/controllers/erp_source_controller.dart';
import '../features/erp_management/controllers/price_category_controller.dart';
import '../features/erp_management/screens/erp_sources/erp_sources.dart';
import '../features/erp_management/screens/price_categories/price_categories.dart';
import '../features/data_management/screens/attribute/create/create_attribute.dart';
import '../features/data_management/screens/attribute/edit/edit_attribute.dart';
import '../features/data_management/screens/attribute/view/attributes.dart';
import '../features/data_management/screens/brand/create/create_brand.dart';
import '../features/data_management/screens/brand/edit/edit_brand.dart';
import '../features/data_management/screens/brand/view/brands.dart';
import '../features/data_management/screens/category/create/create_category.dart';
import '../features/data_management/screens/category/edit/edit_category.dart';
import '../features/data_management/screens/category/edit_subcategory/edit_subcategory.dart';
import '../features/data_management/screens/category/products/category_products.dart';
import '../features/data_management/controllers/category/category_products_controller.dart';
import '../features/data_management/screens/category/view/categories.dart';
import '../features/data_management/screens/category/view_subcategories/sub_categories.dart';
import '../features/data_management/screens/unit/create/create_unit.dart';
import '../features/data_management/screens/unit/edit/edit_attribute.dart';
import '../features/data_management/screens/unit/view/units.dart';
import '../features/media/screens/media/media.dart';
import '../features/personalization/screens/customers/create/create_customer.dart';
import '../features/personalization/screens/customers/details/customer.dart';
import '../features/personalization/screens/customers/product_rules/customer_product_rules.dart';
import '../features/personalization/controllers/customer_product_rules_controller.dart';
import '../features/personalization/screens/customers/view/customers.dart';
import '../features/personalization/screens/profile/profile.dart';
import '../features/personalization/screens/bank_details/create/create_bank_details.dart';
import '../features/personalization/screens/bank_details/edit/edit_bank_details.dart';
import '../features/personalization/screens/settings/settings.dart';
import '../features/product_management/screens/order/details/order_details.dart';
import '../features/product_management/screens/order/view/orders.dart';
import '../features/product_management/screens/product/create/create_product.dart';
import '../features/product_management/screens/product/edit/edit_product.dart';
import '../features/product_management/screens/product/view/products.dart';
import '../features/product_management/screens/review/create/create_review.dart';
import '../features/product_management/screens/sales_unit_suggestions/sales_unit_suggestions.dart';
import '../features/product_management/screens/bulk_sale/detail/bulk_sale_detail.dart';
import '../features/product_management/screens/bulk_sale/view/bulk_sales.dart';
import '../features/product_management/screens/variant_group/detail/variant_group_detail.dart';
import '../features/product_management/screens/variant_group/view/variant_groups.dart';
import '../features/product_management/screens/review/view/reviews.dart';
import '../features/promotion_management/screens/banner/create/create_banner.dart';
import '../features/promotion_management/screens/banner/edit/edit_banner.dart';
import '../features/promotion_management/screens/banner/view/banner.dart';
import '../features/promotion_management/screens/coupon/create/create_coupon.dart';
import '../features/promotion_management/screens/coupon/edit/edit_coupon.dart';
import '../features/promotion_management/screens/coupon/view/coupons.dart';
import '../features/promotion_management/screens/notification/create/create_notification.dart';
import '../features/promotion_management/screens/notification/view/notifications.dart';
import 'routes.dart';
import 'routes_middleware.dart';

class ProductImageManagementBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(MediaController(), permanent: true);
    Get.put(ProductImagesController());
  }
}

/// Forces a fresh [OrderDetailController] on every navigation so that its
/// `onInit()` re-reads the route arguments/parameters for the selected order.
/// Without this, GetX reuses the previously cached instance and the old
/// order's details persist when a different order is opened from the list.
class OrderDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<OrderDetailController>();
    Get.put(OrderDetailController());
  }
}

/// Forces a fresh [CustomerDetailController] on every navigation. See
/// [OrderDetailsBinding] for the rationale.
class CustomerDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<CustomerDetailController>();
    Get.put(CustomerDetailController());
  }
}

/// FAZ 43 — her açılışta taze [CustomerProductRulesController]: `id` ve
/// `erpSource` parametreleri yeniden okunsun (başka müşterinin satırları
/// kalmasın).
class CustomerProductRulesBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<CustomerProductRulesController>();
    Get.put(CustomerProductRulesController());
  }
}

/// Forces a fresh [EditProductController] on every navigation. See
/// [OrderDetailsBinding] for the rationale.
class EditProductBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<EditProductController>();
    Get.put(EditProductController());
  }
}

/// FAZ 37 — öneriler her açılışta sunucudan taze gelsin (başka ekranda
/// satış birimi girilmiş ürün artık önerilmemeli). See [OrderDetailsBinding].
class SalesUnitSuggestionsBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<SalesUnitSuggestionsController>();
    Get.put(SalesUnitSuggestionsController());
  }
}

/// Forces a fresh [VariantGroupDetailController] on every navigation so the
/// `parentProductId` route parameter is re-read. See [OrderDetailsBinding].
class VariantGroupDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<VariantGroupDetailController>();
    Get.put(VariantGroupDetailController());
  }
}

/// FAZ 49 — her açılışta taze [BulkSaleDetailController]: `id` parametresi
/// yeniden okunsun, önceki grubun ürünleri kalmasın.
class BulkSaleDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<BulkSaleDetailController>();
    Get.put(BulkSaleDetailController());
  }
}

/// Şirketler ekranı her açılışta tazelensin diye: fiyat listeleri ekranında
/// yapılan bir değişiklik (ad, görünürlük) buraya dönüldüğünde görünmeli.
/// See [OrderDetailsBinding].
class ErpSourcesBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<ErpSourceController>();
    Get.put(ErpSourceController());
  }
}

/// Şirketler ekranından "fiyat listeleri"ne geçilirken `erpSourceId`
/// parametresi yeniden okunsun diye denetleyici tazeleniyor.
/// See [OrderDetailsBinding].
class PriceCategoriesBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<PriceCategoryController>();
    Get.put(PriceCategoryController());
  }
}

/// Kategoriler tablosundan farklı bir kategoriyle gelindiğinde `id`
/// parametresi yeniden okunsun diye denetleyici tazeleniyor.
/// See [PriceCategoriesBinding].
class CategoryProductsBinding extends Bindings {
  @override
  void dependencies() {
    Get.delete<CategoryProductsController>();
    Get.put(CategoryProductsController());
  }
}

class TAppRoute {
  static final List<GetPage> pages = [
    GetPage(name: TRoutes.login, page: () => const LoginScreen()),
    GetPage(
        name: TRoutes.forgetPassword, page: () => const ForgetPasswordScreen()),

    GetPage(
        name: TRoutes.dashboard,
        page: () => const DashboardScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.media,
        page: () => const MediaScreen(),
        middlewares: [TRouteMiddleware()]),

    // Categories
    GetPage(
        name: TRoutes.categories,
        page: () => const CategoriesScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.subCategories,
        page: () => const SubCategoriesScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createCategory,
        page: () => const CreateCategoryScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editCategory,
        page: () => const EditCategoryScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editSubCategory,
        page: () => const EditSubCategoryScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.categoryProducts,
        page: () => const CategoryProductsScreen(),
        binding: CategoryProductsBinding(),
        middlewares: [TRouteMiddleware()]),

    // Brands
    GetPage(
        name: TRoutes.brands,
        page: () => const BrandsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createBrand,
        page: () => const CreateBrandScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editBrand,
        page: () => const EditBrandScreen(),
        middlewares: [TRouteMiddleware()]),

    // Attributes
    GetPage(
        name: TRoutes.attributes,
        page: () => const AttributesScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createAttribute,
        page: () => const CreateAttributeScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editAttribute,
        page: () => const EditAttributeScreen(),
        middlewares: [TRouteMiddleware()]),

    // Units
    GetPage(
        name: TRoutes.units,
        page: () => const UnitsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createUnit,
        page: () => const CreateUnitScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editUnit,
        page: () => const EditUnitScreen(),
        middlewares: [TRouteMiddleware()]),

    // Products
    GetPage(
        name: TRoutes.products,
        page: () => const ProductsScreen(),
        middlewares: [TRouteMiddleware()],
        binding: ProductImageManagementBinding()),
    GetPage(
        name: TRoutes.createProduct,
        page: () => const CreateProductScreen(),
        middlewares: [TRouteMiddleware()],
        binding: ProductImageManagementBinding()),
    GetPage(
        name: TRoutes.editProduct,
        page: () => const EditProductScreen(),
        middlewares: [TRouteMiddleware()],
        bindings: [ProductImageManagementBinding(), EditProductBinding()]),
    GetPage(
        name: TRoutes.salesUnitSuggestions,
        page: () => const SalesUnitSuggestionsScreen(),
        binding: SalesUnitSuggestionsBinding(),
        middlewares: [TRouteMiddleware()]),

    // Variant Groups
    GetPage(
        name: TRoutes.variantGroups,
        page: () => const VariantGroupsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.variantGroupDetails,
        page: () => const VariantGroupDetailScreen(),
        binding: VariantGroupDetailBinding(),
        middlewares: [TRouteMiddleware()]),

    // FAZ 49 — toplu satış
    GetPage(
        name: TRoutes.bulkSales,
        page: () => const BulkSalesScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.bulkSaleDetails,
        page: () => const BulkSaleDetailScreen(),
        binding: BulkSaleDetailBinding(),
        middlewares: [TRouteMiddleware()]),

    GetPage(
        name: TRoutes.reviews,
        page: () => const ReviewsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createReview,
        page: () => const CreateReviewScreen(),
        middlewares: [TRouteMiddleware()]),

    // Coupon
    GetPage(
        name: TRoutes.coupons,
        page: () => const CouponsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createCoupon,
        page: () => const CreateCouponScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editCoupon,
        page: () => const EditCouponScreen(),
        middlewares: [TRouteMiddleware()]),

    // Support
    GetPage(
        name: TRoutes.chats,
        page: () => const AllChatsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.chatDetails,
        page: () => const ChatDetail(),
        middlewares: [TRouteMiddleware()]),

    // Coupon
    // GetPage(name: TRoutes.campaigns, page: () => const CampaignsScreen(), middlewares: [TRouteMiddleware()]),
    // GetPage(name: TRoutes.createCampaign, page: () => const CreateCampaignScreen(), middlewares: [TRouteMiddleware()]),
    // GetPage(name: TRoutes.editCampaign, page: () => const EditCampaignScreen(), middlewares: [TRouteMiddleware()]),

    // Coupon
    GetPage(
        name: TRoutes.banners,
        page: () => const BannersScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createBanner,
        page: () => const CreateBannerScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editBanner,
        page: () => const EditBannerScreen(),
        middlewares: [TRouteMiddleware()]),

    // Notification
    GetPage(
        name: TRoutes.notifications,
        page: () => const NotificationsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createNotification,
        page: () => const CreateNotificationScreen(),
        middlewares: [TRouteMiddleware()]),

    // Customers
    GetPage(
        name: TRoutes.customers,
        page: () => const CustomersScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createCustomer,
        page: () => const CreateCustomerScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.customerDetails,
        page: () => const CustomerDetailScreen(),
        binding: CustomerDetailsBinding(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.customerProductRules,
        page: () => const CustomerProductRulesScreen(),
        binding: CustomerProductRulesBinding(),
        middlewares: [TRouteMiddleware()]),

    // Order
    GetPage(
        name: TRoutes.orders,
        page: () => const OrdersScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.orderDetails,
        page: () => const OrderDetailsScreen(),
        binding: OrderDetailsBinding(),
        middlewares: [TRouteMiddleware()]),

    // Role
    GetPage(
        name: TRoutes.roles,
        page: () => const RoleScreen(),
        middlewares: [TRouteMiddleware()]),

    // Admin
    GetPage(
        name: TRoutes.admin,
        page: () => const AdminScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.adminCreate,
        page: () => const CreateAdminScreen(),
        middlewares: [TRouteMiddleware()]),

    // Yönetici ↔ şirket ataması — Faz 23.
    // Uçlar superAdmin'e kilitli (Faz 18); `admin` adresi elle yazarsa ekran
    // açılır ama liste 403 ile boş kalır ve sebebi yazar.
    GetPage(
        name: TRoutes.adminErpSources,
        page: () => const AdminErpSourcesScreen(),
        middlewares: [TRouteMiddleware()]),

    // Şirketler (1C bağlantıları) ve fiyat listeleri — Faz 10
    GetPage(
        name: TRoutes.erpSources,
        page: () => const ErpSourcesScreen(),
        binding: ErpSourcesBinding(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.priceCategories,
        page: () => const PriceCategoriesScreen(),
        binding: PriceCategoriesBinding(),
        middlewares: [TRouteMiddleware()]),

    // Settings
    GetPage(
        name: TRoutes.settings,
        page: () => const SettingsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.createBankDetails,
        page: () => const CreateBankDetailsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.editBankDetails,
        page: () => const EditBankDetailsScreen(),
        middlewares: [TRouteMiddleware()]),
    GetPage(
        name: TRoutes.profile,
        page: () => const ProfileScreen(),
        middlewares: [TRouteMiddleware()]),
  ];
}
