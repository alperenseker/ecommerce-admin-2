import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/erp_sources/erp_source_repository.dart';
import '../../../data/repositories/price_categories/price_category_repository.dart';
import '../../../utils/constants/text_strings.dart';
import '../models/erp_source_model.dart';
import '../models/price_category_model.dart';

/// Fiyat listeleri ekranının denetleyicisi.
///
/// Seçili şirketin kategorilerini **pasifler dahil** okur: 1C'de silinmiş
/// kategori listeden kaybolmaz, soluk gösterilir. Panelden yalnız görünen ad,
/// görünürlük ve sıra düzenlenir — 1C adı, kod ve para birimi salt okunur.
class PriceCategoryController extends GetxController {
  static PriceCategoryController get instance => Get.find();

  final ErpSourceRepository erpSourceRepository = Get.find<ErpSourceRepository>();
  final PriceCategoryRepository priceCategoryRepository = Get.find<PriceCategoryRepository>();

  final RxBool loading = false.obs;
  final RxBool saving = false.obs;

  final RxList<ErpSourceModel> sources = <ErpSourceModel>[].obs;
  final RxList<PriceCategoryModel> categories = <PriceCategoryModel>[].obs;

  /// Seçili şirketin kimliği. Boşsa henüz şirket yüklenmemiştir.
  final RxString selectedSourceId = ''.obs;

  ErpSourceModel? get selectedSource =>
      sources.firstWhereOrNull((s) => s.id == selectedSourceId.value);

  /// 1C'de silinmiş (pasif) kategori sayısı — ekranda uyarı olarak gösteriliyor.
  int get inactiveCount => categories.where((c) => !c.isActive).length;

  @override
  void onInit() {
    super.onInit();

    // Şirketler ekranından "fiyat listeleri" ile gelinirse o şirket seçili açılır.
    final routeSourceId = Get.parameters['erpSourceId'] ?? '';
    if (routeSourceId.isNotEmpty) selectedSourceId.value = routeSourceId;

    fetchSources();
  }

  Future<void> fetchSources() async {
    try {
      loading.value = true;

      final list = await erpSourceRepository.getErpSources();
      sources.assignAll(list);

      final hasSelection = list.any((s) => s.id == selectedSourceId.value);
      if (!hasSelection) {
        selectedSourceId.value = list.isNotEmpty ? list.first.id : '';
      }

      if (selectedSourceId.value.isNotEmpty) {
        await _loadCategories();
      } else {
        categories.clear();
      }
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      loading.value = false;
    }
  }

  Future<void> selectSource(String erpSourceId) async {
    if (erpSourceId == selectedSourceId.value) return;

    selectedSourceId.value = erpSourceId;

    try {
      loading.value = true;
      await _loadCategories();
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      loading.value = false;
    }
  }

  Future<void> _loadCategories() async {
    // includeInactive: 1C'de silinmiş kategoriler listede kalmalı.
    final list = await priceCategoryRepository.getByErpSource(
      selectedSourceId.value,
      includeInactive: true,
    );

    list.sort((a, b) {
      // Pasifler sona; sonra sıra numarası, sonra ad.
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.label.compareTo(b.label);
    });

    categories.assignAll(list);
  }

  /// Görünen ad / görünürlük / sıra günceller. Diğer alanların sahibi 1C'dir.
  Future<void> updateCategory(
    PriceCategoryModel category, {
    String? displayName,
    bool? isVisible,
    int? sortOrder,
  }) async {
    try {
      saving.value = true;

      await priceCategoryRepository.updatePriceCategory(
        category.id,
        PriceCategoryUpdateDto(
          displayName: displayName,
          isVisible: isVisible,
          sortOrder: sortOrder,
        ),
      );

      await _loadCategories();

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.priceCategoryUpdated.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      saving.value = false;
    }
  }

  /// "Kategorileri 1C'den tazele" — salt okunur, panelde girilen ad ve
  /// görünürlük korunur.
  Future<void> refreshFromErp() async {
    if (selectedSourceId.value.isEmpty) return;

    try {
      saving.value = true;

      final result = await priceCategoryRepository.syncFromErp(selectedSourceId.value);
      await _loadCategories();

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: '${TTexts.priceCategoriesRefreshed.tr}: '
            '${result.fetchedFromErp} → +${result.added} / ${result.activeTotal}',
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      saving.value = false;
    }
  }

  /// Satırdaki "görünürlük" anahtarı.
  Future<void> toggleVisibility(PriceCategoryModel category, bool value) =>
      updateCategory(category, isVisible: value);

  /// Görünen ad ve sıra düzenleme kutusu.
  void openEditDialog(BuildContext context, PriceCategoryModel category) {
    final nameController = TextEditingController(text: category.displayName);
    final sortController = TextEditingController(text: category.sortOrder.toString());

    Get.dialog(
      Dialog(
        child: Container(
          width: 520,
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TTexts.editPriceCategory.tr,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: TSizes().spaceBtwSections),

                // 1C adı — salt okunur, sahibi 1C.
                TextFormField(
                  initialValue: category.onecName,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: TTexts.priceCategoryOnecName.tr,
                    helperText: TTexts.priceCategoryOnecNameHelper.tr,
                    helperMaxLines: 2,
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),

                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: TTexts.priceCategoryDisplayName.tr,
                    helperText: TTexts.priceCategoryDisplayNameHelper.tr,
                    helperMaxLines: 2,
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),

                TextFormField(
                  controller: sortController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: TTexts.priceCategorySortOrder.tr),
                ),
                SizedBox(height: TSizes().spaceBtwSections),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Get.back(), child: Text(TTexts.cancel.tr)),
                    SizedBox(width: TSizes().spaceBtwItems),
                    ElevatedButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final sortOrder = int.tryParse(sortController.text.trim());

                        Get.back();
                        updateCategory(
                          category,
                          // Boş ad gönderilmiyor: API görünen adı boşaltmayı
                          // kabul etse de listede adsız satır kalırdı.
                          displayName: name.isEmpty ? null : name,
                          sortOrder: sortOrder,
                        );
                      },
                      child: Text(TTexts.save.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
