import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../data_management/controllers/category/category_controller.dart';
import '../../../../controllers/product/create_product_controller.dart';

class ProductCategories extends StatelessWidget {
  const ProductCategories({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    // Get instance of the CategoryController
    final categoriesController = Get.put(CategoryController());

    // Fetch categories if the list is empty
    if (categoriesController.allItems.isEmpty) {
      categoriesController.fetchItems();
    }

    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Categories label
          TTextWithIcon(
              text: TTexts.productCategories.tr, icon: Iconsax.category_2),
          SizedBox(height: TSizes().spaceBtwItems),
          Obx(() {
            final selected =
                CreateProductController.instance.selectedCategory.value;

            return selected != null
                ? Chip(
                    backgroundColor: Colors.white,
                    label: Text(selected.name),
                    onDeleted: () => CreateProductController
                        .instance.selectedCategory.value = null,
                    deleteIcon: const Icon(CupertinoIcons.clear),
                  )
                : Align(
                    alignment: Alignment.center,
                    child: Text(TTexts.thereAreNoCategoriesSelected.tr),
                  );
          }),
          SizedBox(height: TSizes().spaceBtwSections),

          // Button to Add Categories
          Obx(
            () => categoriesController.isLoading.value
                ? const TShimmer(width: double.infinity, height: 50)
                : Align(
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 200,
                      child: ElevatedButton(
                          onPressed: () => _chooseCategories(context),
                          child: Text(TTexts.addCategories.tr)),
                    ),
                  ),
          ),
          SizedBox(height: TSizes().defaultSpace),
        ],
      ),
    );
  }

  void _chooseCategories(BuildContext context) {
    final categoryController = CategoryController.instance;
    final createController = CreateProductController.instance;

    // Şirket seçilmeden kategori seçilemez: kategori ağacı şirkete bağlı
    // (Faz 20-EK) ve yanlış daldan seçim API'de 400 döner.
    if (createController.erpSourceRequired &&
        (createController.selectedErpSource.value == null ||
            createController.selectedErpSource.value!.isEmpty)) {
      TLoaders.warningSnackBar(
        title: TTexts.scopeCompany.tr,
        message: TTexts.productErpSourceRequired.tr,
      );
      return;
    }

    TDialogs.defaultDialog(
      context: context,
      title: TTexts.chooseCategories.tr,
      confirmText: TTexts.done.tr,
      cancelText: TTexts.close.tr,
      onConfirm: () => Get.back(),
      onCancel: () => Get.back(),
      content: Obx(
        () {
          // ... loading and empty states remain the same ...

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
              maxWidth: 1200,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Wrap(
                  direction: Axis.vertical,
                  spacing: TSizes().md,
                  // Faz 23 — yalnız ürünün şirketinin dalı (ve şirkete bağlı
                  // olmayan ortak kategoriler). Başka şirketin dalını
                  // seçtirirsek API 400 döndürür (Faz 20-EK).
                  children: categoryController
                      .rootCategoriesFor(
                          CreateProductController.instance.selectedErpSource.value)
                      .map((parentCategory) {
                    return Container(
                      constraints: BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Parent category row
                          Row(
                            children: [
                              Icon(CupertinoIcons.line_horizontal_3_decrease,
                                  size: 14, color: TColors().primary),
                              SizedBox(width: TSizes().spaceBtwItems / 2),
                              TChoiceChip(
                                text: parentCategory.name,
                                selected: CreateProductController
                                        .instance.selectedCategory.value?.id ==
                                    parentCategory.id,
                                onSelected: (value) => CreateProductController
                                    .instance
                                    .setCategory(parentCategory),
                              ),
                            ],
                          ),
                          // Child categories
                          if (categoryController.allItems.any(
                              (child) => child.parentId == parentCategory.id))
                            Padding(
                              padding: EdgeInsets.only(
                                  left: TSizes().lg, top: TSizes().sm),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    const Icon(CupertinoIcons.circle, size: 12),
                                    SizedBox(width: TSizes().spaceBtwItems / 2),
                                    Wrap(
                                      spacing: TSizes().sm,
                                      children: categoryController.allItems
                                          .where((childCategory) =>
                                              childCategory.parentId ==
                                              parentCategory.id)
                                          .map((childCategory) => TChoiceChip(
                                                text: childCategory.name,
                                                selected:
                                                    CreateProductController
                                                            .instance
                                                            .selectedCategory
                                                            .value
                                                            ?.id ==
                                                        childCategory.id,
                                                onSelected: (value) =>
                                                    CreateProductController
                                                        .instance
                                                        .setCategory(
                                                            childCategory),
                                              ))
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
