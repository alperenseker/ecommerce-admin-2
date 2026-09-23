import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../widgets/category_products_panel.dart';
import '../widgets/category_tree_panel.dart';

class CategoryProductsDesktopScreen extends StatelessWidget {
  const CategoryProductsDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Breadcrumbs
            TBreadcrumbsWithHeading(
              iconData: Iconsax.category,
              heading: TTexts.sidebarCategoryProducts.tr,
              breadcrumbItems: [TTexts.sidebarCategoryProducts.tr],
            ),
            SizedBox(height: TSizes().spaceBtwSections),

            // Body: solda kategori ağacı, sağda seçili kategorinin ürünleri
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(width: 340, child: CategoryTreePanel()),
                  SizedBox(width: TSizes().spaceBtwSections),
                  const Expanded(child: CategoryProductsPanel()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
