import 'package:cwt_ecommerce_admin_panel/data/repositories/address/address_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/price_categories/price_category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/company_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/credit_limit_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/customer_product_rules_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/user_settings_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/erp_management/models/price_category_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/customer_product_rule_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_company_setting_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_credit_limit_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_settings_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/routes.dart';
import '../../erp_management/controllers/app_scope_controller.dart';
import '../../../utils/constants/text_strings.dart';
import '../../product_management/models/order_model.dart';
import '../models/user_model.dart';
import 'customer_card_access.dart';

import 'package:t_utils/t_utils.dart';

class CustomerDetailController extends GetxController {
  static CustomerDetailController get instance => Get.find();

  final UserRepository customerRepository = Get.find<UserRepository>();
  final AddressRepository addressRepository = Get.find<AddressRepository>();
  final UserSettingsRepository customerSettingsRepository = Get.find<UserSettingsRepository>();
  final PriceCategoryRepository priceCategoryRepository = Get.find<PriceCategoryRepository>();
  final CreditLimitRepository creditLimitRepository = Get.find<CreditLimitRepository>();
  final CompanySettingsRepository companySettingsRepository = Get.find<CompanySettingsRepository>();
  final CustomerProductRulesRepository productRulesRepository =
      Get.find<CustomerProductRulesRepository>();

  RxBool ordersLoading = true.obs;
  RxBool addressesLoading = true.obs;
  RxBool settingsLoading = true.obs;

  /// Faz 10 — müşterinin **her şirketteki** fiyat listesi ataması.
  /// Ataması olmayan şirket de listede gelir (kategori alanları null).
  RxBool priceCategoriesLoading = true.obs;
  RxList<UserPriceCategoryAssignment> priceCategoryAssignments =
      <UserPriceCategoryAssignment>[].obs;

  /// Şirket kimliği → o şirketin müşteriye sunulabilir (görünür) kategorileri.
  RxMap<String, List<PriceCategoryModel>> priceCategoryOptions =
      <String, List<PriceCategoryModel>>{}.obs;

  /// Faz 28 — müşterinin **her şirketteki** kredisi. Kapsam dışı şirket
  /// API'den hiç gelmez (fiyat listesinden farkı: limit sızmamalı).
  RxBool creditLimitsLoading = true.obs;
  RxList<UserCreditLimit> creditLimits = <UserCreditLimit>[].obs;

  /// Müşterinin **her şirketteki** ayarları: stoksuz sipariş yetkisi, özel
  /// indirim oranı, minimum sipariş tutarı. Kredi limitleriyle aynı kural —
  /// kapsam dışı şirket API'den hiç gelmez.
  RxBool companySettingsLoading = true.obs;
  RxList<UserCompanySetting> companySettings = <UserCompanySetting>[].obs;

  /// FAZ 43 (K35.11) — müşterinin 1C sözleşmesindeki fiyat tipi, şirket başına
  /// **öneri**. Kapsam dışı şirket API'den hiç gelmez.
  RxBool priceSuggestionsLoading = true.obs;
  RxList<UserPriceSuggestion> priceSuggestions = <UserPriceSuggestion>[].obs;
  RxString priceSuggestionsError = ''.obs;

  /// Öneri işlemi süren şirket (o şirketin düğmeleri kilitlenir).
  RxString suggestionBusySourceId = ''.obs;

  /// FAZ 43 — müşteri × ürün kurallarının şirket başına bloğu; kart yalnız
  /// özetini (sayılar, kanal, katalog modu) gösterir, düzenleme ayrı sayfada.
  RxBool productRulesLoading = true.obs;
  RxList<CustomerProductRuleCompany> productRuleBlocks = <CustomerProductRuleCompany>[].obs;
  RxString productRulesError = ''.obs;
  RxInt sortColumnIndex = 1.obs;
  RxBool sortAscending = true.obs;
  RxList<bool> selectedRows = <bool>[].obs;

