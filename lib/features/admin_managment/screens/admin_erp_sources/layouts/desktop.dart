import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controller/admin_erp_source_controller.dart';
import '../widgets/admin_scope_list.dart';

class AdminErpSourcesDesktopScreen extends StatelessWidget {
  const AdminErpSourcesDesktopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AdminErpSourceController());

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TBreadcrumbsWithHeading(
                      iconData: Icons.apartment,
                      heading: TTexts.sidebarAdminScope.tr,
                      breadcrumbItems: [TTexts.sidebarAdminScope.tr],
                    ),
                  ),
                  Obx(
                    () => IconButton(
                      tooltip: TTexts.refresh.tr,
                      onPressed:
                          controller.loading.value ? null : () => controller.load(),
                      icon: controller.loading.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              Text(
                TTexts.adminScopeDesc.tr,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium!
                    .apply(color: TColors().darkGrey),
              ),
              SizedBox(height: TSizes().spaceBtwSections),
              const AdminScopeList(),
            ],
          ),
        ),
      ),
    );
  }
}
