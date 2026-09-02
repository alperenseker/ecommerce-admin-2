import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';
//import '../../../../../../utils/constants/image_strings.dart';
import '../../../../controllers/category/category_controller.dart';
import '../../../../controllers/category/edit_category_controller.dart';
import '../../../../models/category_model.dart';

class EditCategoryForm extends StatelessWidget {
  const EditCategoryForm({super.key});

  @override
  Widget build(BuildContext context) {
    final editController = Get.put(EditCategoryController());
    Get.put(CategoryController());

    // return Obx(
    //   () => TFormContainer(
    //     isLoading: editController.isLoading.value,
    //     padding: EdgeInsets.all(TSizes().defaultSpace),
    //     child: Form(
    //       key: editController.formKey,
    //       child: Column(
    return Form(
      key: editController.formKey,
      child: Obx(
        () => TFormContainer(
          isLoading: editController.isLoading.value,
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Heading
              SizedBox(height: TSizes().sm),
              const TTextWithIcon(
                  text: 'Update Category', icon: Iconsax.category_2),
              SizedBox(height: TSizes().spaceBtwSections),

              // Name Text Field
              TextFormField(
                controller: editController.name,
                validator: (value) =>
                    TValidator.validateEmptyText(TTexts.name.tr, value),
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  prefixIcon: Icon(Iconsax.category),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // Description Text Field
              TextFormField(
                controller: editController.description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Iconsax.text),
                  alignLabelWithHint: true,
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // // Image Uploader & Featured Checkbox
              // Obx(
              //   () => TImageUploader(
              //     width: 80,
              //     height: 80,
              //     image: editController.imageURL.value.isNotEmpty
              //         ? editController.imageURL.value
              //         : TImages.defaultImage,
              //     imageType: editController.imageURL.value.isNotEmpty
              //         ? ImageType.network
              //         : ImageType.asset,
              //     onIconButtonPressed: () => editController.pickImage(),
              //   ),
              // ),
              // SizedBox(height: TSizes().spaceBtwInputFields),

              // // Featured Checkbox
              // Obx(
              //   () => CheckboxMenuButton(
              //     value: editController.isFeatured.value,
              //     onChanged: (value) =>
              //         editController.isFeatured.value = value ?? false,
              //     child: Text(TTexts.featured.tr),
              //   ),
              // ),
              // SizedBox(height: TSizes().spaceBtwInputFields),

              // Status Switch
              Obx(
                () => SwitchListTile(
                  title: Text(TTexts.activeStatus.tr),
                  subtitle: Text(
                    editController.isActive.value
                        ? 'Category is active'
                        : 'Category is inactive',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: editController.isActive.value,
                  onChanged: (value) => editController.isActive.value = value,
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
                      '(${editController.subCategories.length})',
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
                () => editController.subCategories.isEmpty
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
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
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
                          itemCount: editController.subCategories.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final subcategory =
                                editController.subCategories[index];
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
                                      editController,
                                      index,
                                      subcategory,
                                    ),
                                  ),
                                  // Delete button
                                  IconButton(
                                    icon: const Icon(Iconsax.trash,
                                        size: 18, color: Colors.red),
                                    onPressed: () =>
                                        editController.removeSubcategory(index),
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
                    _showAddSubcategoryDialog(context, editController),
                icon: const Icon(Iconsax.add),
                label: Text(TTexts.addSubcategory.tr),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),

              SizedBox(height: TSizes().spaceBtwInputFields * 2),

              // Update Button
              Obx(
                () => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: editController.isLoading.value
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => editController
                                .updateCategory(editController.category.value),
                            child: Text(TTexts.updateCategory.tr),
                          ),
                        ),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),
            ],
          ),
        ),
      ),
    );
  }

  // Dialog to add subcategory
  void _showAddSubcategoryDialog(
      BuildContext context, EditCategoryController controller) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final RxBool isActive = true.obs;

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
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
    EditCategoryController controller,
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
        backgroundColor: Colors.white,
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
