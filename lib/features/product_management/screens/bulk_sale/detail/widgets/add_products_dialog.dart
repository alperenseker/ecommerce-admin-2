import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/bulk_sale/bulk_sale_detail_controller.dart';
import '../../../variant_group/widgets/product_picker_list.dart';

/// Ürün arama penceresi: işaretlenen ürün hemen gruba girer, işareti
/// kaldırılan çıkar. Arama yenilense de önceki seçimler durur.
void showAddBulkProductsDialog(BuildContext context) {
  final controller = BulkSaleDetailController.instance;
  controller.resetPicker();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(text: TTexts.bulkSaleAddProducts.tr, icon: Iconsax.add_circle),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: ProductPickerList(
            searchField: controller.searchField,
            searchLoader: controller.searchLoader,
            searchResults: controller.searchResults,
            isSelected: controller.isInGroup,
            onToggle: controller.toggleProduct,
            onSearch: controller.searchProducts,
          ),
        ),
      ),
      actions: [
        Obx(
          () => ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('${TTexts.done.tr} (${controller.items.length})'),
          ),
        ),
      ],
    ),
  );
}
