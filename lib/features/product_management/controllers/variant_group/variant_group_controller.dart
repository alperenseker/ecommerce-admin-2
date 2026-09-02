import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/variant_groups/variant_groups_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/variant_group_model.dart';

/// Controller for the Variant Groups list screen.
/// Tab 0 shows the groups table, tab 1 the products excluded from auto-grouping.
class VariantGroupController extends TBaseTableController<VariantGroupModel>
    with GetSingleTickerProviderStateMixin {
  static VariantGroupController get instance => Get.find();

  final VariantGroupsRepository repository = Get.find<VariantGroupsRepository>();

  late TabController tabController;
  RxInt currentTabIndex = 0.obs;

  // ── Exclusions tab state ──────────────────────────────────────────────────
  final RxList<VariantExclusionModel> exclusions = <VariantExclusionModel>[].obs;
  final RxList<VariantExclusionModel> filteredExclusions = <VariantExclusionModel>[].obs;
  final RxBool exclusionsLoading = false.obs;
  bool _exclusionsFetched = false;

  // ── Create-group dialog state ─────────────────────────────────────────────
  final createSearchField = TextEditingController();
  final RxBool createSearchLoader = false.obs;
  final RxList<VariantProductPickModel> createSearchResults = <VariantProductPickModel>[].obs;
  final RxList<VariantProductPickModel> createSelected = <VariantProductPickModel>[].obs;
  final RxString createParentId = ''.obs;

  // Auto-suggested sibling variants (base-name search on the first picked product)
  final RxBool createSuggestionsLoading = false.obs;
  final RxList<VariantProductPickModel> createSuggestions = <VariantProductPickModel>[].obs;
  String _createSuggestionSeedId = '';

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
  }

  @override
  void onClose() {
    tabController.dispose();
    createSearchField.dispose();
    super.onClose();
  }

  void onTabChanged(int index) {
    currentTabIndex.value = index;
    // Fetch exclusions lazily on first open of the tab
    if (index == 1 && !_exclusionsFetched) fetchExclusions();
  }

  @override
  Future<List<VariantGroupModel>> fetchItems() async {
    return await repository.fetchAllGroups();
  }

  @override
  bool containsSearchQuery(VariantGroupModel item, String query) {
    final lowerQuery = query.toLowerCase();
    return item.parentName.toLowerCase().contains(lowerQuery) ||
        item.parentProductId.toLowerCase().contains(lowerQuery);
  }

  @override
  void searchQuery(String query) {
    super.searchQuery(query);
    // Keep the exclusions tab in sync with the same search box
    final lowerQuery = query.toLowerCase();
    filteredExclusions.assignAll(exclusions.where((item) =>
        item.name.toLowerCase().contains(lowerQuery) ||
        (item.sku ?? '').toLowerCase().contains(lowerQuery)));
  }

  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending,
        (VariantGroupModel group) => group.parentName.toLowerCase());
  }

  // Toggle switches are not used on this table.
  @override
  Future<VariantGroupModel?> updateStatusToggleSwitch(bool toggle, VariantGroupModel item) async => null;

  @override
  Future<VariantGroupModel?> updateFeaturedToggleSwitch(bool toggle, VariantGroupModel item) async => null;

  @override
  Future<void> deleteItem(VariantGroupModel item) async {
    await repository.dissolveGroup(item.parentProductId);
  }

  Future<void> refreshData() async {
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    allItemsFetched.value = false;
    searchTextController.clear();
    await fetchData();
    if (_exclusionsFetched) await fetchExclusions();
    update();
  }

  // ── Dissolve group ────────────────────────────────────────────────────────

  /// Confirmation + dissolve. The base controller's delete flow is not used
  /// because it hard-blocks non-admin roles; the API enforces roles itself.
  void confirmAndDissolveGroup(VariantGroupModel item) {
    final context = Get.overlayContext;
    if (context == null) return;
    TDialogs.defaultDialog(
      context: context,
      title: TTexts.variantGroupDissolve.tr,
      confirmText: TTexts.variantGroupDissolve.tr,
      content: Text(TTexts.variantGroupDissolveConfirm.trParams({'name': item.parentName})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await repository.dissolveGroup(item.parentProductId);
          removeItemFromLists(item);
          _exclusionsFetched = false; // members moved into exclusions
          TFullScreenLoader.stopLoading();
          if (currentTabIndex.value == 1) await fetchExclusions();
          if (context.mounted) {
            TNotificationOverlay.success(
                context: context,
                title: TTexts.variantGroupDissolved.tr,
                subTitle: TTexts.variantGroupDissolvedNote.tr);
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

  // ── Exclusions ────────────────────────────────────────────────────────────

  Future<void> fetchExclusions() async {
    try {
      exclusionsLoading.value = true;
      final items = await repository.fetchExclusions();
      exclusions.assignAll(items);
      filteredExclusions.assignAll(items);
      _exclusionsFetched = true;
    } catch (e) {
      final context = Get.overlayContext;
      if (context == null) return;
      TNotificationOverlay.error(context: context, title: e.toString());
    } finally {
      exclusionsLoading.value = false;
    }
  }

  /// Removes the exclusion; the product joins auto-grouping again on next sync.
  void confirmAndRestoreExclusion(VariantExclusionModel item) {
    final context = Get.overlayContext;
    if (context == null) return;
    TDialogs.defaultDialog(
      context: context,
      title: TTexts.variantExclusionRestore.tr,
      confirmText: TTexts.variantExclusionRestore.tr,
      content: Text(TTexts.variantExclusionRestoreConfirm.trParams({'name': item.name})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await repository.removeExclusion(item.productId);
          exclusions.remove(item);
          filteredExclusions.remove(item);
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.success(
                context: context,
                title: TTexts.variantExclusionRestored.tr,
                subTitle: TTexts.variantExclusionRestoredNote.tr);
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

  // ── Create-group dialog ───────────────────────────────────────────────────

  void resetCreateDialog() {
    createSearchField.clear();
    createSearchLoader.value = false;
    createSearchResults.clear();
    createSelected.clear();
    createParentId.value = '';
    createSuggestions.clear();
    createSuggestionsLoading.value = false;
    _createSuggestionSeedId = '';
  }

  /// Kurulmakta olan grubun **şirketi**: ilk seçilen ürünün şirketi.
  ///
  /// Varyant grubu tek şirketlidir (Faz 20): karışık üye listesi API'de 400
  /// döner. İlk ürün seçilir seçilmez arama ve öneriler o şirkete daralır.
  /// Hiçbir ürün seçilmemişse null — arama kapsamın tamamında yapılır.
  String? get createErpSource =>
      createSelected.isEmpty ? null : createSelected.first.erpSource;

  /// Loads suggested sibling variants for the create flow, seeded by the first
  /// selected product. Hides products that are already selected.
  Future<void> _loadCreateSuggestions(VariantProductPickModel seed) async {
    _createSuggestionSeedId = seed.productId;
    try {
      createSuggestionsLoading.value = true;
      final query = variantBaseQuery(seed.name);
      final results =
          await repository.searchProducts(query, erpSource: seed.erpSource);
      // Guard against a stale response if the seed changed meanwhile
      if (_createSuggestionSeedId != seed.productId) return;
      createSuggestions.assignAll(
          results.where((p) => !createSelected.any((s) => s.productId == p.productId)));
    } catch (_) {
      createSuggestions.clear();
    } finally {
      createSuggestionsLoading.value = false;
    }
  }

  Future<void> searchPickerProducts(String query) async {
    if (query.trim().isEmpty) return;
    try {
      createSearchLoader.value = true;
      createSearchResults.assignAll(await repository.searchProducts(
        query.trim(),
        erpSource: createErpSource,
      ));
    } catch (e) {
      final context = Get.overlayContext;
      if (context == null) return;
      TNotificationOverlay.error(context: context, title: e.toString());
    } finally {
      createSearchLoader.value = false;
    }
  }

  void toggleCreateSelection(VariantProductPickModel product) {
    final existingIndex = createSelected.indexWhere((p) => p.productId == product.productId);
    if (existingIndex >= 0) {
      createSelected.removeAt(existingIndex);
      if (createParentId.value == product.productId) {
        createParentId.value = createSelected.isNotEmpty ? createSelected.first.productId : '';
      }
    } else {
      final wasEmpty = createSelected.isEmpty;
      createSelected.add(product);
      // First selected product becomes the parent by default
      if (createParentId.value.isEmpty) createParentId.value = product.productId;
      // Seed variant suggestions from the first picked product
      if (wasEmpty) {
        _loadCreateSuggestions(product);
        // Şirket artık belli: elde kalan arama sonuçlarında başka şirketin
        // ürünü varsa listeden düşürülür (API onları zaten reddederdi).
        final source = product.erpSource;
        if (source != null && source.isNotEmpty) {
          createSearchResults.removeWhere((p) =>
              (p.erpSource ?? '').toLowerCase() != source.toLowerCase());
        }
      }
    }
  }

  bool isSelectedForCreate(String productId) =>
      createSelected.any((p) => p.productId == productId);

  /// Creates the group and refreshes the table. Returns true on success so the
  /// dialog can close itself.
  Future<bool> submitCreateGroup() async {
    final context = Get.overlayContext;
    if (createSelected.length < 2) {
      if (context != null) {
        TNotificationOverlay.warning(
            context: context, title: TTexts.variantGroupMinTwoMembers.tr);
      }
      return false;
    }

    try {
      TFullScreenLoader.popUpCircular();
      final parentId = createParentId.value.isNotEmpty
          ? createParentId.value
          : createSelected.first.productId;
      await repository.createGroup(
        parentProductId: parentId,
        productIds: createSelected.map((p) => p.productId).toList(),
      );
      TFullScreenLoader.stopLoading();
      await refreshData();
      if (context != null && context.mounted) {
        TNotificationOverlay.success(
            context: context, title: TTexts.variantGroupCreated.tr);
      }
      return true;
    } catch (e) {
      TFullScreenLoader.stopLoading();
      if (context != null && context.mounted) {
        TNotificationOverlay.error(context: context, title: e.toString());
      }
      return false;
    }
  }
}
