import 'package:cwt_ecommerce_admin_panel/data/repositories/categories/category_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/data_management/controllers/category/category_controller.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:uuid/uuid.dart';
import '../../models/category_model.dart';

class CreateCategoryController extends GetxController {
  static CreateCategoryController get instance => Get.find();

  final uuid = Uuid();

  // Form key
  final formKey = GlobalKey<FormState>();

  // Controllers
  final name = TextEditingController();
  final description = TextEditingController();

  // Observable properties
  final RxBool isActive = true.obs;
  final RxBool isLoading = false.obs;
  final RxList<CategoryModel> subCategories = <CategoryModel>[].obs;

  // Repository
  final repository = Get.find<CategoryRepository>();

  // Controller for the main categories list to update it after creating a new category
  final controller = Get.find<CategoryController>();

  // ── Faz 23: üst kategori ─────────────────────────────────────────────────
  //
  // Kategori ağacı Faz 20-EK'te şirkete bağlandı: kök düğüm = şirketin
  // kendisi. `admin` **kök açamaz** (API 400: "parentId zorunlu"), yalnız
  // kendi şirketinin dalına alt kategori ekleyebilir. superAdmin kök de açar.
  //
  // Ekran `parentId` parametresiyle açılırsa (ağaçtaki "alt kategori ekle")
  // üst kategori sabitlenir; parametresiz açılırsa superAdmin için kök
  // oluşturma akışı çalışır.
  final RxnString parentId = RxnString();

  /// Üst kategorinin adı — formda salt gösterim.
  String get parentName =>
      controller.allItems
          .firstWhereOrNull((c) => c.id == parentId.value)
          ?.name ??
      '';

  @override
  void onInit() {
    super.onInit();
    final routeParent = Get.parameters['parentId'];
    if (routeParent != null && routeParent.isNotEmpty) {
      parentId.value = routeParent;
    }
  }

  // Add subcategory
  void addSubcategory(String name, String description, bool isActive) {
    final subcategory = CategoryModel(
      id: "",
      name: name,
      description: description,
      isActive: isActive,
      slug: _generateSlug(name),
      displayOrder: subCategories.length + 1,
    );

    subCategories.add(subcategory);
  }

  // Update subcategory
  void updateSubcategory(
      int index, String name, String description, bool isActive) {
    final updatedSubcategory = subCategories[index].copyWith(
      name: name,
      description: description,
      isActive: isActive,
      slug: _generateSlug(name),
    );

    subCategories[index] = updatedSubcategory;
  }

  // Remove subcategory
  void removeSubcategory(int index) {
    Get.defaultDialog(
      title: 'Delete Subcategory',
      middleText:
          'Are you sure you want to delete "${subCategories[index].name}"?',
      textCancel: 'Cancel',
      textConfirm: 'Delete',
      confirmTextColor: Colors.white,
      onConfirm: () {
        subCategories.removeAt(index);
        Get.back();
      },
    );
  }

  // Generate slug from name
  String _generateSlug(String name) {
    return name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'[\s_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  // Create category
  // Future<void> createCategory() async {
  //   try {
  //     if (!formKey.currentState!.validate()) return;

  //     isLoading.value = true;

  //     // Create the category model
  //     final category = CategoryModel(
  //       id: "",
  //       name: name.text.trim(),
  //       description: description.text.trim(),
  //       isActive: isActive.value,
  //       slug: _generateSlug(name.text.trim()),
  //       displayOrder: 0,
  //       subCategories: subCategories.toList(),
  //     );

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

  //     // Call your repository/service to create the category
  //     await repository.addCategory(category);

  //     // Show success message
  //     TNotificationOverlay.success(
  //         context: Get.context!,
  //         title: TTexts.categoryCreated.tr,
  //         duration: Duration(seconds: 3));

  //     // Reset form
  //     _resetForm();

  //     // Navigate back or to categories list
  //     controller.addItemToLists(category);
  //     controller.refreshData();
  //     Get.back();
  //   } catch (e) {
  //     TNotificationOverlay.error(
  //         context: Get.context!,
  //         title: TTexts.ohSnap.tr,
  //         subTitle: e.toString());
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }

  Future<void> createCategory({String parentId = ""}) async {
    try {
      if (!formKey.currentState!.validate()) return;

      // Çağrıdan gelen değer öncelikli; yoksa ekranın (rota) üst kategorisi.
      final effectiveParentId =
          parentId.isNotEmpty ? parentId : (this.parentId.value ?? '');

      isLoading.value = true;

      // Create the category model
      final category = CategoryModel(
        id: "", // new category
        name: name.text.trim(),
        description: description.text.trim(),
        isActive: isActive.value,
        slug: _generateSlug(name.text.trim()),
        displayOrder: 0,
        parentId: effectiveParentId, // set parent if this is a subcategory
      );

      // Save category via repository
      final newId = await repository.addItem(category);

      if (subCategories.isNotEmpty) {
        for (final sub in subCategories) {
          if (name.text.trim() == sub.name) {
            isLoading.value = false;
            TNotificationOverlay.error(
                context: Get.context!,
                title: TTexts.ohSnap.tr,
                subTitle: TTexts.categorySubcategoryNameConflict.tr);
            return;
          }

          // If parent inactive → force inactive
          if (!category.isActive) {
            sub.isActive = false;
          }

          // Assign parent
          sub.parentId = newId;

          // 🔥 THIS IS THE MISSING PART
          if (sub.id.isEmpty) {
            // 🆕 CREATE
            await Get.find<CategoryRepository>().addItem(sub);
          } else {
            // 🔄 UPDATE
            await Get.find<CategoryRepository>().updateItem(sub);
          }
        }
      }

      // Show success message
      TNotificationOverlay.success(
        context: Get.context!,
        title: TTexts.categoryCreated.tr,
        duration: const Duration(seconds: 3),
      );

      // Reset form
      _resetForm();

      // Update controller list
      controller.addItemToLists(category.copyWith(id: newId));
      controller.refreshData();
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

  // Reset form
  void _resetForm() {
    name.clear();
    description.clear();
    isActive.value = true;
    subCategories.clear();
    formKey.currentState?.reset();
    // Üst kategori sıfırlanmaz: ekran "şu dalın altına ekle" diye açıldıysa
    // ikinci kayıt da aynı dala girmeli.
  }

  @override
  void onClose() {
    name.dispose();
    description.dispose();
    super.onClose();
  }
}
