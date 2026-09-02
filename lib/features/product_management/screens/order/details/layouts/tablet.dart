import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';


import 'package:t_utils/t_utils.dart';
//import '../../../../../../routes/routes.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/order/order_detail_controller.dart';
import '../widgets/order_billing_address.dart';
import '../widgets/order_customer.dart';
import '../widgets/order_free_edit.dart';
import '../widgets/order_info.dart';
import '../widgets/order_items.dart';
import '../widgets/order_shipping_address.dart';
import '../widgets/order_scope_headline.dart';
import '../widgets/order_status.dart';
import '../widgets/order_transaction.dart';

class TabletScreen extends StatelessWidget {
  const TabletScreen({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final controller = OrderDetailController.instance;
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Breadcrumbs
              Obx(
                () => TBreadcrumbsWithHeading(
                  returnToPreviousScreen: true,
                  heading: 'Order ${controller.order.value.displayNumber} Details',
                  subHeading:
                  '${TTexts.paymentStatusIs.tr.replaceAll('{status}', controller.order.value.paymentStatus != null ? controller.order.value.paymentStatus![0].toUpperCase() + controller.order.value.paymentStatus!.substring(1) : 'Unknown')}'
                      '${TTexts.orderPlacedOn.tr.replaceAll('{date}', DateFormat('dd MMM yyyy').format(controller.order.value.createdAt))}',
                  breadcrumbItems: [TTexts.orders.tr, TTexts.orderDetails.tr],
                ),
              ),
              SizedBox(height: TSizes().spaceBtwItems),

              // Faz 22 — siparişin şirketi ve grubu, başlığın hemen altında.
              const OrderScopeHeadline(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Body
              const OrderInfo(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Items
              const OrderItems(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Transactions
              const OrderTransaction(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Status Info
              const OrderStatusWidget(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Free Edit (only visible when pending)
              const OrderFreeEditWidget(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Retailer Info
              // const OrderRetailerWidget(),
              // SizedBox(height: TSizes().spaceBtwSections),

              // Customer Info
              const OrderCustomerWidget(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Shipping Info
              const OrderShippingAddressWidget(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Billing Info
              const OrderBillingAddressWidget(),
              SizedBox(height: TSizes().spaceBtwSections),
            ],
          ),
        ),
      ),
    );
  }
}
