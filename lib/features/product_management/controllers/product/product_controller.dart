import 'package:cwt_ecommerce_admin_panel/features/data_management/controllers/category/category_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' as TNotificationOverlay;
import 'package:get/get.dart';
// Dosyanın eski `TNotificationOverlay` öneki flutter_chat_ui'yi gösteriyor;
// FAZ 46'nın gerçek bildirimleri bu önekle.
import 'package:t_overlay_notification/t_overlay_notification.dart' as overlay;

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/products/products_repository.dart';
import '../../../../data/repositories/warehouses/warehouse_repository.dart';
import '../../../../utils/constants/enums.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import '../../../erp_management/models/warehouse_model.dart';
import '../../models/product_model.dart';
import '../../models/product_variation_model.dart';
import 'product_variations_controller.dart';

enum ProductTab { published, draft, all }

class ProductController extends TBaseTableController<ProductModel>
    with GetSingleTickerProviderStateMixin {
  static ProductController get instance => Get.find();

  final ProductRepository productRepository = Get.find<ProductRepository>();
  final ProductVariationController productVariationController =
      Get.put(ProductVariationController());

  late TabController tabController;

  RxList<bool> newArrivaltoggleSwitchLoaders = <bool>[].obs;

  var page = 2.obs;

  RxInt displayedCount = 10.obs; // initially show 10 products
  final int loadMoreLimit = 10; // how many to show on each "Load More"

  /// Common method for fetching data.
  @override
  Future<void> fetchData() async {
    try {
      isLoading.value = true; // Set loading state to true

      // Fetch paginated items for the current page
      List<ProductModel> fetchedItems = await fetchItems();
      if (fetchedItems.isEmpty) {
        allItemsFetched.value = true;
      } else {
        if (fetchedItems.length < limit.value) {
          allItemsFetched.value = true;
        } else {
          allItemsFetched.value = false;
        }
        // Append the fetched items to the existing list
        allItems.addAll(fetchedItems);
        filteredItems.assignAll(allItems);
        selectedRows
            .assignAll(List.generate(allItems.length, (index) => false));
        statusToggleSwitchLoaders
            .assignAll(List.generate(allItems.length, (index) => false));
        newArrivaltoggleSwitchLoaders
            .assignAll(List.generate(allItems.length, (index) => false));
        featuredToggleSwitchLoaders
            .assignAll(List.generate(allItems.length, (index) => false));
      }
    } catch (e) {
      allItemsFetched.value = false;
      print('Error fetching data: $e');
      TNotificationOverlay.error;
    } finally {
      isLoading.value = false;
    }
  }

  // Filter state
  final filterMinStock = Rxn<int>();
  final filterMaxStock = Rxn<int>();
  final filterFeatured = Rxn<bool>();
  final filterNewArrival = Rxn<bool>();
  final filterActive = Rxn<bool>();
  final filterMinPrice = Rxn<double>();
  final filterMaxPrice = Rxn<double>();
  final filterMinImages = Rxn<int>();
  final filterMaxImages = Rxn<int>();

  // RxBool get hasActiveFilters => (filterMinStock.value != null ||
  //         filterMaxStock.value != null ||
  //         filterFeatured.value != null ||
  //         filterNewArrival.value != null ||
  //         filterActive.value != null ||
  //         filterMinPrice.value != null ||
  //         filterMaxPrice.value != null ||
  //         filterMinImages.value != null ||
  //         filterMaxImages.value != null)
  //     .obs;

  bool get hasActiveFilters =>
      filterWarehouseGuids.value.isNotEmpty ||
      filterMinStock.value != null ||
      filterMaxStock.value != null ||
      filterFeatured.value != null ||
      filterNewArrival.value != null ||
      filterActive.value != null ||
      filterMinPrice.value != null ||
      filterMaxPrice.value != null ||
      filterMinImages.value != null ||
      filterMaxImages.value != null;

  void clearFilters() {
    _clearWarehouseFilter();
    filterMinStock.value = null;
    filterMaxStock.value = null;
    filterFeatured.value = null;
    filterNewArrival.value = null;
    filterActive.value = null;
    filterMinPrice.value = null;
    filterMaxPrice.value = null;
    filterMinImages.value = null;
    filterMaxImages.value = null;
  }

  List<ProductModel> applyFilters(List<ProductModel> items) {
    // FAZ 46 — depo süzgeci: seçili depolardan birinde stoğu olan ürünler
    // (kimlikler sunucudan, K46.2). Kapanış dışında okunuyor ki liste boşken
    // de Obx bu değere abone olsun.
    final warehouseIds = warehouseProductIds.value;

    return items.where((item) {
      if (warehouseIds != null &&
          !warehouseIds.contains(item.id.toLowerCase())) {
        return false;
      }
      if (filterMinStock.value != null &&
          item.getStockTotal < filterMinStock.value!) {
        return false;
      }
      if (filterMaxStock.value != null &&
          item.getStockTotal > filterMaxStock.value!) {
        return false;
      }
      if (filterFeatured.value != null &&
          item.isFeatured != filterFeatured.value) {
        return false;
      }
      if (filterNewArrival.value != null &&
          item.isNewArrival != filterNewArrival.value) {
        return false;
      }
      if (filterActive.value != null && item.isActive != filterActive.value) {
        return false;
      }
      if (filterMinPrice.value != null &&
          (item.price) < filterMinPrice.value!) {
        return false;
      }
      if (filterMaxPrice.value != null &&
          (item.price) > filterMaxPrice.value!) {
        return false;
      }
      if (filterMinImages.value != null &&
          item.getImagesCount < filterMinImages.value!) {
        return false;
      }
      if (filterMaxImages.value != null &&
          item.getImagesCount > filterMaxImages.value!) {
        return false;
      }
      return true;
    }).toList();
  }

  void newArrivalToggleSwitch(
      {required int index,
      required bool toggle,
      required ProductModel item}) async {
    final realIndex = allItems.indexWhere((p) => p.id == item.id);
    if (realIndex == -1) return;

    try {
      newArrivaltoggleSwitchLoaders[realIndex] = true;
      ProductModel? result = await updateNewArrivalToggleSwitch(toggle, item);
      if (result != null) updateItemFromLists(result);
    } catch (e) {
      TNotificationOverlay.error;
    } finally {
      newArrivaltoggleSwitchLoaders[realIndex] = false;
    }
  }

  @override
  void featuredToggleSwitch(
      {required int index,
      required bool toggle,
      required ProductModel item}) async {
    final realIndex = allItems.indexWhere((p) => p.id == item.id);
    if (realIndex == -1) return;
    try {
      featuredToggleSwitchLoaders[realIndex] = true;
      ProductModel? result = await updateFeaturedToggleSwitch(toggle, item);
      if (result != null) updateItemFromLists(result);
    } catch (e) {
      TNotificationOverlay.error;
    } finally {
      featuredToggleSwitchLoaders[realIndex] = false;
    }
  }

  @override
  void statusToggleSwitch(
      {required int index,
      required bool toggle,
      required ProductModel item}) async {
    final realIndex = allItems.indexWhere((p) => p.id == item.id);
    if (realIndex == -1) return;
    try {
      statusToggleSwitchLoaders[realIndex] = true;
      ProductModel? result = await updateStatusToggleSwitch(toggle, item);
      if (result != null) updateItemFromLists(result);
    } catch (e) {
      TNotificationOverlay.error;
    } finally {
      statusToggleSwitchLoaders[realIndex] = false;
    }
  }

  /// Method for updating an item in the lists.
  @override
  void updateItemFromLists(ProductModel item) {
    final itemIndex = allItems.indexWhere((i) => i.id == item.id);
    final filteredItemIndex = filteredItems.indexWhere((i) => i.id == item.id);

    if (itemIndex != -1) allItems[itemIndex] = item;
    if (filteredItemIndex != -1) filteredItems[filteredItemIndex] = item;

    filteredItems.refresh();
  }

  /// Sitede yayında olan ürün: "Published" sekmesinin kuralı. `isDraft`
  /// zaten `Status` alanından türetiliyor (`ProductModel.fromJson`).
  /// Kategori yönetimi ekranı da aynı kuralı kullanıyor.
  static bool isPublished(ProductModel product) =>
      product.isDraft == false && product.status == "published";

  // Computed lists for published and draft products
  List<ProductModel> get publishedProducts =>
      filteredItems.where(isPublished).toList();

  List<ProductModel> get draftProducts => filteredItems
      .where((product) => product.isDraft == true && product.status == "draft")
      .toList();

  RxInt currentTabIndex = 0.obs;

  void onTabChanged(int index) {
    currentTabIndex.value = index;
  }

  /// superAdmin'in şirket seçimini izleyen worker (Faz 22 deseni).
  Worker? _scopeWorker;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
    // tabController.addListener(() => update()); // Refresh UI on tab change

    // Şirket seçimi değişince liste **baştan** yüklenir: sayfalama sunucuda,
    // elde tutulan sayfalar başka bir şirkete ait olabilir. Depo listesi de
    // o şirketinkine iner (FAZ 46).
    _scopeWorker = ever<String?>(
      AppScopeController.instance.selectedSourceId,
      (_) {
        refreshData();
        loadWarehouses();
      },
    );

    loadWarehouses();
  }

  @override
  void onClose() {
    _scopeWorker?.dispose();
    tabController.dispose();
    super.onClose();
  }

  // Search
  final searchLoader = false.obs;
  final searchResultLimit = 5.obs;
  final searchResult = <ProductModel>[].obs;
  final searchTextField = TextEditingController();

  Future<void> searchProducts(String query) async {
    searchLoader.value = true;
    try {
      searchResult.value = await productRepository.searchProducts(query);
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      searchLoader.value = false;
    }
  }

  @override
  Future<List<ProductModel>> fetchItems() async {
    // Faz 23 — kapsam sunucuda uygulanıyor (`admin=true`); buradaki tek ek,
    // superAdmin'in üst çubuktan seçtiği şirket süzgeci.
    var products = await productRepository.fetchAllItems(
      erpSource: AppScopeController.instance.filterSourceId,
    );
    return products;
  }

  /// Şirketi çözülmüş ürün var mı — şirket kolonu ancak birden çok şirket
  /// görülebiliyorsa çizilir (tek şirketli adminde kolon gürültüdür).
  bool get showErpSourceColumn =>
      AppScopeController.instance.showsMultipleSources;

  @override
  void searchQuery(String query) {
    filteredItems.assignAll(
      allItems.where((item) => containsSearchQuery(item, query)),
    );

    displayedCount.value = loadMoreLimit;

    selectedRows.assignAll(List.generate(allItems.length, (index) => false));
    statusToggleSwitchLoaders
        .assignAll(List.generate(allItems.length, (index) => false));
    newArrivaltoggleSwitchLoaders
        .assignAll(List.generate(allItems.length, (index) => false));
    featuredToggleSwitchLoaders
        .assignAll(List.generate(allItems.length, (index) => false));
  }

  @override
  bool containsSearchQuery(ProductModel item, String query) {
    final lowerQuery = query.toLowerCase();

    final category = Get.put(CategoryController())
        .allItems
        .firstWhereOrNull((c) => c.id == item.categoryId);

    return item.title.toLowerCase().contains(lowerQuery) ||
        item.brand?.name.toLowerCase().contains(lowerQuery) == true ||
        item.tags?.any((tag) => tag.toLowerCase().contains(lowerQuery)) ==
            true ||
        category?.name.toLowerCase().contains(lowerQuery) == true;
  }

  /// Sorting related code
  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending,
        (ProductModel category) => category.title.toLowerCase());
  }

  @override
  Future<ProductModel?> updateStatusToggleSwitch(
      bool toggle, ProductModel item) async {
    if (item.isActive == toggle) return null;

    item.isActive = toggle;
    await productRepository
        .updateSingleItemRecord(item.id, {'IsActive': toggle});

    update();

    return item;
  }

  @override
  Future<ProductModel?> updateFeaturedToggleSwitch(
      bool toggle, ProductModel item) async {
    item.isFeatured = toggle;
    await productRepository
        .updateSingleItemRecord(item.id, {'IsFeatured': toggle});

    update();

    return item;
  }

  Future<ProductModel?> updateNewArrivalToggleSwitch(
      bool toggle, ProductModel item) async {
    item.isNewArrival = toggle;
    await productRepository
        .updateSingleItemRecord(item.id, {'IsNewArrival': toggle});

    update();

    return item;
  }

  @override
  Future<void> deleteItem(ProductModel item) async {
    // Delete the product item from the repository
    await Get.find<ProductRepository>().deleteItemRecord(item);
  }

  int stockTotal(ProductType productType, int stock,
      List<ProductVariationModel> variations) {
    if (productType == ProductType.simple) {
      return stock;
    } else {
      return variations.fold<int>(
          0, (previousValue, newValue) => previousValue + newValue.stock);
    }
  }

  void loadMore() {
    // Get the list of items for the current tab
    final allItemsForTab =
        currentTabIndex.value == 0 ? publishedProducts : draftProducts;

    // If we already display everything, do nothing
    if (displayedCount.value >= allItemsForTab.length) return;

    // Increase the displayed count but don't exceed total items
    displayedCount.value =
        (displayedCount.value + loadMoreLimit).clamp(0, allItemsForTab.length);
  }

  // ── FAZ 37: toplu satış birimi için seçim ───────────────────────────────

  /// Seçili ürünler **kimlikle** tutulur (sıra numarasıyla değil): arama,
  /// sekme ya da süzgeç değişince seçim kaybolmasın ve kaymasın.
  final RxSet<String> selectedProductIds = <String>{}.obs;

  void toggleProductSelection(String productId, bool selected) {
    if (selected) {
      selectedProductIds.add(productId);
    } else {
      selectedProductIds.remove(productId);
    }
  }

  void selectProducts(Iterable<ProductModel> items) =>
      selectedProductIds.addAll(items.map((p) => p.id));

  void clearProductSelection() => selectedProductIds.clear();

  /// Seçili ürünler, listede bulundukları hâliyle.
  List<ProductModel> get selectedProducts =>
      allItems.where((p) => selectedProductIds.contains(p.id)).toList();

  /// Açık sekmenin arama + süzgeçten geçmiş ürünleri — tablonun gösterdiği
  /// küme, "daha fazla" sınırı olmadan ("tümünü seç" bunu kullanır).
  List<ProductModel> get filteredForCurrentTab => applyFilters(
      currentTabIndex.value == 0 ? publishedProducts : draftProducts);

  // ── FAZ 46: depo süzgeci ────────────────────────────────────────────────

  final WarehouseRepository _warehouseRepository =
      Get.find<WarehouseRepository>();

  /// Süzgeçte seçilebilecek depolar: kapsamdaki şirket(ler)in; superAdmin
  /// üst çubukta şirket seçtiyse yalnız o şirketin. **Boşsa bölüm çizilmez**
  /// (uç henüz yayında değil, FAZ 46 SQL'i koşulmadı ya da depo verisi yok) —
  /// ürün listesi bugünkü gibi çalışır.
  final RxList<WarehouseModel> warehouses = <WarehouseModel>[].obs;

  /// Uygulanmış depo seçimi (GUID'ler). Boş = süzgeç yok.
  final Rx<Set<String>> filterWarehouseGuids = Rx<Set<String>>(<String>{});

  /// Seçili depolarda stoğu olan ürünlerin kimlikleri (küçük harf).
  /// `null` = depo süzgeci yok.
  final Rxn<Set<String>> warehouseProductIds = Rxn<Set<String>>();

  /// Depo üyeliği sunucudan okunuyor.
  final RxBool warehouseFilterLoading = false.obs;

  // Yarışan istekler: yalnız en son isteğin cevabı uygulanır.
  int _warehouseListRequest = 0;
  int _warehouseFilterRequest = 0;

  /// Depo listesini (yeniden) yükler. Hata ya da boş liste **sessizce**
  /// bölümü gizler; o durumda süzgeç de kalkar (görünmeyen bir süzgeç listeyi
  /// daraltmasın). Seçimde yeni listede olmayan depo kalmışsa düşürülür.
  Future<void> loadWarehouses() async {
    final request = ++_warehouseListRequest;

    try {
      final result = await _warehouseRepository.getWarehouses(
        erpSource: AppScopeController.instance.filterSourceId,
      );
      if (request != _warehouseListRequest) return;
      warehouses.assignAll(result.items);
    } catch (e) {
      if (request != _warehouseListRequest) return;
      warehouses.clear();
      debugPrint('FAZ 46 depo listesi alınamadı (bölüm gizli): $e');
    }

    final known = warehouses.map((w) => w.guid).toSet();
    final selected = filterWarehouseGuids.value;
    final kept = selected.where(known.contains).toSet();
    if (kept.length != selected.length) await setWarehouseFilter(kept);
  }

  /// Depo seçimini uygular: seçili depoların ürün kimliklerini sunucudan alır
  /// ve [applyFilters] o kümeyle (diğer süzgeçlerle VE) süzer. Boş seçim
  /// süzgeci kaldırır. Okunamazsa önceki süzgeç **olduğu gibi** kalır ve hata
  /// bildirilir — ekrandaki seçim ile uygulanan süzgeç ayrışmasın.
  Future<void> setWarehouseFilter(Set<String> guids) async {
    if (guids.isEmpty) {
      _clearWarehouseFilter();
      return;
    }

    final request = ++_warehouseFilterRequest;
    try {
      warehouseFilterLoading.value = true;

      // Sunucuya depo listesindeki sırayla gider (kararlı istek).
      final ordered = warehouses
          .map((w) => w.guid)
          .where(guids.contains)
          .toList();
      final stocks = await _warehouseRepository
          .getProductsInWarehouses(ordered.isEmpty ? guids.toList() : ordered);
      if (request != _warehouseFilterRequest) return;

      warehouseProductIds.value =
          stocks.map((s) => s.productId.toLowerCase()).toSet();
      filterWarehouseGuids.value = Set<String>.unmodifiable(guids);
    } catch (e) {
      if (request != _warehouseFilterRequest) return;
      final context = Get.context;
      if (context != null && context.mounted) {
        overlay.TNotificationOverlay.error(
          context: context,
          title: TTexts.warehouseFilterFailed.tr,
          subTitle: e.toString(),
          duration: const Duration(seconds: 8),
        );
      }
    } finally {
      if (request == _warehouseFilterRequest) {
        warehouseFilterLoading.value = false;
      }
    }
  }

  void _clearWarehouseFilter() {
    // Uçuştaki bir üyelik isteği sonradan gelip süzgeci geri kurmasın.
    _warehouseFilterRequest++;
    warehouseFilterLoading.value = false;
    filterWarehouseGuids.value = const <String>{};
    warehouseProductIds.value = null;
  }

  Future<void> refreshData() async {
    page.value = 2;
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    // Yeniden yükleme (ör. superAdmin şirket değiştirdi) başka ürünler
    // getirebilir; görünmeyen bir seçim toplu düzenlemeye sızmasın.
    selectedProductIds.clear();
    statusToggleSwitchLoaders.clear();
    featuredToggleSwitchLoaders.clear();
    allItemsFetched.value = false;
    await fetchData();
    update();
  }
}
