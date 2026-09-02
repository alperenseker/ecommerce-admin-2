import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/product/edit_product_controller.dart';

/// Ürünün **şirketi** — düzenleme ekranında **salt okunur** (Faz 2 / Faz 23).
///
/// `products.erpsource` 1C'nin alanıdır: panel onu yazmaz, `PUT` gövdesine
/// (`toUpdateJson`) hiç girmez. Burada yalnız gösteriliyor, çünkü ürünün hangi
/// şirkete ait olduğu fiyatını, gideceği 1C'yi ve hangi adminin göreceğini
/// belirliyor — düzenleyen kişi bunu bilmeli.
class ProductErpSourceWidget extends StatelessWidget {
  const ProductErpSourceWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = EditProductController.instance;
    final scope = AppScopeController.instance;

    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(
              text: TTexts.scopeCompany.tr, icon: Icons.apartment),
          SizedBox(height: TSizes().spaceBtwItems),
          Obx(() {
            final code = controller.product.value.erpSource;
            if (code == null || code.isEmpty) {
              return Text(
                TTexts.orderLegacyNoCompany.tr,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium!
                    .apply(color: TColors().darkGrey),
              );
            }
            return Align(
              alignment: Alignment.centerLeft,
              child: scope.sourceChip(code),
            );
          }),
          SizedBox(height: TSizes().spaceBtwItems),
          Text(
            TTexts.productErpSourceReadOnly.tr,
            style: Theme.of(context)
                .textTheme
                .bodySmall!
                .apply(color: TColors().darkGrey),
          ),
        ],
      ),
    );
  }
}
