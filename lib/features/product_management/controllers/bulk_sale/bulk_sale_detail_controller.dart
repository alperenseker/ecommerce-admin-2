import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/bulk_sales/bulk_sales_repository.dart';
import '../../../../data/repositories/variant_groups/variant_groups_repository.dart';
import '../../../../routes/routes.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/bulk_sale_model.dart';
import '../../models/variant_group_model.dart';
import 'bulk_sale_controller.dart';

/// FAZ 49 — toplu satış grubunu açma / düzenleme ekranı.
///
/// Değişiklikler "Kaydet"e basılana kadar yalnız ekranda durur; ürün listesi
/// sırası ve adetleriyle birlikte **tek istekte** yazılır.
class BulkSaleDetailController extends GetxController {
  static BulkSaleDetailController get instance => Get.find();

  final BulkSalesRepository repository = Get.find<BulkSalesRepository>();

  /// Ürün araması varyant gruplarıyla ortak: `admin=true` ile gider, yani
  /// yönetici yalnız kendi şirketlerinin ürünlerini bulur.
  final VariantGroupsRepository productSearch = Get.find<VariantGroupsRepository>();

  /// Boşsa yeni grup açılıyor.
  late final String groupId = Get.parameters['id'] ?? '';
  bool get isNew => groupId.isEmpty;

  final nameField = TextEditingController();
  final descriptionField = TextEditingController();
  final sortOrderField = TextEditingController(text: '0');
  final RxBool isActive = true.obs;
  final RxList<BulkSaleItemModel> items = <BulkSaleItemModel>[].obs;

  final RxBool isLoading = false.obs;

  // ── Ürün seçicisi ─────────────────────────────────────────────────────────
  final searchField = TextEditingController();
  final RxBool searchLoader = false.obs;
  final RxList<VariantProductPickModel> searchResults = <VariantProductPickModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    if (!isNew) fetchGroup();
  }

  @override
  void onClose() {
    nameField.dispose();
    descriptionField.dispose();
    sortOrderField.dispose();
    searchField.dispose();
    super.onClose();
  }

  Future<void> fetchGroup() async {
    try {
      isLoading.value = true;
      final group = await repository.fetchGroup(groupId);
      nameField.text = group.name;
      descriptionField.text = group.description;
      sortOrderField.text = '${group.sortOrder}';
      isActive.value = group.isActive;
      items.assignAll(group.items);
    } catch (e) {
      _showError(e.toString());
      // Grup başka yerde silinmiş ya da kapsam dışı → listeye dön.
      Get.offNamed(TRoutes.bulkSales);
    } finally {
      isLoading.value = false;
    }
  }

  // ── Ürün satırları ────────────────────────────────────────────────────────

  void setQuantity(BulkSaleItemModel item, int quantity) {
    final index = items.indexWhere((i) => i.productId == item.productId);
    if (index != -1) items[index] = items[index].withQuantity(quantity);
  }

  void removeItem(BulkSaleItemModel item) =>
      items.removeWhere((i) => i.productId == item.productId);

  /// Ürünü bir sıra yukarı/aşağı taşır; sitedeki sıra da budur.
  void moveItem(BulkSaleItemModel item, int delta) {
    final index = items.indexWhere((i) => i.productId == item.productId);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= items.length) return;
    items.insert(target, items.removeAt(index));
  }

  // ── Ürün seçicisi ─────────────────────────────────────────────────────────

  void resetPicker() {
    searchField.clear();
    searchLoader.value = false;
    searchResults.clear();
  }

  Future<void> searchProducts(String query) async {
    if (query.trim().isEmpty) return;
    try {
      searchLoader.value = true;
      searchResults.assignAll(await productSearch.searchProducts(query.trim()));
    } catch (e) {
      _showError(e.toString());
    } finally {
      searchLoader.value = false;
    }
  }

  bool isInGroup(String productId) => items.any((i) => i.productId == productId);

  void toggleProduct(VariantProductPickModel product) {
    if (isInGroup(product.productId)) {
      items.removeWhere((i) => i.productId == product.productId);
    } else {
      items.add(BulkSaleItemModel.fromPick(product));
    }
  }

  // ── Kaydet ────────────────────────────────────────────────────────────────

  Future<void> save() async {
    final problem = _validate();
    if (problem != null) {
      _showError(problem);
      return;
    }

    try {
      TFullScreenLoader.popUpCircular();
      await repository.saveGroup(
        id: isNew ? null : groupId,
        name: nameField.text.trim(),
        description: descriptionField.text.trim(),
        isActive: isActive.value,
        sortOrder: int.tryParse(sortOrderField.text.trim()) ?? 0,
        items: items,
      );
      TFullScreenLoader.stopLoading();

      if (Get.isRegistered<BulkSaleController>()) {
        BulkSaleController.instance.refreshData();
      }
      Get.offNamed(TRoutes.bulkSales);

      final context = Get.overlayContext;
      if (context != null && context.mounted) {
        TNotificationOverlay.success(context: context, title: TTexts.bulkSaleSaved.tr);
      }
    } catch (e) {
      TFullScreenLoader.stopLoading();
      _showError(e.toString());
    }
  }

  /// Sunucu aynı kuralları uygular; burada yalnız hata daha erken ve
  /// panelin dilinde gösterilir.
  String? _validate() {
    if (nameField.text.trim().isEmpty) return TTexts.bulkSaleNameRequired.tr;
    if (items.isEmpty) return TTexts.bulkSaleProductsRequired.tr;

    final invalid = items.firstWhereOrNull((item) => !item.hasValidQuantity);
    if (invalid == null) return null;

    return TTexts.bulkSaleQuantityInvalid.trParams({
      'name': invalid.name,
      'values': [for (var i = 0; i < 3; i++) invalid.minQty + i * invalid.step].join(', '),
    });
  }

  void _showError(String message) {
    final context = Get.overlayContext;
    if (context != null && context.mounted) {
      TNotificationOverlay.error(context: context, title: message);
    }
  }
}
