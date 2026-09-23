import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../common/widgets/layouts/templates/site_layout.dart';
import '../../../controllers/create_customer_controller.dart';
import 'layouts/desktop.dart';
import 'layouts/mobile.dart';
import 'layouts/tablet.dart';

class CreateCustomerScreen extends StatelessWidget {
  const CreateCustomerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(CreateCustomerController());
    return const TSiteTemplate(
      desktop: CreateCustomerDesktopScreen(),
      tablet: CreateCustomerTabletScreen(),
      mobile: CreateCustomerMobileScreen(),
    );
  }
}
