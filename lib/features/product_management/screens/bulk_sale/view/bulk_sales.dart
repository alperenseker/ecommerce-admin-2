import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../common/widgets/layouts/templates/site_layout.dart';
import '../../../../../utils/constants/text_strings.dart';
import 'widgets/table.dart';

/// FAZ 49 — toplu satış grupları.
class BulkSalesScreen extends StatelessWidget {
  const BulkSalesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const TSiteTemplate(desktop: _BulkSalesBody(), mobile: _BulkSalesBody());
}

class _BulkSalesBody extends StatelessWidget {
  const _BulkSalesBody();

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
                iconData: Iconsax.bag_2,
                heading: TTexts.bulkSales.tr,
                breadcrumbItems: [TTexts.bulkSales.tr],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              Text(TTexts.bulkSalesHint.tr, style: Theme.of(context).textTheme.bodyMedium),
              SizedBox(height: TSizes().spaceBtwSections),
              const BulkSalesTable(),
            ],
          ),
        ),
      ),
    );
  }
}
