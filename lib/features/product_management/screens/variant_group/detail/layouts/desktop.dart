import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/variant_group/variant_group_detail_controller.dart';
import '../widgets/group_header.dart';
import '../widgets/members_table.dart';

class VariantGroupDetailDesktopScreen extends StatelessWidget {
  const VariantGroupDetailDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(VariantGroupDetailController());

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
                  iconData: Iconsax.hierarchy,
                  heading: controller.parentMember?.name ?? TTexts.variantGroupDetails.tr,
                  breadcrumbItems: [TRoutes.variantGroups, TTexts.variantGroupDetails.tr],
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              // Parent info + actions
              const VariantGroupHeader(),
              SizedBox(height: TSizes().spaceBtwSections),

              // Members
              const VariantGroupMembersTable(),
            ],
          ),
        ),
      ),
    );
  }
}
