// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:iconsax/iconsax.dart';
// import 'package:t_utils/t_utils.dart';

// import '../../../../../../utils/constants/text_strings.dart';
// import '../../../../../data_management/controllers/category/category_controller.dart';
// import '../../../../controllers/product/edit_product_controller.dart';

// class ProductCategories extends StatelessWidget {
//   const ProductCategories({
//     super.key,
//   });

//   @override
//   Widget build(BuildContext context) {
//     // Get instance of the CategoryController
//     final categoriesController = Get.put(CategoryController());

//     print(categoriesController.allItems);

//     // Fetch categories if the list is empty
//     if (categoriesController.allItems.isEmpty) {
//       categoriesController.fetchItems();
//     }

//     return TContainer(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Categories label
//           TTextWithIcon(
//               text: TTexts.productCategories.tr, icon: Iconsax.category_2),
//           SizedBox(height: TSizes().spaceBtwItems),
//           Obx(() {
//             final selected =
//                 EditProductController.instance.selectedCategory.value;

//             return selected != null
//                 ? Chip(
//                     backgroundColor: Colors.white,
//                     label: Text(selected.name),
//                     onDeleted: () => EditProductController
//                         .instance.selectedCategory.value = null,
//                     deleteIcon: const Icon(CupertinoIcons.clear),
//                   )
//                 : Align(
//                     alignment: Alignment.center,
//                     child: Text(TTexts.thereAreNoCategoriesSelected.tr),
//                   );
//           }),

//           SizedBox(height: TSizes().spaceBtwSections),

//           // Button to Add Categories
//           Obx(
//             () => categoriesController.isLoading.value
//                 ? const TShimmer(width: double.infinity, height: 50)
//                 : Align(
//                     alignment: Alignment.center,
//                     child: SizedBox(
//                       width: 200,
//                       child: ElevatedButton(
//                           onPressed: () => _chooseCategories(context),
//                           child: Text(TTexts.addCategories.tr)),
//                     ),
//                   ),
//           ),
//           SizedBox(height: TSizes().defaultSpace),
//         ],
//       ),
//     );
//   }

//   void _chooseCategories(BuildContext context) {
//     final categoryController = CategoryController.instance;
//     TDialogs.defaultDialog(
//       context: context,
//       title: TTexts.chooseCategories.tr,
//       confirmText: 'Done',
//       cancelText: 'Close',
//       onConfirm: () => Get.back(),
//       onCancel: () => Get.back(),
//       content: Obx(
//         () {
//           // ... loading and empty states remain the same ...

//           return ConstrainedBox(
//             constraints: BoxConstraints(
//               maxHeight: MediaQuery.of(context).size.height * 0.7,
//               maxWidth: 1200,
//             ),
//             child: SingleChildScrollView(
//               scrollDirection: Axis.vertical,
//               child: SingleChildScrollView(
//                 scrollDirection: Axis.horizontal,
//                 child: Wrap(
//                   direction: Axis.vertical,
//                   spacing: TSizes().md,
//                   children: categoryController.allItems
//                       .where((category) => category.parentId.isEmpty)
//                       .map((parentCategory) {
//                     return Container(
//                       constraints: BoxConstraints(maxWidth: 1100),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           // Parent category row
//                           Row(
//                             children: [
//                               Icon(CupertinoIcons.line_horizontal_3_decrease,
//                                   size: 14, color: TColors().primary),
//                               SizedBox(width: TSizes().spaceBtwItems / 2),
//                               TChoiceChip(
//                                 text: parentCategory.name,
//                                 selected: EditProductController
//                                         .instance.selectedCategory.value?.id ==
//                                     parentCategory.id,
//                                 onSelected: (value) => EditProductController
//                                     .instance
//                                     .setCategory(parentCategory),
//                               ),
//                             ],
//                           ),
//                           // Child categories
//                           if (categoryController.allItems.any(
//                               (child) => child.parentId == parentCategory.id))
//                             Padding(
//                               padding: EdgeInsets.only(
//                                   left: TSizes().lg, top: TSizes().sm),
//                               child: SingleChildScrollView(
//                                 scrollDirection: Axis.horizontal,
//                                 child: Row(
//                                   children: [
//                                     const Icon(CupertinoIcons.circle, size: 12),
//                                     SizedBox(width: TSizes().spaceBtwItems / 2),
//                                     Wrap(
//                                       spacing: TSizes().sm,
//                                       children: categoryController.allItems
//                                           .where((childCategory) =>
//                                               childCategory.parentId ==
//                                               parentCategory.id)
//                                           .map((childCategory) => TChoiceChip(
//                                                 text: childCategory.name,
//                                                 selected: EditProductController
//                                                         .instance
//                                                         .selectedCategory
//                                                         .value
//                                                         ?.id ==
//                                                     childCategory.id,
//                                                 onSelected: (value) =>
//                                                     EditProductController
//                                                         .instance
//                                                         .setCategory(
//                                                             childCategory),
//                                               ))
//                                           .toList(),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ),
//                         ],
//                       ),
//                     );
//                   }).toList(),
//                 ),
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../data_management/controllers/category/category_controller.dart';
import '../../../../controllers/product/edit_product_controller.dart';

