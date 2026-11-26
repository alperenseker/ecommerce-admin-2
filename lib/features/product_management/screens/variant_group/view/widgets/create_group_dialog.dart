import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/variant_group/variant_group_controller.dart';
import '../../widgets/product_picker_list.dart';

/// Opens the "create variant group" dialog.
void showCreateVariantGroupDialog(BuildContext context) {
  final controller = VariantGroupController.instance;
  controller.resetCreateDialog();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(text: TTexts.variantGroupCreate.tr, icon: Iconsax.hierarchy),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Auto-suggested sibling variants (appears after the first pick)
              SuggestedVariantsSection(
                loading: controller.createSuggestionsLoading,
                suggestions: controller.createSuggestions,
                isSelected: controller.isSelectedForCreate,
                onToggle: controller.toggleCreateSelection,
              ),

              // Manual search & pick products
              ProductPickerList(
                searchField: controller.createSearchField,
                searchLoader: controller.createSearchLoader,
                searchResults: controller.createSearchResults,
                isSelected: controller.isSelectedForCreate,
                onToggle: controller.toggleCreateSelection,
                onSearch: controller.searchPickerProducts,
              ),

              SizedBox(height: TSizes().spaceBtwItems),
              const Divider(),
              SizedBox(height: TSizes().spaceBtwItems),

              // Selected products; radio chooses the group parent
              Obx(() {
                if (controller.createSelected.isEmpty) {
                  return Text(TTexts.variantGroupMinTwoMembers.tr,
                      style: Theme.of(dialogContext).textTheme.labelMedium);
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TTextWithIcon(
                        text:
                            '${TTexts.variantSelectedProducts.tr} (${controller.createSelected.length})',
                        icon: Iconsax.tick_circle),
                    SizedBox(height: TSizes().spaceBtwItems / 2),
                    Text(TTexts.variantSelectParentNote.tr,
                        style: Theme.of(dialogContext).textTheme.labelMedium),
                    SizedBox(height: TSizes().spaceBtwItems / 2),
                    ...controller.createSelected.map(
                      (product) => Obx(
                        () => TContainer(
                          backgroundColor: TColors().grey,
                          padding: const EdgeInsets.all(0),
                          margin: EdgeInsets.only(bottom: TSizes().spaceBtwItems / 2),
                          child: ListTile(
                            leading: Radio<String>(
                              value: product.productId,
                              groupValue: controller.createParentId.value,
                              onChanged: (value) =>
                                  controller.createParentId.value = value ?? '',
                            ),
                            title: Text(product.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            // FAZ 37 — ambalaj (satış birimi) adı da görünsün.
                            subtitle: controller.createParentId.value == product.productId
                                ? Text(
                                    [
                                      TTexts.variantParent.tr,
                                      if ((product.salesUnitName ?? '').isNotEmpty)
                                        product.salesUnitName!,
                                    ].join(' · '),
                                    style: TextStyle(color: TColors().primary))
                                : (product.salesUnitName ?? '').isNotEmpty
                                    ? Text(product.salesUnitName!)
                                    : null,
                            trailing: IconButton(
                              tooltip: TTexts.variantRemoveFromSelection.tr,
                              icon: const Icon(Iconsax.close_circle),
                              onPressed: () => controller.toggleCreateSelection(product),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(TTexts.cancel.tr),
        ),
        Obx(
          () => ElevatedButton(
            onPressed: controller.createSelected.length < 2
                ? null
                : () async {
                    final created = await controller.submitCreateGroup();
                    if (created && dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
            child: Text(TTexts.variantGroupCreate.tr),
          ),
        ),
      ],
    ),
  );
}
