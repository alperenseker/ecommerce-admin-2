import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../common/widgets/layouts/templates/site_layout.dart';
import '../../../../../routes/routes.dart';
import '../../../../../utils/constants/enums.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../../../../role_management/controllers/role/role_controller.dart';
import '../../../controllers/bulk_sale/bulk_sale_detail_controller.dart';
import 'widgets/group_form.dart';
import 'widgets/group_products.dart';

/// FAZ 49 — toplu satış grubunu açma ve düzenleme (aynı ekran).
class BulkSaleDetailScreen extends StatelessWidget {
  const BulkSaleDetailScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const TSiteTemplate(desktop: _BulkSaleDetailBody(), mobile: _BulkSaleDetailBody());
}

class _BulkSaleDetailBody extends StatelessWidget {
  const _BulkSaleDetailBody();

  @override
  Widget build(BuildContext context) {
    final controller = BulkSaleDetailController.instance;
    final title = controller.isNew ? TTexts.bulkSaleCreate.tr : TTexts.bulkSaleEdit.tr;

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TBreadcrumbsWithHeading(
                returnToPreviousScreen: true,
                iconData: Iconsax.bag_2,
                heading: title,
                breadcrumbItems: [TRoutes.bulkSales, title],
              ),
              SizedBox(height: TSizes().spaceBtwSections),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Burada (Obx içinde) okunur: sayfa adresten açılınca izinler
                // sayfadan sonra gelir.
                final canEdit =
                    RoleController.instance.checkUserPermission(Permission.updateProducts);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BulkSaleForm(canEdit: canEdit),
                    SizedBox(height: TSizes().spaceBtwSections),
                    BulkSaleProducts(canEdit: canEdit),
                    if (canEdit) ...[
                      SizedBox(height: TSizes().spaceBtwSections),
                      SizedBox(
                        width: 240,
                        child: ElevatedButton(
                          onPressed: controller.save,
                          child: Text(TTexts.save.tr),
                        ),
                      ),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
