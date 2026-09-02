import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../widgets/table.dart';

class VariantGroupsDesktopScreen extends StatelessWidget {
  const VariantGroupsDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Breadcrumbs
              TBreadcrumbsWithHeading(
                  iconData: Iconsax.hierarchy,
                  heading: TTexts.variantGroups.tr,
                  breadcrumbItems: [TTexts.variantGroups.tr]),
              SizedBox(height: TSizes().spaceBtwSections),

              // Body
              const VariantGroupTable(),
            ],
          ),
        ),
      ),
    );
  }
}
