import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/erp_source_controller.dart';
import 'erp_source_card.dart';

/// Şirket (1C bağlantısı) listesi. Şirket panelden **eklenmiyor/silinmiyor**:
/// yeni 1C bağlamak bir tablo satırı + `appsettings`'te bir şifre bölümü demek.
class ErpSourceList extends StatelessWidget {
  const ErpSourceList({super.key, required this.controller});

  final ErpSourceController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loading.value) {
        return const TAnimationLoader();
      }

      if (controller.sources.isEmpty) {
        return TContainer(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Text(TTexts.erpSourcesEmpty.tr),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: controller.sources
            .map((source) => ErpSourceCard(controller: controller, source: source))
            .toList(),
      );
    });
  }
}
