import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

import '../../../../data/repositories/categories/category_repository.dart';

import '../../../../utils/constants/text_strings.dart';
import '../../models/category_model.dart';
import 'category_controller.dart';

import 'package:t_utils/t_utils.dart';

class EditCategoryController extends GetxController {
  static EditCategoryController get instance => Get.find();

  // Inject the repository
  final CategoryRepository categoryRepository = Get.find<CategoryRepository>();

  final selectedParent = CategoryModel.empty().obs;
  final isLoading = false.obs;
  RxString imageURL = ''.obs;
  final isFeatured = false.obs;
  final isActive = false.obs;
  final name = TextEditingController();
  final description = TextEditingController(); // Added
  final formKey = GlobalKey<FormState>();
  final category = CategoryModel.empty().obs;
  final categoryId = ''.obs;

  // Subcategories list
  final RxList<CategoryModel> subCategories = <CategoryModel>[].obs; // Added

  /// Init Data
  // Future<void> init() async {
  //   try {
  //     if (Get.arguments != null) {
  //       category.value = Get.arguments as CategoryModel;
  //       categoryId.value = category.value.id;
  //     }

  //     // Fetch record if argument was null
  //     if (category.value.id.isEmpty) {
  //       isLoading.value = true;
  //       category.value =
  //           await categoryRepository.getSingleItem(categoryId.value);
  //     }

  //     // Select Parent Id
  //     if (category.value.parentId.isNotEmpty) {
  //       final parent = CategoryController.instance.allItems
  //           .firstWhereOrNull((c) => c.id == category.value.parentId);

  //       if (parent != null) {
  //         selectedParent.value = parent;
  //       }
  //     }
  //     name.text = category.value.name;
  //     description.text = category.value.description; // Added
  //     imageURL.value = category.value.imageURL;
  //     isActive.value = category.value.isActive;
  //     isFeatured.value = category.value.isFeatured;

