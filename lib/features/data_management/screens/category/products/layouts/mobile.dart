import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../widgets/category_products_panel.dart';
import '../widgets/category_tree_panel.dart';

class CategoryProductsMobileScreen extends StatelessWidget {
  const CategoryProductsMobileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Breadcrumbs
            TBreadcrumbsWithHeading(
              iconData: Iconsax.category,
              heading: TTexts.sidebarCategoryProducts.tr,
              breadcrumbItems: [TTexts.sidebarCategoryProducts.tr],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // Body: üstte kategori ağacı, altta seçili kategorinin ürünleri
            const SizedBox(height: 260, child: CategoryTreePanel()),
            SizedBox(height: TSizes().spaceBtwItems),
            const Expanded(child: CategoryProductsPanel()),
          ],
        ),
      ),
    );
  }
}