  final isLoading = false.obs;
  final customerId = ''.obs;
  Rx<UserModel> customer = UserModel.empty().obs;
  Rx<UserSettingsModel> customerSettings = UserSettingsModel.empty().obs;


  final searchTextController = TextEditingController();
  RxList<OrderModel> allCustomerOrders = <OrderModel>[].obs;
  RxList<OrderModel> filteredCustomerOrders = <OrderModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    
    if (Get.arguments is UserModel) {
      customer.value = Get.arguments;
    }
    customerId.value = Get.parameters['id'] ?? '';

    init();
  }

  /// Init Data
  Future<void> init() async {
    try {
      if (customer.value.id.isEmpty) {
        if(customerId.value.isEmpty) {
          await Get.offNamed(TRoutes.customers);
          return;
        }

        isLoading.value = true;
        final fetchedUser = await customerRepository.getSingleItem(customerId.value);
        customer.value = fetchedUser;
      }
      await getCustomerOrders();
      await getCustomerAddresses();
      await getCustomerSettings();
      await getPriceCategoryAssignments();
      await getCreditLimits();
      await getCompanySettings();
      // FAZ 43 — hata olursa kart yine çizilir; satır "okunamadı" der.
      await getPriceSuggestions();
      await getProductRuleSummary();

    } catch (e, stackTrace) {
      print("❌ GENEL INIT HATASI: $e");
      print("📍 GENEL Stack Trace: $stackTrace");
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: 'Unable to fetch customer details. Try again.');
    } finally {
      isLoading.value = false;
    }
  }

  /// -- Load customer orders
  Future<void> getCustomerOrders() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) {
      return; 
    }

    try {
      // Show loader while loading categories
      ordersLoading.value = true;

      // Fetch customer orders & addresses
      final orders = await customerRepository.fetchUserOrders(effectiveId);

      // Update the categories list
      allCustomerOrders.assignAll(orders);

      // Filter featured categories
      filteredCustomerOrders.assignAll(orders);

      customer.value.orders = orders;

      // Add all rows as false [Not Selected] & Toggle when required
      selectedRows.assignAll(List.generate(orders.length, (index) => false));
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      ordersLoading.value = false;
    }
  }

  /// -- Load customer orders
  Future<void> getCustomerAddresses() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) {
      return; 
    }
    
    try {
      // Show loader while loading categories
      addressesLoading.value = true;

      // Fetch customer orders & addresses
      final addresses = await addressRepository.fetchUserAddresses(effectiveId);

      print("📍 Fetched Addresses: ${addresses.length}");

      customer.value.addresses = addresses;

    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      addressesLoading.value = false;
    }
  }

  /// -- Load customer orders
  Future<void> getCustomerSettings() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) {
      return; 
    }
    
    try {
      // Show loader while loading categories
      settingsLoading.value = true;

      // Fetch customer orders & addresses
      final settings = await customerSettingsRepository.getUserSettings(effectiveId);

      customerSettings.value = settings ?? UserSettingsModel.empty();

    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      settingsLoading.value = false;
    }
  }

  /// -- Faz 10: müşterinin her şirketteki fiyat listesi ataması
  ///
  /// Şirket başına ayrı satır gelir; ataması olmayan şirket **"atanmadı"**
  /// olarak görünür. Seçenekler o şirketin görünür kategorileridir.
  Future<void> getPriceCategoryAssignments() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) {
      return;
    }

    try {
      priceCategoriesLoading.value = true;

      final assignments = await priceCategoryRepository.getUserAssignments(effectiveId);
      priceCategoryAssignments.assignAll(assignments);

      final options = <String, List<PriceCategoryModel>>{};
      for (final assignment in assignments) {
        try {
          final visible = await priceCategoryRepository.getByErpSource(
            assignment.erpSourceId,
            onlyVisible: true,
          );

          // Müşteriye atanmış kategori görünürlükten çıkarılmışsa seçenekler
          // arasında kalmalı, yoksa açılır listenin değeri listede bulunmaz.
          if (assignment.isAssigned &&
              !visible.any((c) => c.id == assignment.priceCategoryId)) {
            final all = await priceCategoryRepository.getByErpSource(
              assignment.erpSourceId,
              includeInactive: true,
            );
            final current = all.firstWhereOrNull((c) => c.id == assignment.priceCategoryId);
            if (current != null) visible.add(current);
          }

          options[assignment.erpSourceId] = visible;
        } catch (e) {
          // Bir şirketin listesi okunamazsa diğerleri çalışmaya devam etsin.
          options[assignment.erpSourceId] = <PriceCategoryModel>[];
        }
      }

      priceCategoryOptions.assignAll(options);
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      priceCategoriesLoading.value = false;
    }
  }

  /// Bu şirketin fiyat listesi **bu admin tarafından** düzenlenebilir mi?
  ///
  /// Faz 20: `PUT /api/users/{id}/price-categories` kapsam dışı bir şirket
  /// satırı görürse isteğin **tamamını** 404 ile reddediyor. Bu yüzden
  /// kapsam dışı satırlar hem düzenlemeye kapalı hem de gövdeye **hiç
  /// konulmuyor** — yoksa admin kendi satırını da kaydedemezdi.
  bool canEditPriceCategory(String erpSourceId) {
    final scope = AppScopeController.instance;
    if (scope.isSuperAdmin) return true;
    return scope.sources.any((s) => s.id == erpSourceId);
  }

  /// En az bir düzenlenebilir satır var mı — yoksa "düzenle" düğmesi kapalı.
  bool get hasEditablePriceCategory =>
      priceCategoryAssignments.any((a) => canEditPriceCategory(a.erpSourceId));

  /// Atamaları **topluca** kaydeder (`PUT /api/users/{id}/price-categories`).
  ///
  /// Haritada değeri null/boş olan şirketin ataması **silinir** — "atanmadı"
  /// seçeneği budur. Listede olmayan şirkete dokunulmaz.
  Future<void> savePriceCategoryAssignments(Map<String, String?> selections,
      {bool sessiz = false}) async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty || selections.isEmpty) {
      return;
    }

    // Kapsam dışı şirketleri gövdeden düşür (yukarıdaki gerekçe).
    final scoped = Map<String, String?>.fromEntries(
      selections.entries.where((e) => canEditPriceCategory(e.key)),
    );
    if (scoped.isEmpty) return;

    try {
      priceCategoriesLoading.value = true;

      final saved = await priceCategoryRepository.saveUserAssignments(
        effectiveId,
        scoped.entries
            .map((e) => UserPriceCategoryItem(erpSourceId: e.key, priceCategoryId: e.value))
            .toList(),
      );

      priceCategoryAssignments.assignAll(saved);

      if (!sessiz) {
        TLoaders.successSnackBar(
          title: TTexts.success.tr,
          message: TTexts.priceCategoryAssignmentsSaved.tr,
        );
      }
    } catch (e) {
      // Birleşik kayıtta hata YUKARI çıkar: saveCompanyMatrix üç bölümün
      // hatasını toplayıp TEK mesajda gösteriyor.
      if (sessiz) rethrow;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      priceCategoriesLoading.value = false;
    }
  }

  /// -- Faz 28: müşterinin her şirketteki kredi limiti
  ///
  /// `GET /api/users/{id}/credit-limits` yalnız **kapsamdaki** şirketleri
  /// döndürüyor; kredisi olmayan şirket de listede gelir (`hasRow == false`).
  Future<void> getCreditLimits() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) return;

    try {
      creditLimitsLoading.value = true;
      final limits = await creditLimitRepository.getUserLimits(effectiveId);
      creditLimits.assignAll(limits);
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      creditLimitsLoading.value = false;
    }
  }

  /// Bu şirketin kredisi **bu admin tarafından** düzenlenebilir mi?
  ///
  /// Faz 28: `PUT /api/users/{id}/credit-limits` kapsam dışı bir şirket satırı
  /// görürse isteğin **tamamını** 404 ile reddediyor — fiyat listesi ucuyla
  /// aynı kural. Bu yüzden kapsam dışı satır gövdeye **hiç konulmuyor**.
  bool canEditCreditLimit(String erpSourceId) {
    final scope = AppScopeController.instance;
    if (scope.isSuperAdmin) return true;
    return scope.sources.any((s) => s.id == erpSourceId);
  }

  /// En az bir düzenlenebilir satır var mı — yoksa "düzenle" düğmesi kapalı.
  bool get hasEditableCreditLimit =>
      creditLimits.any((l) => canEditCreditLimit(l.erpSourceId));

  /// Limitleri **topluca** kaydeder (`PUT /api/users/{id}/credit-limits`).
  ///
  /// `remove: true` gönderilen şirketin satırı silinir → o şirkette kredi
  /// kalmaz. Listede olmayan şirkete dokunulmaz.
  Future<void> saveCreditLimits(List<UserCreditLimitItem> items,
      {bool sessiz = false}) async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty || items.isEmpty) return;

    // Kapsam dışı şirketleri gövdeden düşür (yukarıdaki gerekçe).
    final scoped = items.where((i) => canEditCreditLimit(i.erpSourceId)).toList();
    if (scoped.isEmpty) return;

    try {
      creditLimitsLoading.value = true;

      final saved = await creditLimitRepository.saveUserLimits(effectiveId, scoped);
      creditLimits.assignAll(saved);

      if (!sessiz) {
        TLoaders.successSnackBar(
          title: TTexts.success.tr,
          message: TTexts.creditLimitsSaved.tr,
        );
      }
    } catch (e) {
      if (sessiz) rethrow;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      creditLimitsLoading.value = false;
    }
  }

  /// -- Müşterinin her şirketteki ayarları (stoksuz sipariş / minimum tutar)
  ///
  /// `GET /api/users/{id}/company-settings` yalnız **kapsamdaki** şirketleri
  /// döndürüyor; satırı olmayan şirket de listede gelir (`hasRow == false`).
  Future<void> getCompanySettings() async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty) return;

    try {
      companySettingsLoading.value = true;
      final rows = await companySettingsRepository.getCompanySettings(effectiveId);
      companySettings.assignAll(rows);
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      companySettingsLoading.value = false;
    }
  }

  /// Bu şirketin ayarları **bu admin tarafından** düzenlenebilir mi?
  ///
  /// `PUT /api/users/{id}/company-settings` kapsam dışı bir şirket satırı
  /// görürse isteğin **tamamını** 404 ile reddediyor — kredi ucuyla aynı kural.
  /// Bu yüzden kapsam dışı satır gövdeye **hiç konulmuyor**.
  bool canEditCompanySetting(String erpSourceId) {
    final scope = AppScopeController.instance;
    if (scope.isSuperAdmin) return true;
    return scope.sources.any((s) => s.id == erpSourceId);
  }

  /// En az bir düzenlenebilir satır var mı — yoksa "düzenle" düğmesi kapalı.
  bool get hasEditableCompanySetting =>
      companySettings.any((s) => canEditCompanySetting(s.erpSourceId));

  /// Ayarları **topluca** kaydeder (`PUT /api/users/{id}/company-settings`).
  ///
  /// `remove: true` gönderilen şirketin satırı silinir → o şirkette stoksuz
  /// sipariş kapanır, minimum tutar kalkar. Listede olmayan şirkete dokunulmaz.
  Future<void> saveCompanySettings(List<UserCompanySettingItem> items,
      {bool sessiz = false}) async {
    String effectiveId = customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

    if (effectiveId.isEmpty || items.isEmpty) return;

    // Kapsam dışı şirketleri gövdeden düşür (yukarıdaki gerekçe).
    final scoped = items.where((i) => canEditCompanySetting(i.erpSourceId)).toList();
    if (scoped.isEmpty) return;

    try {
      companySettingsLoading.value = true;

      final saved = await companySettingsRepository.saveCompanySettings(effectiveId, scoped);
      companySettings.assignAll(saved);

      if (!sessiz) {
        TLoaders.successSnackBar(
          title: TTexts.success.tr,
          message: TTexts.companySettingsSaved.tr,
        );
      }
    } catch (e) {
      if (sessiz) rethrow;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      companySettingsLoading.value = false;
    }
  }

  // ── Birleşik "Ayarlar / şirket" kartının yardımcıları ────────────────
  //
  // Üç ayrı kart (fiyat listesi · kredi · stoksuz sipariş+minimum) tek karta
  // katlandı; kart bir şirket satırını çizerken üç kaynağa birden bakıyor.
  // Üç uç da AYNI kapsamı döndürüyor, ama biri gecikirse/eksik dönerse kart
  // çökmemeli — bu yüzden hepsi null dönebilir.

  /// Şirketin kredi satırı; kapsam dışıysa ya da henüz yüklenmediyse null.
  UserCreditLimit? creditFor(String erpSourceId) =>
      creditLimits.firstWhereOrNull((l) => l.erpSourceId == erpSourceId);

  /// Şirketin fiyat listesi ataması; yoksa null.
  UserPriceCategoryAssignment? assignmentFor(String erpSourceId) =>
      priceCategoryAssignments.firstWhereOrNull((a) => a.erpSourceId == erpSourceId);

  /// Şirkette atanmış fiyat listesinin gösterim metni; atama yoksa null.
  String? priceCategoryLabelFor(String erpSourceId) {
    final a = assignmentFor(erpSourceId);
    if (a == null || !a.isAssigned) return null;
    final ad = a.displayName ?? a.code;
    if (ad == null) return null;
    return a.code != null && a.code != ad ? '$ad  ·  ${a.code}' : ad;
  }

  /// Birleşik kartın kaydetmesi: **yalnız değişen bölümler** yollanır.
  ///
  /// Hepsini her seferinde göndermek zararsız görünür ama değildir — fiyat
  /// listesi ucu yazdığı satıra `assigned_by = 'manual'` damgası vuruyor, yani
  /// dokunulmamış bir `'default'` ataması sessizce "elle seçilmiş"e dönerdi.
  ///
  /// Üç uca ayrı ayrı gidiliyor (her biri kendi tablosunun sahibi); biri
  /// düşerse ötekiler yine de kaydedilir ve hata kullanıcıya gösterilir.
  Future<void> saveCompanyMatrix({
    required Map<String, String?> priceSelections,
    required List<UserCreditLimitItem> creditItems,
    required List<UserCompanySettingItem> settingItems,
  }) async {
    if (priceSelections.isEmpty && creditItems.isEmpty && settingItems.isEmpty) {
      return;
    }

    final hatalar = <String>[];

    if (priceSelections.isNotEmpty) {
      try {
        await savePriceCategoryAssignments(priceSelections, sessiz: true);
      } catch (e) {
        hatalar.add(e.toString());
      }
    }
    if (creditItems.isNotEmpty) {
      try {
        await saveCreditLimits(creditItems, sessiz: true);
      } catch (e) {
        hatalar.add(e.toString());
      }
    }
    if (settingItems.isNotEmpty) {
      try {
        await saveCompanySettings(settingItems, sessiz: true);
      } catch (e) {
        hatalar.add(e.toString());
      }
    }

    if (hatalar.isEmpty) {
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.companySettingsSaved.tr,
      );
    } else {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: hatalar.join('\n'));
    }
  }

  // ── FAZ 43: fiyat listesi önerisi (K35.11) ───────────────────────────
  //
  // "Uygula" = mevcut `PUT price-categories`, YALNIZ o şirket (yalnız değişen
  // bölüm — `assigned_by` damgası); sunucu atanan liste bekleyen öneriyle
  // aynıysa öneriyi kendiliğinden `applied` yapar. "Yok say" ve "1C'den
  // yenile" kendi dar uçları. Hiçbiri 1C'ye yazmaz.

  String get _effectiveId => customer.value.id.isNotEmpty ? customer.value.id : customerId.value;

  /// Şirketin önerisi; kapsam dışıysa ya da okunamadıysa null.
  UserPriceSuggestion? suggestionFor(String erpSourceId) =>
      priceSuggestions.firstWhereOrNull((s) => s.erpSourceId == erpSourceId);

  Future<void> getPriceSuggestions() async {
    if (_effectiveId.isEmpty) return;
    try {
      priceSuggestionsLoading.value = true;
      priceSuggestionsError.value = '';
      priceSuggestions.assignAll(await productRulesRepository.getPriceSuggestions(_effectiveId));
    } catch (e) {
      // Sessiz: uç yoksa (FAZ 42 API'si yayında değilse) kartın geri kalanı
      // çalışmaya devam etsin; satır sebebi gösterir.
      priceSuggestionsError.value = e.toString();
    } finally {
      priceSuggestionsLoading.value = false;
    }
  }

  /// Öneriyi uygular: önerilen liste bu şirkette `manual` atanır.
  Future<void> applyPriceSuggestion(UserPriceSuggestion suggestion) async {
    if (!suggestion.canApply || !CustomerCardAccess.canEdit(suggestion.erpSourceId)) return;
    if (suggestionBusySourceId.value.isNotEmpty) return;

    try {
      suggestionBusySourceId.value = suggestion.erpSourceId;
      await savePriceCategoryAssignments(
        {suggestion.erpSourceId: suggestion.priceCategoryId},
        sessiz: true,
      );
      // Seçenekler de tazelensin: önerilen liste müşteriye sunulanlardan
      // değilse açılır listede ancak böyle görünür.
      await getPriceCategoryAssignments();
      await getPriceSuggestions();
      await getProductRuleSummary();
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.priceSuggestionApplied.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      suggestionBusySourceId.value = '';
    }
  }

  /// Öneriyi "yok say" (`dismissed`). Atamaya dokunmaz.
  Future<void> dismissPriceSuggestion(UserPriceSuggestion suggestion) async {
    if (!suggestion.isPending || !CustomerCardAccess.canEdit(suggestion.erpSourceId)) return;
    if (suggestionBusySourceId.value.isNotEmpty) return;

    try {
      suggestionBusySourceId.value = suggestion.erpSourceId;
      priceSuggestions.assignAll(await productRulesRepository.dismissPriceSuggestion(
          _effectiveId, suggestion.erpSourceCode));
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.priceSuggestionDismissed.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      suggestionBusySourceId.value = '';
    }
  }

  /// Müşterinin IIN/BIN'iyle 1C'deki sözleşme fiyat tipini yeniden okur
  /// (**okuma** script'i — 1C'ye yazmaz, atama yapmaz). Tek şirket.
  Future<void> refreshPriceSuggestion(String erpSourceId, String erpSourceCode) async {
    if (!CustomerCardAccess.canEdit(erpSourceId)) return;
    if (suggestionBusySourceId.value.isNotEmpty) return;

    try {
      suggestionBusySourceId.value = erpSourceId;
      final result = await productRulesRepository.refreshPriceSuggestions(
        _effectiveId,
        erpSource: erpSourceCode,
      );
      priceSuggestions.assignAll(result.suggestions);
      priceSuggestionsError.value = '';

      final row = result.refreshed.firstWhereOrNull((r) => r.erpSourceId == erpSourceId) ??
          result.refreshed.firstOrNull;
      final outcome = row?.outcome ?? '';
      final text = refreshOutcomeText(outcome);
      if (outcome == 'created' || outcome == 'changed' || outcome == 'unchanged') {
        TLoaders.successSnackBar(title: TTexts.priceSuggestionRefreshed.tr, message: text);
      } else {
        TLoaders.warningSnackBar(title: TTexts.priceSuggestionRefreshed.tr, message: text);
      }
    } on PriceSuggestionIinMissing {
      TLoaders.warningSnackBar(
        title: TTexts.ohSnap.tr,
        message: TTexts.priceSuggestionIinMissing.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      suggestionBusySourceId.value = '';
    }
  }

  /// Yenileme sonucunun panel dilindeki karşılığı (sunucunun cümlesi Türkçe).
  static String refreshOutcomeText(String outcome) {
    switch (outcome) {
      case 'created':
        return TTexts.priceSuggestionOutcomeCreated.tr;
      case 'changed':
        return TTexts.priceSuggestionOutcomeChanged.tr;
      case 'unchanged':
        return TTexts.priceSuggestionOutcomeUnchanged.tr;
      case 'no_price_type':
        return TTexts.priceSuggestionOutcomeNoPriceType.tr;
      default:
        return TTexts.priceSuggestionOutcomeNotFound.tr;
    }
  }

  // ── FAZ 43: müşteri × ürün kuralları (özel ürünler) ───────────────────

  /// Şirketin kural bloğu; kapsam dışıysa ya da okunamadıysa null.
  CustomerProductRuleCompany? ruleBlockFor(String erpSourceId) =>
      productRuleBlocks.firstWhereOrNull((b) => b.erpSourceId == erpSourceId);

  Future<void> getProductRuleSummary() async {
    if (_effectiveId.isEmpty) return;
    try {
      productRulesLoading.value = true;
      productRulesError.value = '';
      productRuleBlocks.assignAll(await productRulesRepository.getRules(_effectiveId));
    } catch (e) {
      // Sessiz (öneriyle aynı gerekçe).
      productRulesError.value = e.toString();
    } finally {
      productRulesLoading.value = false;
    }
  }

  /// "Özel ürünler" sayfasını o şirketle açar; dönünce özet tazelenir.
  Future<void> openProductRules(String erpSourceCode) async {
    if (_effectiveId.isEmpty) return;
    await Get.toNamed(
      TRoutes.customerProductRules,
      arguments: customer.value,
      parameters: {'id': _effectiveId, 'erpSource': erpSourceCode},
    );
    await getProductRuleSummary();
  }

  /// Update Customer Settings
  Future<void> updateCustomerSettings() async {
    try {
      // Start loader
      settingsLoading.value = true;

      // Update the customer settings using the repository
      final success = await customerSettingsRepository.updateUserSettings(
        customer.value.id,
        customerSettings.value.toUpdateDto(),
      );

      if (success) {
        // Başarılı güncelleme sonrası yeniden fetch et
        await getCustomerSettings();
        TLoaders.successSnackBar(
          title: 'Success',
          message: 'Customer settings updated successfully',
        );
      } else {
        TLoaders.warningSnackBar(
          title: TTexts.error.tr,
          message: 'Failed to update customer settings',
        );
      }
    } catch (e) {
      // Error handling
      TLoaders.warningSnackBar(title: TTexts.error.tr, message: e.toString());
    } finally {
      // Stop loader
      settingsLoading.value = false;
    }
  }

  /// -- Search Query Filter
  void searchQuery(String query) {
    filteredCustomerOrders.assignAll(
      // Tabloda görünen sipariş numarasıyla da aranır (ID ile arama da sürüyor).
      allCustomerOrders.where((customer) =>
          customer.orderId.toLowerCase().contains(query.toLowerCase()) ||
          customer.orderNumber.toLowerCase().contains(query.toLowerCase()) ||
          customer.createdAt.toString().contains(query.toLowerCase())),
    );

    // Notify listeners about the change
    update();
  }

  /// Sorting related code
  void sortById(int sortColumnIndex, bool ascending) {
    sortAscending.value = ascending;
    filteredCustomerOrders.sort((a, b) {
      // Tabloda görünen numaraya göre (displayNumber: sipariş no, yoksa ID).
      if (ascending) {
        return a.displayNumber.toLowerCase().compareTo(b.displayNumber.toLowerCase());
      } else {
        return b.displayNumber.toLowerCase().compareTo(a.displayNumber.toLowerCase());
      }
    });
    this.sortColumnIndex.value = sortColumnIndex;

    update();
  }
}