  //     // Load subcategories if any
  //     if (category.value.subCategories.isNotEmpty) {
  //       subCategories.value = category.value.subCategories;
  //     }
  //   } catch (e) {
  //     if (kDebugMode) printError(info: e.toString());
  //     TNotificationOverlay.error(
  //         context: Get.context!,
  //         title: TTexts.ohSnap.tr,
  //         subTitle: e.toString());
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }

  Future<void> init() async {
    try {
      if (Get.arguments != null) {
        category.value = Get.arguments as CategoryModel;
        categoryId.value = category.value.id;
      }

      if (category.value.id.isEmpty && categoryId.value.isNotEmpty) {
        isLoading.value = true;
        category.value =
            await categoryRepository.getSingleItem(categoryId.value);
      }

      // ✅ Always load the direct children of whatever category is being edited
      if (category.value.id.isNotEmpty) {
        subCategories.value = CategoryController.instance.allItems
            .where((c) => c.parentId == category.value.id)
            .toList();
      }

      // Set parent reference if it has one (for display purposes only)
      if (category.value.parentId.isNotEmpty) {
        final parent = CategoryController.instance.allItems
            .firstWhereOrNull((c) => c.id == category.value.parentId);
        if (parent != null) selectedParent.value = parent;
      }

      // Populate fields
      name.text = category.value.name;
      description.text = category.value.description;
      imageURL.value = category.value.imageURL;
      isActive.value = category.value.isActive;
      isFeatured.value = category.value.isFeatured;
    } catch (e) {
      if (kDebugMode) printError(info: e.toString());
      TNotificationOverlay.error(
        context: Get.context!,
        title: TTexts.ohSnap.tr,
        subTitle: e.toString(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Add Subcategory
  void addSubcategory(String name, String description, bool isActive) {
    final subcategory = CategoryModel(
      id: "",
      name: name,
      description: description,
      imageURL: '',
      isFeatured: false,
      isActive: isActive,
      parentId: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    subCategories.add(subcategory);
  }

  /// Update Subcategory
  void updateSubcategory(
      int index, String name, String description, bool isActive) {
    final subcategory = subCategories[index];
    subCategories[index] = CategoryModel(
      id: subcategory.id,
      name: name,
      description: description,
      imageURL: subcategory.imageURL,
      isFeatured: subcategory.isFeatured,
      isActive: isActive,
      parentId: subcategory.parentId,
      createdAt: subcategory.createdAt,
      updatedAt: DateTime.now(),
    );
    subCategories.refresh();
  }

  /// Remove Subcategory
  void removeSubcategory(int index) {
    subCategories.removeAt(index);
  }

  /// Register new Category
  // Future<void> updateCategory(CategoryModel category) async {
  //   try {
  //     // Start Loading
  //     isLoading.value = true;

  //     // Check Internet Connectivity
  //     final isConnected = await NetworkManager.instance.isConnected();
  //     if (!isConnected) {
  //       isLoading.value = false;
  //       return;
  //     }

  //     // Form Validation
  //     if (!formKey.currentState!.validate()) {
  //       isLoading.value = false;
  //       return;
  //     }

  //     // Map Data
  //     category.imageURL = imageURL.value;
  //     category.name = name.text.trim();
  //     category.description = description.text.trim();
  //     category.isFeatured = isFeatured.value;
  //     category.isActive = isActive.value;
  //     category.subCategories =
  //         (subCategories.isNotEmpty ? subCategories.toList() : []);
  //     category.updatedAt = DateTime.now();

  //     // Chech if Parent Name is same as Category Name
  //     if (category.subCategories.isNotEmpty) {
  //       for (final sub in category.subCategories) {
  //         if (name.text.trim() == sub.name) {
  //           isLoading.value = false;
  //           TNotificationOverlay.error(
  //               context: Get.context!,
  //               title: TTexts.ohSnap.tr,
  //               subTitle: TTexts.categorySubcategoryNameConflict.tr);
  //           return;
  //         }
  //       }
  //     }

  //     // If parent category is inactive, force all subcategories to be inactive
  //     if (!category.isActive && category.subCategories.isNotEmpty) {
  //       for (final sub in category.subCategories) {
  //         sub.isActive = false;
  //       }
  //     }

  //     // Call Repository to Update Category with its children
  //     await Get.find<CategoryRepository>().saveCategoryTree(category);

  //     // Update All Data list
  //     CategoryController.instance.updateItemFromLists(category);

  //     // Reset Form
  //     resetFields();

  //     // Remove Loader
  //     isLoading.value = false;

  //     // Success Message & Redirect
  //     TNotificationOverlay.success(
  //         context: Get.context!,
  //         title: TTexts.categoryUpdated.tr,
  //         duration: Duration(seconds: 3));

  //     // Return
  //     Get.back();
  //   } catch (e) {
  //     isLoading.value = false;
  //     TNotificationOverlay.error(
  //         context: Get.context!,
  //         title: TTexts.ohSnap.tr,
  //         subTitle: e.toString());
  //   }
  // }

  Future<void> updateCategory(CategoryModel category) async {
    try {
      isLoading.value = true;

      // Check Internet
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        isLoading.value = false;
        return;
      }

      // Validate form
      if (!formKey.currentState!.validate()) {
        isLoading.value = false;
        return;
      }

      // Map updated fields to main category
      category.imageURL = imageURL.value;
      category.name = name.text.trim();
      category.description = description.text.trim();
      category.isFeatured = isFeatured.value;
      category.isActive = isActive.value;
      category.updatedAt = DateTime.now();

      final categoryRepo = Get.find<CategoryRepository>();

      // 🔹 Update main category
      await categoryRepo.updateItem(category);

      // 🔹 Handle subcategories
      if (subCategories.isNotEmpty) {
        for (final sub in subCategories) {
          // Prevent duplicate name
          if (name.text.trim() == sub.name) {
            TNotificationOverlay.error(
              context: Get.context!,
              title: TTexts.ohSnap.tr,
              subTitle: TTexts.categorySubcategoryNameConflict.tr,
            );
            isLoading.value = false;
            return;
          }

          // Force inactive if parent is inactive
          if (!category.isActive) sub.isActive = false;

          // Assign parent
          sub.parentId = category.id;

          // Create or update
          if (sub.id.isEmpty) {
            await categoryRepo.addItem(sub);
          } else {
            await categoryRepo.updateItem(sub);
          }
        }
      }

      // 🔹 Detect and delete removed subcategories
      final currentSubsInController = CategoryController.instance.allItems
          .where((c) => c.parentId == category.id)
          .toList();

      final currentSubIds = subCategories.map((s) => s.id).toSet(); // ✅

      final removedSubs = currentSubsInController
          .where((c) => c.id.isNotEmpty && !currentSubIds.contains(c.id)) // ✅
          .toList();

      for (final sub in removedSubs) {
        // Check for sub-subcategories
        final hasChildren = CategoryController.instance.allItems
            .any((c) => c.parentId == sub.id);

        if (hasChildren) {
          final index = removedSubs.indexOf(sub);
          subCategories.insert(index, sub);
          subCategories.refresh(); // trigger GetX update

          TNotificationOverlay.error(
            context: Get.context!,
            title: TTexts.ohSnap.tr,
            subTitle:
                'Cannot delete "${sub.name}" because it has subcategories.',
          );
          isLoading.value = false;
          return;
        }

        // Delete safely
        await categoryRepo.deleteItem(sub);
        CategoryController.instance.removeItemFromLists(sub);
      }

      // 🔹 Update controller with main category changes
      CategoryController.instance.updateItemFromLists(category);

      // Reset form
      resetFields();

      // Success notification
      TNotificationOverlay.success(
        context: Get.context!,
        title: TTexts.categoryUpdated.tr,
        duration: const Duration(seconds: 3),
      );

      // Refresh table/view
      CategoryController.instance.refreshData();

      // Close editor
      Get.back();
    } catch (e) {
      TNotificationOverlay.error(
        context: Get.context!,
        title: TTexts.ohSnap.tr,
        subTitle: e.toString(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Pick Thumbnail Image from Media
  void pickImage() async {
    //final controller = Get.put(MediaController());
    // List<ImageModel>? selectedImages = await controller.selectImagesFromMedia();

    // // Handle the selected images
    // if (selectedImages != null && selectedImages.isNotEmpty) {
    //   // Set the selected image to the main image or perform any other action
    //   ImageModel selectedImage = selectedImages.first;
    //   // Update the main image using the selectedImage
    //   imageURL.value = selectedImage.url;
    // }
  }

  /// Method to reset fields
  void resetFields() {
    selectedParent(CategoryModel.empty());
    isLoading(false);
    isFeatured(false);
    isActive(false); // Added
    name.clear();
    description.clear(); // Added
    imageURL.value = '';
    subCategories.clear(); // Added
  }
}
