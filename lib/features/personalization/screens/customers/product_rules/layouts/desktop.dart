import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../widgets/rules_header.dart';
import '../widgets/rules_table.dart';
import '../widgets/rules_toolbar.dart';

class CustomerProductRulesDesktopScreen extends StatelessWidget {
  const CustomerProductRulesDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() => TBreadcrumbsWithHeading(
                    returnToPreviousScreen: true,
                    iconData: Iconsax.tag,
                    heading: controller.customerName.value.isEmpty
                        ? TTexts.customerRulesTitle.tr
                        : '${TTexts.customerRulesTitle.tr} — ${controller.customerName.value}',
                    breadcrumbItems: [TRoutes.customers, TTexts.customerRulesTitle.tr],
                  )),
              SizedBox(height: TSizes().spaceBtwSections),
              const CustomerRulesHeader(),
              SizedBox(height: TSizes().spaceBtwItems),
              const CustomerRulesToolbar(),
              SizedBox(height: TSizes().spaceBtwItems),
              const CustomerRulesTable(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Kaydedilmemiş değişiklikler atılsın mı?" — şirket değiştirme ve Excel
/// uygulaması öncesi aynı soru.
void confirmDiscard({required VoidCallback onDiscard}) {
  Get.defaultDialog(
    title: TTexts.customerRulesUnsavedTitle.tr,
    middleText: TTexts.customerRulesUnsavedBody.tr,
    textConfirm: TTexts.customerRulesDiscard.tr,
    textCancel: TTexts.cancel.tr,
    onConfirm: () {
      Get.back();
      onDiscard();
    },
  );
}
