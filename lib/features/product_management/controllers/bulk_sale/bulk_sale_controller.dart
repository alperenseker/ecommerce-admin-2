import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/bulk_sales/bulk_sales_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/bulk_sale_model.dart';

/// FAZ 49 — toplu satış gruplarının listesi.
class BulkSaleController extends TBaseTableController<BulkSaleGroupModel> {
  static BulkSaleController get instance => Get.find();

  final BulkSalesRepository repository = Get.find<BulkSalesRepository>();

  @override
  Future<List<BulkSaleGroupModel>> fetchItems() => repository.fetchGroups();

  @override
  bool containsSearchQuery(BulkSaleGroupModel item, String query) {
    final lowerQuery = query.toLowerCase();
    return item.name.toLowerCase().contains(lowerQuery) ||
        item.description.toLowerCase().contains(lowerQuery);
  }

  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(
        sortColumnIndex, ascending, (BulkSaleGroupModel group) => group.name.toLowerCase());
  }

  @override
  Future<BulkSaleGroupModel?> updateStatusToggleSwitch(
      bool toggle, BulkSaleGroupModel item) async {
    await repository.setActive(item.id, toggle);
    return item.copyWith(isActive: toggle);
  }

  /// Taban sınıf kaydı nesne eşitliğiyle arıyor; burada değişen kayıt yeni bir
  /// nesne olduğu için kimlikle bulunur (arama süzgeci açıkken de doğru satır).
  @override
  void updateItemFromLists(BulkSaleGroupModel item) {
    for (final list in [allItems, filteredItems]) {
      final index = list.indexWhere((group) => group.id == item.id);
      if (index != -1) list[index] = item;
    }
  }

  @override
  Future<BulkSaleGroupModel?> updateFeaturedToggleSwitch(
          bool toggle, BulkSaleGroupModel item) async =>
      null;

  @override
  Future<void> deleteItem(BulkSaleGroupModel item) => repository.deleteGroup(item.id);

  Future<void> refreshData() async {
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    allItemsFetched.value = false;
    searchTextController.clear();
    await fetchData();
  }

  void confirmAndDeleteGroup(BulkSaleGroupModel item) {
    final context = Get.overlayContext;
    if (context == null) return;

    TDialogs.defaultDialog(
      context: context,
      title: TTexts.bulkSaleDelete.tr,
      confirmText: TTexts.bulkSaleDelete.tr,
      content: Text(TTexts.bulkSaleDeleteConfirm.trParams({'name': item.name})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await deleteItem(item);
          removeItemFromLists(item);
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.success(context: context, title: TTexts.bulkSaleDeleted.tr);
          }
        } catch (e) {
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.error(context: context, title: e.toString());
          }
        }
      },
    );
  }
}
