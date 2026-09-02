import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderInfo extends StatelessWidget {
  const OrderInfo({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text:TTexts.orderInformation.tr, icon: Iconsax.information),
          SizedBox(height: TSizes().spaceBtwSections),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TTexts.date.tr),
                    Obx(() => Text(DateFormat('dd MMM yyyy').format(controller.order.value.createdAt), style: Theme.of(context).textTheme.titleMedium)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TTexts.items.tr),
                    Obx(() => Text(TTexts.itemsCount.trParams({'count': '${controller.order.value.items.length}'}), style: Theme.of(context).textTheme.titleMedium)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TTexts.total.tr),
                    Obx(() => Text(AppCurrency.format(controller.order.value.totalAmount), style: Theme.of(context).textTheme.titleMedium)),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwItems),

          // 1C sipariş numarası. Faz 17'den beri **tek değer**; daha eski
          // kayıtlarda `fores:123|foral:456` biçimi görülebilir — ham metin
          // olarak gösteriliyor, ayrıştırılmıyor.
          Obx(() {
            final erpOrderId = controller.order.value.erpOrderId;
            final hasValue = (erpOrderId ?? '').trim().isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(TTexts.orderErpOrderId.tr,
                    style: Theme.of(context).textTheme.labelMedium),
                SelectableText(
                  hasValue ? erpOrderId!.trim() : TTexts.orderErpNotSent.tr,
                  style: hasValue
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
