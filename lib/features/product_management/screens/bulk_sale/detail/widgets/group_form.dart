import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/bulk_sale/bulk_sale_detail_controller.dart';

/// Grubun adı, açıklaması, sitedeki sırası ve yayın anahtarı.
class BulkSaleForm extends StatelessWidget {
  const BulkSaleForm({super.key, required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final controller = BulkSaleDetailController.instance;

    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: controller.nameField,
            enabled: canEdit,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: TTexts.bulkSaleName.tr,
              helperText: TTexts.bulkSaleNameHint.tr,
              prefixIcon: const Icon(Iconsax.bag_2),
            ),
          ),
          SizedBox(height: TSizes().spaceBtwInputFields),
          TextFormField(
            controller: controller.descriptionField,
            enabled: canEdit,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: TTexts.bulkSaleDescription.tr,
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(height: TSizes().spaceBtwInputFields),
          SizedBox(
            width: 260,
            child: TextFormField(
              controller: controller.sortOrderField,
              enabled: canEdit,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                labelText: TTexts.bulkSaleOrder.tr,
                helperText: TTexts.bulkSaleOrderHint.tr,
                helperMaxLines: 4,
              ),
            ),
          ),
          SizedBox(height: TSizes().spaceBtwItems),
          Obx(
            () => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: controller.isActive.value,
              onChanged: canEdit ? (value) => controller.isActive.value = value : null,
              title: Text(TTexts.bulkSaleActive.tr),
              subtitle: Text(TTexts.bulkSaleActiveHint.tr),
            ),
          ),
        ],
      ),
    );
  }
}
