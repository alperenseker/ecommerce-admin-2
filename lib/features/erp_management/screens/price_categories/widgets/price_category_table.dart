import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/price_category_controller.dart';
import '../../../models/price_category_model.dart';

/// Seçili şirketin fiyat listeleri.
///
/// 1C adı ve kod **salt okunur** (sahibi 1C); görünen ad, görünürlük ve sıra
/// panelden düzenlenir. 1C'de silinmiş kategoriler **soluk** gösterilir ve
/// listeden kaybolmaz — `pricedata` anahtarları hâlâ onlara işaret ediyor olabilir.
class PriceCategoryTable extends StatelessWidget {
  const PriceCategoryTable({super.key, required this.controller});

  final PriceCategoryController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loading.value) {
        return const TAnimationLoader();
      }

      if (controller.categories.isEmpty) {
        return TContainer(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Text(TTexts.priceCategoriesEmpty.tr),
        );
      }

      return TContainer(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (controller.inactiveCount > 0) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Iconsax.info_circle, size: 16, color: TColors().warning),
                  SizedBox(width: TSizes().spaceBtwItems / 2),
                  Expanded(
                    child: Text(
                      '${TTexts.priceCategoriesDeletedInErp.tr} (${controller.inactiveCount})',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall!
                          .apply(color: TColors().warning),
                    ),
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
            ],
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 900),
                child: DataTable(
                  columnSpacing: TSizes().spaceBtwItems,
                  columns: [
                    DataColumn(label: Text(TTexts.priceCategoryOnecName.tr)),
                    DataColumn(label: Text(TTexts.priceCategoryCode.tr)),
                    DataColumn(label: Text(TTexts.priceCategoryDisplayName.tr)),
                    DataColumn(label: Text(TTexts.priceCategoryCurrency.tr)),
                    DataColumn(label: Text(TTexts.priceCategoryVisible.tr)),
                    DataColumn(label: Text(TTexts.priceCategorySortOrder.tr)),
                    DataColumn(label: Text(TTexts.edit.tr)),
                  ],
                  rows: controller.categories
                      .map((category) => _row(context, category))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  DataRow _row(BuildContext context, PriceCategoryModel category) {
    // 1C'de silinmiş kategori soluk; düzenlenebilir kalıyor çünkü görünen adı
    // hâlâ eski siparişlerde/atamalarda okunuyor.
    final color = category.isActive ? null : TColors().darkGrey;
    final style = Theme.of(context).textTheme.bodyMedium!.apply(color: color);

    return DataRow(
      cells: [
        DataCell(
          Row(
            children: [
              if (!category.isActive) ...[
                Icon(Iconsax.trash, size: 14, color: TColors().darkGrey),
                SizedBox(width: TSizes().xs),
              ],
              // 1C adı sondaki boşluklar dahil ham hâliyle gösteriliyor;
              // kiril/latin harf farkı gözle ayırt edilemediği için
              // yanına kod da yazılıyor.
              Flexible(child: Text(category.onecName, style: style)),
            ],
          ),
        ),
        DataCell(Text(category.code, style: style)),
        DataCell(Text(category.displayName, style: style)),
        DataCell(Text(category.currency, style: style)),
        DataCell(
          Obx(
            () => Switch(
              value: category.isVisible,
              onChanged: controller.saving.value
                  ? null
                  : (value) => controller.toggleVisibility(category, value),
            ),
          ),
        ),
        DataCell(Text(category.sortOrder.toString(), style: style)),
        DataCell(
          IconButton(
            icon: const Icon(Iconsax.edit, size: 18),
            tooltip: TTexts.edit.tr,
            onPressed: () => controller.openEditDialog(context, category),
          ),
        ),
      ],
    );
  }
}
