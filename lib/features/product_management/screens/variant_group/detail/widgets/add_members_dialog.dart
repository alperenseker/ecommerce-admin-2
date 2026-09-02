import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/variant_group/variant_group_detail_controller.dart';
import '../../widgets/product_picker_list.dart';

/// Opens the "add products to group" dialog.
void showAddMembersDialog(BuildContext context) {
  final controller = VariantGroupDetailController.instance;
  controller.resetAddDialog();
  // Auto-load suggested sibling variants (best-effort)
  controller.loadAddSuggestions();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(text: TTexts.variantAddProducts.tr, icon: Iconsax.add_circle),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Auto-suggested sibling variants
              SuggestedVariantsSection(
                loading: controller.addSuggestionsLoading,
                suggestions: controller.addSuggestions,
                isSelected: controller.isSelectedForAdd,
                onToggle: controller.toggleAddSelection,
              ),

              // Manual search & pick products
              ProductPickerList(
                searchField: controller.addSearchField,
                searchLoader: controller.addSearchLoader,
                searchResults: controller.addSearchResults,
                isSelected: controller.isSelectedForAdd,
                onToggle: controller.toggleAddSelection,
                onSearch: controller.searchPickerProducts,
              ),

              SizedBox(height: TSizes().spaceBtwItems),

              // Selected count + note (moved products leave their old groups)
              Obx(
                () => controller.addSelected.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Divider(),
                          SizedBox(height: TSizes().spaceBtwItems / 2),
                          TTextWithIcon(
                              text:
                                  '${TTexts.variantSelectedProducts.tr} (${controller.addSelected.length})',
                              icon: Iconsax.tick_circle),
                          SizedBox(height: TSizes().spaceBtwItems / 2),
                          Text(TTexts.variantAddProductsNote.tr,
                              style: Theme.of(dialogContext).textTheme.labelMedium),
                        ],
                      ),
              ),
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
            onPressed: controller.addSelected.isEmpty
                ? null
                : () async {
                    final added = await controller.submitAddMembers();
                    if (added && dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
            child: Text(TTexts.variantAddProducts.tr),
          ),
        ),
      ],
    ),
  );
}
