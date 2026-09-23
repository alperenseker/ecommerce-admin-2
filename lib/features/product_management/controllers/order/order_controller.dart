import 'package:get/get.dart';

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/order/api_order_repository.dart';
import '../../../../data/repositories/order/order_repository.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import '../../models/order_model.dart';

class OrderController extends TBaseTableController<OrderModel> {
  static OrderController get instance => Get.find();

  // Inject the repository
  final OrderRepository orderRepository = Get.find<OrderRepository>();

  int currentPage = 1;
  int pageSize = 10;
  int totalPages = 1;

  /// Faz 22 — oturumun şirket bağlamı. Liste, superAdmin'in seçtiği şirketi
  /// **filtre olarak** gönderiyor; normal adminin daralması sunucudaki
  /// kapsamdan geliyor (panel bunu tekrar uygulamıyor).
  final AppScopeController scope = Get.find<AppScopeController>();

  /// Şirket seçimini dinleyen worker; denetleyici kapanınca bırakılıyor
  /// (tablo ekranı `Get.put` ile yeni bir örnek kurabiliyor).
  Worker? _scopeWorker;

  @override
  void onInit() {
    super.onInit();
    // Şirket seçimi değişince liste baştan yüklenir.
    _scopeWorker = ever<String?>(scope.selectedSourceId, (_) => refreshData());
  }

  @override
  void onClose() {
    _scopeWorker?.dispose();
    super.onClose();
  }

  @override
  Future<List<OrderModel>> fetchItems() async {
    try {
      final result = await orderRepository.fetchAllOrders(
        page: currentPage,
        pageSize: pageSize,
        erpSourceId: scope.filterSourceId,
      );

      totalPages = result.totalPages;
      
      final isAllFetched = currentPage >= totalPages;
      
      if (isAllFetched) {
        allItemsFetched.value = true;
      } else {
        allItemsFetched.value = false;
        currentPage++;
      }

      return result.orders;
    } catch (e, stackTrace) {
      print('💥 [OrderController] Error fetching orders: $e');
      print('💥 [OrderController] Stack trace: $stackTrace');
      allItemsFetched.value = true;
      rethrow;
    }
  }

  /// Arama, yüklenmiş satırlar üzerinde çalışıyor (sunucu araması ayrı uç).
  /// Faz 22: sipariş numarası artık `ORD-20260825-00001-1` biçiminde; grup
  /// numarası da aranabilsin diye kıyas listesine eklendi — böylece
  /// `ORD-20260825-00001` yazınca grubun bu adminde görünen siparişleri gelir.
  @override
  bool containsSearchQuery(OrderModel item, String query) {
    final needle = query.toLowerCase();
    return item.orderId.toLowerCase().contains(needle) ||
           item.orderNumber.toLowerCase().contains(needle) ||
           (item.groupNumber ?? '').toLowerCase().contains(needle) ||
           (item.erpSourceName ?? '').toLowerCase().contains(needle) ||
           item.userId.toLowerCase().contains(needle);
  }

  /// "Sipariş no" kolonu: ekranda gösterilen numaraya göre sırala.
  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending, (OrderModel order) => order.displayNumber.toLowerCase());
  }
  
  void sortById(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending, (OrderModel o) => o.totalAmount.toString().toLowerCase());
  }

  @override
  Future<OrderModel?> updateStatusToggleSwitch(bool toggle, OrderModel item) async {
    return item;
  }

  @override
  Future<OrderModel?> updateFeaturedToggleSwitch(bool toggle, OrderModel item) async {
    return item;
  }

  @override
  Future<void> deleteItem(OrderModel item) async {
    await Get.find<ApiOrderRepository>().deleteItemRecord(item);
  }
  
  @override
  void updateItemFromLists(OrderModel item) {
    final itemIndex = allItems.indexWhere((i) => i.orderId == item.orderId);
    final filteredItemIndex = filteredItems.indexWhere((i) => i.orderId == item.orderId);

    if (itemIndex != -1) allItems[itemIndex] = item;
    if (filteredItemIndex != -1) filteredItems[filteredItemIndex] = item; // ✅ doğru index

    filteredItems.refresh();
    allItems.refresh();
  }

  void resetPagination() {
    currentPage = 1;
    allItemsFetched.value = false;
  }

  Future<void> refreshData() async {
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    resetPagination();
    statusToggleSwitchLoaders.clear();
    featuredToggleSwitchLoaders.clear();
    allItemsFetched.value = false;
    await fetchData();
    update();
  }
}