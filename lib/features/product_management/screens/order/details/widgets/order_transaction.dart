import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';
import 'package:intl/intl.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderTransaction extends StatelessWidget {
  const OrderTransaction({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;
    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TTextWithIcon(
              text: '${TTexts.orderTransaction.tr} (${controller.order.value.paymentMethod?.toUpperCase() ?? 'UNKNOWN'})', 
              icon: Iconsax.transaction_minus
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Faz 22 — ödeme GRUBA ait (K3): tek çekim yapılıyor, her sipariş
            // kendi payı kadar `payments` satırı alıyor. Aşağıdaki tutar bu
            // siparişin payıdır, grup toplamı DEĞİLDİR.
            //
            // Grup toplamı burada bilerek gösterilmiyor: API kardeş
            // siparişlerin tutarını döndürmüyor (izolasyon matrisi), yalnız
            // grupta kaç sipariş olduğunu söylüyor.
            Obx(() {
              final order = controller.order.value;
              if (!order.isPartOfMultiOrderGroup) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Iconsax.info_circle, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        TTexts.orderGroupOrderCount
                            .trParams({'count': '${order.groupOrderCount}'}),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: TSizes().spaceBtwItems),

            // Adjust as per your needs
            if (TDeviceUtils.isDesktopScreen(context))
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TTexts.status.tr, style: Theme.of(context).textTheme.labelMedium),
                        Obx(() => Text(
                          controller.order.value.paymentStatus?.toUpperCase() ?? 'PENDING',
                          style: Theme.of(context).textTheme.bodyLarge
                        )),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TTexts.paymentMethodId.tr, style: Theme.of(context).textTheme.labelMedium),
                        Obx(() => Text(
                          controller.order.value.paymentMethod ?? 'N/A',
                          style: Theme.of(context).textTheme.bodyLarge
                        )),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TTexts.date.tr, style: Theme.of(context).textTheme.labelMedium),
                        Obx(() => Text(
                          controller.order.value.paidAt != null
                              ? DateFormat('dd MMM yyyy').format(controller.order.value.paidAt!)
                              : DateFormat('dd MMM yyyy').format(controller.order.value.createdAt),
                          style: Theme.of(context).textTheme.bodyLarge
                        )),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Obx(() => Text(
                          controller.order.value.isPartOfMultiOrderGroup
                              ? TTexts.orderShareOfGroup.tr
                              : TTexts.total.tr,
                          style: Theme.of(context).textTheme.labelMedium,
                        )),
                        Obx(() => Text(
                          AppCurrency.format(controller.order.value.totalAmount),
                          style: Theme.of(context).textTheme.bodyLarge
                        )),
                      ],
                    ),
                  ),
                ],
              )
            else
              Column(
                spacing: TSizes().spaceBtwItems,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.status.tr, style: Theme.of(context).textTheme.labelMedium),
                      Obx(() => Text(
                        controller.order.value.paymentStatus?.toUpperCase() ?? 'PENDING',
                        style: Theme.of(context).textTheme.bodyLarge
                      )),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.paymentMethodId.tr, style: Theme.of(context).textTheme.labelMedium),
                      Obx(() => Text(
                        controller.order.value.paymentMethod ?? 'N/A',
                        style: Theme.of(context).textTheme.bodyLarge
                      )),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(TTexts.date.tr, style: Theme.of(context).textTheme.labelMedium),
                      Obx(() => Text(
                        controller.order.value.paidAt != null
                            ? DateFormat('dd MMM yyyy').format(controller.order.value.paidAt!)
                            : DateFormat('dd MMM yyyy').format(controller.order.value.createdAt),
                        style: Theme.of(context).textTheme.bodyLarge
                      )),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() => Text(
                        controller.order.value.isPartOfMultiOrderGroup
                            ? TTexts.orderShareOfGroup.tr
                            : TTexts.total.tr,
                        style: Theme.of(context).textTheme.labelMedium,
                      )),
                      Obx(() => Text(
                        AppCurrency.format(controller.order.value.totalAmount),
                        style: Theme.of(context).textTheme.bodyLarge
                      )),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}