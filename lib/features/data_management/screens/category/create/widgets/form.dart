// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:iconsax/iconsax.dart';

// import 'package:t_utils/t_utils.dart';

// import '../../../../../../routes/routes.dart';
// import '../../../../../../utils/constants/image_strings.dart';
// import '../../../../controllers/category/create_category_controller.dart';

// class CreateCategoryForm extends StatelessWidget {
//   const CreateCategoryForm({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final createController = Get.put(CreateCategoryController());
//     return TFormContainer(
//       isLoading: createController.isLoading.value,
//       padding: EdgeInsets.all(TSizes().defaultSpace),
//       child: Form(
//         key: createController.formKey,
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             /// Heading
//             SizedBox(height: TSizes().sm),
//             TTextWithIcon(text: 'Create new Category', icon: Iconsax.category_2),

//             SizedBox(height: TSizes().spaceBtwSections),

//             // Name Text Field
//             TextFormField(
//               controller: createController.name,
//               validator: (value) => TValidator.validateEmptyText(TTexts.name.tr, value),
//               decoration: const InputDecoration(labelText: 'Category Name', prefixIcon: Icon(Iconsax.category)),
//             ),
//             SizedBox(height: TSizes().spaceBtwInputFields),
//             Obx(
//               () => CheckboxMenuButton(
//                 value: createController.isFeatured.value,
//                 onChanged: (value) => createController.isFeatured.value = value ?? false,
//                 child: Text(TTexts.featured.tr),
//               ),
//             ),
//             SizedBox(height: TSizes().spaceBtwInputFields),

//             // Image Uploader & Featured Checkbox
//             Obx(
//               () => TImageUploader(
//                 width: 80,
//                 height: 80,
//                 image: createController.imageURL.value.isNotEmpty ? createController.imageURL.value : TImages.defaultImage,
//                 imageType: createController.imageURL.value.isNotEmpty ? ImageType.network : ImageType.asset,
//                 onIconButtonPressed: () => createController.pickImage(),
//               ),
//             ),
//             SizedBox(height: TSizes().spaceBtwInputFields * 2),
//             Obx(
//               () => AnimatedSwitcher(
//                 duration: const Duration(seconds: 1),
//                 child: createController.isLoading.value
//                     ? const Center(child: CircularProgressIndicator())
//                     : SizedBox(
//                         width: double.infinity,
//                         child: ElevatedButton(onPressed: () => createController.createCategory(), child: Text(TTexts.create.tr)),
//                       ),
//               ),
//             ),
//             SizedBox(height: TSizes().spaceBtwSections),
//             Center(
//               child: TextButton(
//                 onPressed: () => Get.toNamed(TRoutes.createSubCategory),
//                 child: Text(TTexts.wantToCreateSubCategory.tr, overflow: TextOverflow.ellipsis, maxLines: 2),
//               ),
//             ),
//             SizedBox(height: TSizes().spaceBtwInputFields * 2),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/category/create_category_controller.dart';
import '../../../../models/category_model.dart';

class CreateCategoryForm extends StatelessWidget {
  const CreateCategoryForm({super.key});

