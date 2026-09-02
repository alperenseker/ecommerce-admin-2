import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/erp_source_controller.dart';
import '../widgets/erp_source_list.dart';
import '../widgets/global_settings_card.dart';

class ErpSourcesDesktopScreen extends StatelessWidget {
  const ErpSourcesDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ErpSourceController());

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TBreadcrumbsWithHeading(
                iconData: Iconsax.buildings_2,
                heading: TTexts.sidebarErpSources.tr,
                breadcrumbItems: [TTexts.sidebarErpSources.tr],
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              // Genel ayarlar kartı en üstte: fiyat ve senkron zaten burada
              // yönetiliyor, ayrı ekran açılmadı.
              GlobalSettingsCard(controller: controller),
              SizedBox(height: TSizes().spaceBtwSections),

              ErpSourceList(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}
