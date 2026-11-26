import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../routes/routes.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../widgets/suggestions_table.dart';
import '../widgets/suggestions_toolbar.dart';

class SalesUnitSuggestionsDesktopScreen extends StatelessWidget {
  const SalesUnitSuggestionsDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TBreadcrumbsWithHeading(
                iconData: Iconsax.magic_star,
                heading: TTexts.salesUnitSuggestionsTitle.tr,
                breadcrumbItems: [
                  TRoutes.products,
                  TTexts.salesUnitSuggestionsTitle.tr,
                ],
              ),
              SizedBox(height: TSizes().spaceBtwSections),
              const SalesUnitSuggestionsToolbar(),
              SizedBox(height: TSizes().spaceBtwItems),
              const SalesUnitSuggestionsTable(),
            ],
          ),
        ),
      ),
    );
  }
}