class ProductCategories extends StatelessWidget {
  const ProductCategories({super.key});

@override
Widget build(BuildContext context) {
  final categoriesController = Get.put(CategoryController());
  if (categoriesController.allItems.isEmpty) {
    categoriesController.fetchItems();
  }

  return TContainer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TTextWithIcon(
            text: TTexts.productCategories.tr, icon: Iconsax.category_2),
        SizedBox(height: TSizes().spaceBtwItems),
        Obx(() {
          final selected = EditProductController.instance.selectedCategory.value;
final String? existingCategoryId = EditProductController.instance.product.value.categoryId;

          // Priority: user-selected > existing product category > nothing selected
          if (selected != null) {
            // User has actively picked a new category
            return Chip(
              backgroundColor: Colors.white,
              label: Text(selected.name),
              onDeleted: () => EditProductController.instance.selectedCategory.value = null,
              deleteIcon: const Icon(CupertinoIcons.clear),
            );
} else if (existingCategoryId != null && existingCategoryId.isNotEmpty && categoriesController.allItems.isNotEmpty) {
            // Product already has a category — show its name
            final existingCategory = categoriesController.allItems
                .firstWhereOrNull((c) => c.id == existingCategoryId);
            if (existingCategory != null) {
              return Chip(
                backgroundColor: Colors.white,
                label: Text(existingCategory.name),
                onDeleted: () {
                  // Clear both the selected value and the product's categoryId
                  EditProductController.instance.selectedCategory.value = null;
                  EditProductController.instance.product.value.categoryId = '';
                  EditProductController.instance.product.refresh();
                },
                deleteIcon: const Icon(CupertinoIcons.clear),
              );
            }
          }

          // No category at all
          return Align(
            alignment: Alignment.center,
            child: Text(TTexts.thereAreNoCategoriesSelected.tr),
          );
        }),
        SizedBox(height: TSizes().spaceBtwSections),
        Obx(
          () => categoriesController.isLoading.value
              ? const TShimmer(width: double.infinity, height: 50)
              : Align(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: 200,
                    child: ElevatedButton(
                      onPressed: () => _chooseCategories(context),
                      child: Text(TTexts.addCategories.tr),
                    ),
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
    TDialogs.defaultDialog(
      context: context,
      title: TTexts.chooseCategories.tr,
      confirmText: 'Done',
      cancelText: 'Close',
      onConfirm: () => Get.back(),
      onCancel: () => Get.back(),
      content: Obx(
        () => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
            maxWidth: 1200,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              // Faz 23 — yalnız **ürünün kendi şirketinin** dalı (ve şirkete
              // bağlı olmayan ortak kategoriler). Ürünün şirketi 1C'nin
              // alanıdır, panel onu değiştirmiyor; yalnız süzgeç olarak
              // kullanıyor.
              children: categoryController
                  .rootCategoriesFor(
                      EditProductController.instance.product.value.erpSource)
                  .map((rootCategory) => _CategoryNode(
                        categoryId: rootCategory.id,
                        depth: 0,
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryNode extends StatelessWidget {
  const _CategoryNode({
    required this.categoryId,
    required this.depth,
  });

  final String categoryId;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final categoryController = CategoryController.instance;
    final category =
        categoryController.allItems.firstWhere((c) => c.id == categoryId);
    final children = categoryController.allItems
        .where((c) => c.parentId == categoryId)
        .toList();

    // Indent each level by a fixed amount
    final double indent = depth * 20.0;

    return Padding(
      padding: EdgeInsets.only(left: indent, top: TSizes().sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category row
          Row(
            children: [
              // Icon changes slightly per depth level for visual hierarchy
              Icon(
                depth == 0
                    ? CupertinoIcons.line_horizontal_3_decrease
                    : depth == 1
                        ? CupertinoIcons.circle
                        : CupertinoIcons.minus,
                size: depth == 0 ? 14 : 12,
                color: depth == 0 ? TColors().primary : Colors.grey,
              ),
              SizedBox(width: TSizes().spaceBtwItems / 2),
              Obx(
                () => TChoiceChip(
                  text: category.name,
                  selected: EditProductController
                          .instance.selectedCategory.value?.id ==
                      category.id,
                  onSelected: (_) =>
                      EditProductController.instance.setCategory(category),
                ),
              ),
            ],
          ),

          // Recursively render children at the next depth level
          if (children.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children
                  .map((child) => _CategoryNode(
                        categoryId: child.id,
                        depth: depth + 1,
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }
}
