import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart' as TNotificationOverlay;
import 'package:get/get.dart';

import '../../../../../data/repositories/categories/category_repository.dart';
import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../product_management/controllers/product/product_controller.dart';
import '../../models/category_model.dart';

class CategoryController extends TBaseTableController<CategoryModel> {
  static CategoryController get instance => Get.find();

  // Inject the repository
  final CategoryRepository categoryRepository = Get.find<CategoryRepository>();

  // Search
  final searchResult = <CategoryModel>[].obs;
  final searchTextField = TextEditingController();

  Future<void> searchCategories(String query) async {
    if (allItems.isEmpty) await fetchData();
    searchResult.assignAll(allItems.where(
        (item) => item.name.toLowerCase().contains(query.toLowerCase())));
  }

  @override
  Future<List<CategoryModel>> fetchItems() async {
    limit.value =
        10000000; // To make sure add more items button is not visible (allFetchedItems < limit)
    return await categoryRepository.getAllItems();
  }

  @override
  Future<void> fetchData() async {
    try {
      isLoading.value = true; // Set loading state to true

      // Fetch paginated items for the current page
      List<CategoryModel> fetchedItems = await fetchItems();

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

  @override
  bool containsSearchQuery(CategoryModel item, String query) {
    return item.name.toLowerCase().contains(query.toLowerCase());
  }

@override
void searchQuery(String query) {
  if (query.isEmpty) {
    filteredItems.assignAll(allItems);
  } else {
    filteredItems.assignAll(
      allItems.where((item) => containsSearchQuery(item, query)),
    );
  }
}

  /// Bir **şirketin** kök kategorileri (Faz 20-EK / Faz 23).
  ///
  /// Ürün formundaki kategori seçicisi bunu kullanıyor: ürün yalnız kendi
  /// şirketinin dalına (ya da şirkete bağlı olmayan **ortak** bir kategoriye)
  /// atanabilir — başkasının dalı seçilirse API 400 döndürür.
  /// [erpSourceCode] boşsa daraltma yapılmaz (şirket henüz seçilmemiş).
  List<CategoryModel> rootCategoriesFor(String? erpSourceCode) {
    final roots = allItems.where((c) => c.parentId.isEmpty);
    if (erpSourceCode == null || erpSourceCode.isEmpty) return roots.toList();

    final wanted = erpSourceCode.toLowerCase();
    return roots
        .where((c) =>
            // Ortak kategori (şirketi yok): her şirketin ürünü atanabilir.
            c.erpSourceCode.isEmpty || c.erpSourceCode.toLowerCase() == wanted)
        .toList();
  }

  /// Sorting related code
  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending,
        (CategoryModel category) => category.name.toLowerCase());
  }

  @override
  Future<CategoryModel?> updateStatusToggleSwitch(
      bool toggle, CategoryModel item) async {
    if (item.isActive == toggle) return null;

    try {
      item.isActive = toggle;
      await categoryRepository.updateSingleField(item.id, {'IsActive': toggle});
    } catch (e) {
      throw Exception(TTexts.categoryActivationError.tr);
    }
    return item;
  }

  @override
  Future<CategoryModel?> updateFeaturedToggleSwitch(
      bool toggle, CategoryModel item) async {
    if (item.isFeatured == toggle) return null;

    item.isFeatured = toggle;
    await categoryRepository
        .updateSingleItemRecord(item.id, {'isFeatured': toggle});
    return item;
  }

  @override
  void statusToggleSwitch(
      {required int index,
      required bool toggle,
      required CategoryModel item}) async {
    try {
      if (index != -1) {
        statusToggleSwitchLoaders[index] = true; // ← move guard here
      }
      CategoryModel? result = await updateStatusToggleSwitch(toggle, item);
      // if (result != null) updateItemFromLists(result);
      if (result != null) refreshData();
    } catch (e) {
      print(e);
      TNotificationOverlay.error;
    } finally {
      if (index != -1) {
        statusToggleSwitchLoaders[index] = false; // ← guard here too
      }
    }
  }

  // List<CategoryModel> flattenCategories(List<CategoryModel> categories) {
  //   final List<CategoryModel> result = [];

  //   for (final category in categories) {
  //     // Parent
  //     result.add(category);

  //     for (final sub in category.subCategories) {
  //       sub.parentId = category.id;
  //       sub.parentName = category.name;
  //       result.add(sub);
  //     }
  //   }

  //   return result;
  // }

  List<CategoryModel> flattenCategories(List<CategoryModel> categories) {
    final List<CategoryModel> result = [];

    // Create a map of parentId -> list of children
    final Map<String, List<CategoryModel>> childrenMap = {};
    for (final category in categories) {
      if (category.parentId.isNotEmpty) {
        childrenMap.putIfAbsent(category.parentId, () => []).add(category);
      }
    }

    // Helper to recursively add a category and its children
    void addWithChildren(CategoryModel category) {
      result.add(category);
      if (childrenMap.containsKey(category.id)) {
        for (final child in childrenMap[category.id]!) {
          addWithChildren(child);
        }
      }
    }

    // Start with root categories (no parentId)
    for (final category in categories.where((c) => c.parentId.isEmpty)) {
      addWithChildren(category);
    }

    return result;
  }

  @override
  Future<void> deleteItem(CategoryModel item) async {
    final productController = Get.put(ProductController());

    // Step 1: Check if any subcategories exist under this category
    if (allItems.any((i) => i.parentId == item.id)) {
      throw TTexts.subcategoriesExistError.tr;
    }

    if (productController.allItems.isEmpty) {
      await productController.fetchItems();
    }

    // Step 3: Check if any products are linked to this category
    final productsWithCurrentCategory = productController.allItems
        .where((product) =>
            product.categoryId != null && product.categoryId == item.id)
        .toList();

    // Step 4: If products are still linked to the category, prevent deletion
    if (productsWithCurrentCategory.isNotEmpty) {
      throw Exception(
        TTexts.categoryDeleteError.tr,
      );
    }

    // Step 7: Proceed with deleting the category itself
    await categoryRepository.deleteItem(item);
    refreshData();
  }

  /// Track expanded categories
  final RxSet<String> expandedCategories = <String>{}.obs;

  /// Toggle category expansion
  void toggleCategoryExpansion(String categoryId) {
    if (expandedCategories.contains(categoryId)) {
      expandedCategories.remove(categoryId);
    } else {
      expandedCategories.add(categoryId);
    }
  }

  /// Optional: Expand all categories
  void expandAll() {
    expandedCategories.addAll(
      filteredItems.map((item) => item.id).toList(),
    );
  }

  /// Optional: Collapse all categories
  void collapseAll() {
    expandedCategories.clear();
  }

  /// Method for updating an item in the lists.
  @override
  void updateItemFromLists(CategoryModel item) {
    final itemIndex = allItems.indexWhere((i) => i.id == item.id);
    final filteredItemIndex = filteredItems.indexWhere((i) => i.id == item.id);

    if (itemIndex != -1) allItems[itemIndex] = item;
    if (filteredItemIndex != -1) filteredItems[filteredItemIndex] = item;

    filteredItems.refresh();
  }

  Future<void> refreshData() async {
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    statusToggleSwitchLoaders.clear();
    featuredToggleSwitchLoaders.clear();
    allItemsFetched.value = false;
    await fetchData();
    update();
  }
}
