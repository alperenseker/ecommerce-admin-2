import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/order/order_detail_controller.dart';

/// Sipariş detayının başlık satırı (Faz 22): **sipariş numarası + şirket
/// rozeti + grup numarası**.
///
/// Grup numarası herkese gösterilir (API zaten döndürüyor), ama **kardeş
/// siparişlerin numarası, tutarı ve kalemleri gösterilmez** — API de onları
/// döndürmüyor (izolasyon matrisi). Grupta kaç sipariş olduğu yalnız
/// superAdmin'e yazılıyor: normal admin için "3 siparişten biri" bilgisi
/// başka şirketlerin varlığını işaret eder.
class OrderScopeHeadline extends StatelessWidget {
  const OrderScopeHeadline({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;
    final scope = AppScopeController.instance;

    return Obx(() {
      final order = controller.order.value;
      if (order.orderId.isEmpty) return const SizedBox.shrink();

      return Wrap(
        spacing: TSizes().spaceBtwItems,
        runSpacing: TSizes().sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(order.displayNumber, style: Theme.of(context).textTheme.titleLarge),
          scope.sourceChip(
            order.erpSourceId ?? order.erpSourceCode,
            fallback: TTexts.orderLegacyNoCompany.tr,
          ),
          if ((order.groupNumber ?? '').isNotEmpty)
            Text(
              scope.isSuperAdmin && order.isPartOfMultiOrderGroup
                  ? TTexts.orderGroupBadge.trParams({
                      'number': order.groupNumber ?? '',
                      'count': '${order.groupOrderCount}',
                    })
                  : '${TTexts.orderGroup.tr}: ${order.groupNumber}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
        ],
      );
    });
  }
}
