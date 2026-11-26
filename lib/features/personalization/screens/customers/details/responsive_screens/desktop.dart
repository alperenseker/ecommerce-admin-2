import 'package:flutter/material.dart';
import 'package:get/get.dart';


import 'package:t_utils/t_utils.dart';
import '../../../../../../routes/routes.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_detail_controller.dart';
import '../widgets/customer_details_body.dart';

class DesktopScreen extends StatelessWidget {
  const DesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(CustomerDetailController());
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Breadcrumbs
              Obx(
                () => controller.isLoading.value
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TShimmer(width: 150, height: 25),
                          SizedBox(height: TSizes().spaceBtwItems),
                          TShimmer(width: 200, height: 25),
                        ],
                      )
                    : TBreadcrumbsWithHeading(
                        returnToPreviousScreen: true,
                        heading: controller.customer.value.fullName.isEmpty ? TTexts.customer.tr : controller.customer.value.fullName,
                        breadcrumbItems:  [TRoutes.customers,  TTexts.details.tr],
                      ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              // Body — iki sütun ya da (dar alanda) alt alta: CustomerDetailsBody
              const CustomerDetailsBody(),
            ],
          ),
        ),
      ),
    );
  }
}
