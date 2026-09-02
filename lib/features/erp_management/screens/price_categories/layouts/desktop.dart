import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/price_category_controller.dart';
import '../widgets/price_category_table.dart';

class PriceCategoriesDesktopScreen extends StatelessWidget {
  const PriceCategoriesDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(PriceCategoryController());

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TBreadcrumbsWithHeading(
                iconData: Iconsax.money_change,
                heading: TTexts.sidebarPriceCategories.tr,
                breadcrumbItems: [TTexts.sidebarPriceCategories.tr],
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              /// Şirket seçici — fiyat listesi şirkete aittir, ortak liste yok.
              TContainer(
                padding: EdgeInsets.all(TSizes().defaultSpace),
                child: Obx(
                  () => Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: controller.selectedSourceId.value.isEmpty
                              ? null
                              : controller.selectedSourceId.value,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: TTexts.erpSource.tr,
                            prefixIcon: const Icon(Iconsax.buildings_2),
                          ),
                          items: controller.sources
                              .map(
                                (source) => DropdownMenuItem(
                                  value: source.id,
                                  child: Text('${source.displayName}  ·  ${source.code}'),
                                ),
                              )
                              .toList(),
                          onChanged: controller.saving.value
                              ? null
                              : (value) {
                                  if (value != null) controller.selectSource(value);
                                },
                        ),
                      ),
                      SizedBox(width: TSizes().spaceBtwItems),
                      OutlinedButton.icon(
                        onPressed: controller.saving.value ? null : controller.refreshFromErp,
                        icon: const Icon(Iconsax.tag, size: 16),
                        label: Text(TTexts.refreshPriceCategoriesFromErp.tr),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              PriceCategoryTable(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}
