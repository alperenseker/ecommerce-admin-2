import 'package:flutter/material.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/currency.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:convert';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderItems extends StatelessWidget {
  const OrderItems({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text: TTexts.orderItems.tr, icon: Iconsax.receipt_item),
          SizedBox(height: TSizes().spaceBtwSections),

          // Items
          Row(
            children: [
              Expanded(child: Text(TTexts.items.tr, style: Theme.of(context).textTheme.titleSmall!.apply(letterSpacingDelta: 1.2))),
              if (TDeviceUtils.isDesktopScreen(context))
                SizedBox(width: 100, child: Text(TTexts.price.tr, style: Theme.of(context).textTheme.titleSmall!.apply(letterSpacingDelta: 1.2))),
              if (TDeviceUtils.isDesktopScreen(context))
                SizedBox(width: 70, child: Text(TTexts.qty.tr, style: Theme.of(context).textTheme.titleSmall!.apply(letterSpacingDelta: 1.2))),
              SizedBox(
                width: TDeviceUtils.isDesktopScreen(context) ? 100 : null,
                child: Text(TTexts.total.tr, style: Theme.of(context).textTheme.titleSmall!.apply(letterSpacingDelta: 1.2)),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwSections),

          Obx(
            () => ListView.separated(
              shrinkWrap: true,
              itemCount: controller.order.value.items.length,
              physics: const NeverScrollableScrollPhysics(),
              separatorBuilder: (_, __) => Column(
                children: [
                  SizedBox(height: TSizes().spaceBtwItems / 2),
                  Divider(color: TColors().lightBackground),
                  SizedBox(height: TSizes().spaceBtwItems / 2),
                ],
              ),
              itemBuilder: (_, index) {
                final item = controller.order.value.items[index];
                
                // Parse product snapshot
                Map<String, dynamic> productData = {};
                try {
                  productData = jsonDecode(item.productSnapshot);
                } catch (e) {
                  productData = {};
                }
                
                final productName = productData['name'] ?? productData['title'] ?? 'Unknown Product';
                final productImage = productData['mainImage'];
                
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TImage(
                                backgroundColor: TColors().lightBackground,
                                imageType: productImage != null ? ImageType.network : ImageType.asset,
                                image: productImage ?? TImages.defaultImage,
                              ),
                              SizedBox(width: TSizes().spaceBtwItems),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      productName,
                                      style: Theme.of(context).textTheme.titleMedium,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                    Text(
                                      'VAT: ${item.vatRate}%',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (!TDeviceUtils.isDesktopScreen(context)) SizedBox(height: TSizes().spaceBtwItems / 2),
                          if (!TDeviceUtils.isDesktopScreen(context))
                            Row(
                              children: [
                                Row(
                                  children: [
                                    Text(TTexts.priceLabel.tr),
                                    Text(
                                      AppCurrency.format(item.unitPrice),
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                                SizedBox(width: TSizes().spaceBtwItems),
                                Row(
                                  children: [
                                    Text(TTexts.quantityLabel.tr),
                                    Text(item.quantity.toString(), style: Theme.of(context).textTheme.titleMedium),
                                  ],
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    SizedBox(width: TSizes().spaceBtwItems),

                    /// Show Only on Desktop
                    if (TDeviceUtils.isDesktopScreen(context))
                      SizedBox(
                        width: 100,
                        child: Text(
                          AppCurrency.format(item.unitPrice),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),

                    if (TDeviceUtils.isDesktopScreen(context))
                      SizedBox(
                        width: 70,
                        child: Text(item.quantity.toString(), style: Theme.of(context).textTheme.bodyLarge),
                      ),

                    SizedBox(
                      width: TDeviceUtils.isDesktopScreen(context) ? 100 : null,
                      child: Text(AppCurrency.format(item.totalPrice), style: Theme.of(context).textTheme.titleLarge),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(height: TSizes().spaceBtwSections),

          // Items Total
          Obx(
            () => TContainer(
              padding: EdgeInsets.all(TSizes().defaultSpace),
              backgroundColor: TColors().lightBackground,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(TTexts.subtotal.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(AppCurrency.format(controller.order.value.subtotal),
                          style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                  if (controller.order.value.discountAmount > 0) ...[
                    SizedBox(height: TSizes().spaceBtwItems),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(TTexts.couponDiscount.tr, style: Theme.of(context).textTheme.titleLarge),
                            if (controller.order.value.couponCode != null && controller.order.value.couponCode!.isNotEmpty)
                              TContainer(
                                backgroundColor: TColors().primary.withValues(alpha: 0.3),
                                padding: EdgeInsets.symmetric(vertical: TSizes().sm / 2, horizontal: TSizes().sm),
                                child: Text(controller.order.value.couponCode!.toUpperCase(),
                                    style: Theme.of(context).textTheme.labelLarge),
                              ),
                          ],
                        ),
                        Text('-\${AppCurrency.format(controller.order.value.discountAmount)}', style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ],
                  SizedBox(height: TSizes().spaceBtwItems),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(TTexts.shipping.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        AppCurrency.format(controller.order.value.shippingCost),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(TTexts.vat.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        AppCurrency.format(controller.order.value.totalVat),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),
                  const Divider(),
                  SizedBox(height: TSizes().spaceBtwItems),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(TTexts.total.tr, style: Theme.of(context).textTheme.titleLarge),
                      Text(AppCurrency.format(controller.order.value.totalAmount),
                          style: Theme.of(context).textTheme.titleLarge),
                    ],
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}