  @override
  Widget build(BuildContext context) {
    final createController = Get.put(CreateCategoryController());

    return TFormContainer(
      isLoading: createController.isLoading.value,
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Form(
        key: createController.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Heading
            SizedBox(height: TSizes().sm),
            TTextWithIcon(
                text: 'Create new Category', icon: Iconsax.category_2),
            SizedBox(height: TSizes().spaceBtwSections),

            // ── Faz 23: üst kategori ─────────────────────────────────────
            //
            // Kategori ağacı şirkete bağlı (Faz 20-EK): kök düğüm şirketin
            // kendisidir. `admin` kök açamaz — API "parentId zorunlu" diyor.
            // Bu yüzden üst kategori burada gösteriliyor ve `admin` için
            // eksikse kaydetme kapatılıyor.
            Obx(() {
              final parent = createController.parentId.value;
              final canCreateRoot =
                  AppScopeController.instance.canWriteCategoryRoot;

              if (parent != null && parent.isNotEmpty) {
                return Padding(
                  padding: EdgeInsets.only(bottom: TSizes().spaceBtwInputFields),
                  child: Row(
                    children: [
                      Icon(Iconsax.hierarchy,
                          size: 18, color: TColors().primary),
                      SizedBox(width: TSizes().spaceBtwItems / 2),
                      Expanded(
                        child: Text(
                          '${TTexts.categoryParent.tr}: '
                          '${createController.parentName}',
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (canCreateRoot) {
                // superAdmin: üst kategori yok = yeni **kök** (yeni şirketin
                // düğümü). Bilinçli bir karar olduğu yazıyor.
                return Padding(
                  padding: EdgeInsets.only(bottom: TSizes().spaceBtwInputFields),
                  child: Text(
                    TTexts.categoryRootNoteSuperAdmin.tr,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall!
                        .apply(color: TColors().darkGrey),
                  ),
                );
              }

              // `admin` ve üst kategori yok: bu ekrandan kayıt çıkmaz.
              return Padding(
                padding: EdgeInsets.only(bottom: TSizes().spaceBtwInputFields),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 18, color: Colors.orange.shade700),
                    SizedBox(width: TSizes().spaceBtwItems / 2),
                    Expanded(
                      child: Text(
                        TTexts.categoryParentRequired.tr,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .apply(color: Colors.orange.shade800),
                      ),
                    ),
                  ],
                ),
              );
            }),

            // Name Text Field
            TextFormField(
              controller: createController.name,
              validator: (value) => TValidator.validateEmptyText(TTexts.name.tr, value),
              decoration: const InputDecoration(
                labelText: 'Category Name',
                prefixIcon: Icon(Iconsax.category),
              ),
            ),
            SizedBox(height: TSizes().spaceBtwInputFields),

            // Description Text Field
            TextFormField(
              controller: createController.description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Iconsax.text),
                alignLabelWithHint: true,
              ),
            ),
            SizedBox(height: TSizes().spaceBtwInputFields),

            // Status Switch
            Obx(
              () => SwitchListTile(
                title: Text(TTexts.activeStatus.tr),
                subtitle: Text(
                  createController.isActive.value
                      ? 'Category is active'
                      : 'Category is inactive',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: createController.isActive.value,
                onChanged: (value) => createController.isActive.value = value,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            SizedBox(height: TSizes().spaceBtwInputFields),

            // Subcategories Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subcategories',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Obx(
                  () => Text(
                    '(${createController.subCategories.length})',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Subcategories List
            Obx(
              () => createController.subCategories.isEmpty
                  ? Container(
                      padding: EdgeInsets.all(TSizes().md),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius:
                            BorderRadius.circular(TSizes().borderRadiusMd),
                      ),
                      child: Center(
                        child: Text(
                          'No subcategories added yet',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey,
                                  ),
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius:
                            BorderRadius.circular(TSizes().borderRadiusMd),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: createController.subCategories.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final subcategory =
                              createController.subCategories[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.1),
                              child: Icon(
                                Iconsax.category,
                                size: 20,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                            title: Text(
                              subcategory.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            subtitle: subcategory.description.isNotEmpty
                                ? Text(
                                    subcategory.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Active status indicator
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: subcategory.isActive
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.grey.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    subcategory.isActive
                                        ? 'Active'
                                        : 'Inactive',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: subcategory.isActive
                                          ? Colors.green
                                          : Colors.grey,
                                    ),
                                  ),
                                ),
                                SizedBox(width: TSizes().sm),
                                // Edit button
                                IconButton(
                                  icon: const Icon(Iconsax.edit, size: 18),
                                  onPressed: () => _showEditSubcategoryDialog(
                                    context,
                                    createController,
                                    index,
                                    subcategory,
                                  ),
                                ),
                                // Delete button
                                IconButton(
                                  icon: const Icon(Iconsax.trash,
                                      size: 18, color: Colors.red),
                                  onPressed: () =>
                                      createController.removeSubcategory(index),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Add Subcategory Button
            OutlinedButton.icon(
              onPressed: () =>
                  _showAddSubcategoryDialog(context, createController),
              icon: const Icon(Iconsax.add),
              label: Text(TTexts.addSubcategory.tr),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),

            SizedBox(height: TSizes().spaceBtwInputFields * 2),

            // Create Button
            Obx(
              () => AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: createController.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          // `admin` + üst kategori yok → kök oluşturma
                          // denemesi olurdu; API zaten reddediyor, panel de
                          // kullanıcıyı oraya götürmüyor.
                          onPressed: (!AppScopeController
                                      .instance.canWriteCategoryRoot &&
                                  (createController.parentId.value == null ||
                                      createController.parentId.value!.isEmpty))
                              ? null
                              : () => createController.createCategory(),
                          child: Text(TTexts.createCategory.tr),
                        ),
                      ),
              ),
            ),
            SizedBox(height: TSizes().spaceBtwSections),
          ],
        ),
      ),
    );
  }

  // Dialog to add subcategory
  void _showAddSubcategoryDialog(
      BuildContext context, CreateCategoryController controller) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final RxBool isActive = true.obs;

    Get.dialog(
      AlertDialog(
        title: Text(TTexts.addSubcategory.tr),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  validator: (value) =>
                      TValidator.validateEmptyText(TTexts.name.tr, value),
                  decoration: const InputDecoration(
                    labelText: 'Subcategory Name',
                    prefixIcon: Icon(Iconsax.category),
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    prefixIcon: Icon(Iconsax.text),
                    alignLabelWithHint: true,
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
                Obx(
                  () => SwitchListTile(
                    title: Text(TTexts.activeStatus.tr),
                    value: isActive.value,
                    onChanged: (value) => isActive.value = value,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(TTexts.cancel.tr),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                controller.addSubcategory(
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                  isActive.value,
                );
                Get.back();
              }
            },
            child: Text(TTexts.add.tr),
          ),
        ],
      ),
    );
  }

  // Dialog to edit subcategory
  void _showEditSubcategoryDialog(
    BuildContext context,
    CreateCategoryController controller,
    int index,
    CategoryModel subcategory,
  ) {
    final nameController = TextEditingController(text: subcategory.name);
    final descriptionController =
        TextEditingController(text: subcategory.description);
    final formKey = GlobalKey<FormState>();
    final RxBool isActive = subcategory.isActive.obs;

    Get.dialog(
      AlertDialog(
        title: Text(TTexts.editSubcategory.tr),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  validator: (value) =>
                      TValidator.validateEmptyText(TTexts.name.tr, value),
                  decoration: const InputDecoration(
                    labelText: 'Subcategory Name',
                    prefixIcon: Icon(Iconsax.category),
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    prefixIcon: Icon(Iconsax.text),
                    alignLabelWithHint: true,
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwInputFields),
                Obx(
                  () => SwitchListTile(
                    title: Text(TTexts.activeStatus.tr),
                    value: isActive.value,
                    onChanged: (value) => isActive.value = value,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(TTexts.cancel.tr),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                controller.updateSubcategory(
                  index,
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                  isActive.value,
                );
                Get.back();
              }
            },
            child: Text(TTexts.update.tr),
          ),
        ],
      ),
    );
  }
}
