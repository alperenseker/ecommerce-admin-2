import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/bulk_sale/bulk_sale_detail_controller.dart';
import '../../../../models/bulk_sale_model.dart';
import 'add_products_dialog.dart';
import 'quantity_field.dart';

/// Gruptaki ürünler: sıra, adet, çıkarma.
class BulkSaleProducts extends StatelessWidget {
  const BulkSaleProducts({super.key, required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final controller = BulkSaleDetailController.instance;

    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TSizes().spaceBtwItems,
              runSpacing: TSizes().spaceBtwItems / 2,
              children: [
                TTextWithIcon(
                    text: '${TTexts.bulkSaleProducts.tr} (${controller.items.length})',
                    icon: Iconsax.box),
                if (canEdit)
                  ElevatedButton.icon(
                    onPressed: () => showAddBulkProductsDialog(context),
                    icon: const Icon(Iconsax.add),
                    label: Text(TTexts.bulkSaleAddProducts.tr),
                  ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems / 2),
            Text(TTexts.bulkSaleProductsHint.tr, style: Theme.of(context).textTheme.bodySmall),
            SizedBox(height: TSizes().spaceBtwItems),
            if (controller.items.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: TSizes().spaceBtwSections),
                child: Text(TTexts.bulkSaleNoProducts.tr),
              ),
            for (final (index, item) in controller.items.indexed) ...[
              if (index > 0) const Divider(height: 1),
              _BulkProductRow(
                key: ValueKey(item.productId),
                item: item,
                isFirst: index == 0,
                isLast: index == controller.items.length - 1,
                canEdit: canEdit,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BulkProductRow extends StatelessWidget {
  const _BulkProductRow({
    super.key,
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.canEdit,
  });

  final BulkSaleItemModel item;
  final bool isFirst;
  final bool isLast;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final controller = BulkSaleDetailController.instance;

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BulkQuantityField(
          item: item,
          onChanged: canEdit ? (value) => controller.setQuantity(item, value) : null,
        ),
        if (canEdit)
          IconButton(
            tooltip: TTexts.bulkSaleRemoveProduct.tr,
            icon: const Icon(Iconsax.trash, color: Colors.red),
            onPressed: () => controller.removeItem(item),
          ),
      ],
    );

    final product = Row(
      children: [
        if (canEdit)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _moveButton(Iconsax.arrow_up_3, isFirst ? null : () => controller.moveItem(item, -1)),
              _moveButton(Iconsax.arrow_down, isLast ? null : () => controller.moveItem(item, 1)),
            ],
          ),
        SizedBox(width: TSizes().sm),
        (item.mainImage ?? '').isNotEmpty
            ? TNetworkThumb(url: item.mainImage!)
            : const TImage(
                width: 56, height: 56, image: TImages.defaultImage, imageType: ImageType.asset),
        SizedBox(width: TSizes().spaceBtwItems),
        Expanded(child: _details(context)),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: TSizes().sm),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 640
            ? Row(children: [Expanded(child: product), controls])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [product, controls],
              ),
      ),
    );
  }

  Widget _moveButton(IconData icon, VoidCallback? onPressed) => IconButton(
        icon: Icon(icon, size: 18),
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
      );

  Widget _details(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasRule = item.minQty > 1 || item.step > 1;

    final facts = [
      if ((item.sku ?? '').isNotEmpty) item.sku!,
      if ((item.salesUnitName ?? '').isNotEmpty) item.salesUnitName!,
      if (hasRule)
        TTexts.bulkSaleQuantityRule
            .trParams({'min': '${item.minQty}', 'step': '${item.step}'}),
      '${TTexts.stock.tr}: ${item.stockAmount}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.titleLarge),
        SizedBox(height: TSizes().xs),
        Wrap(
          spacing: TSizes().sm,
          runSpacing: TSizes().xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (AppScopeController.instance.showsMultipleSources)
              AppScopeController.instance.sourceChip(item.erpSource, compact: true),
            Text(facts.join(' · '), style: textTheme.bodySmall),
            if (!item.isVisible)
              Tooltip(
                message: TTexts.bulkSaleHiddenProductHint.tr,
                child: Text(
                  TTexts.bulkSaleHiddenProduct.tr,
                  style: textTheme.labelMedium!.apply(color: Colors.orange.shade800),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
