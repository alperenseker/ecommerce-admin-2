import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:convert';

import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';

class OrderBillingAddressWidget extends StatelessWidget {
  const OrderBillingAddressWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;

    return TContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text: TTexts.billingAddress.tr, icon: Iconsax.home),
          SizedBox(height: TSizes().spaceBtwItems),
          Obx(
            () {
              // Billing address kontrolü
              final hasBillingAddress = controller.order.value.billingAddress != null;
              final billingSnapshot = controller.order.value.billingAddressSnapshot;
              
              // Eğer billingAddress objesi varsa onu kullan
              if (hasBillingAddress) {
                final address = controller.order.value.billingAddress!;
                return TContainer(
                  backgroundColor: TColors().lightBackground,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        address.title,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1
                      ),
                      Text(
                        '${address.addressLine1}, ${address.city}, ${address.country} ${address.postalCode}',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 3
                      ),
                      if (address.phone.isNotEmpty)
                        Text(
                          address.phone,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1
                        ),
                    ],
                  ),
                );
              }
              
              // Eğer snapshot varsa onu parse et
              if (billingSnapshot != null && billingSnapshot.isNotEmpty) {
                try {
                  final addressData = jsonDecode(billingSnapshot);
                  return TContainer(
                    backgroundColor: TColors().lightBackground,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          addressData['name'] ?? 'N/A',
                          style: Theme.of(context).textTheme.titleLarge,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1
                        ),
                        Text(
                          '${addressData['street'] ?? ''}, ${addressData['city'] ?? ''}, ${addressData['state'] ?? ''} ${addressData['postalCode'] ?? ''}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 3
                        ),
                        if (addressData['phoneNumber'] != null)
                          Text(
                            addressData['phoneNumber'],
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1
                          ),
                      ],
                    ),
                  );
                } catch (e) {
                  // JSON parse hatası
                }
              }
              
              // Eğer shipping ile aynıysa
              return TContainer(
                backgroundColor: TColors().lightBackground,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        TTexts.billingAddressSameAsShipping.tr,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}