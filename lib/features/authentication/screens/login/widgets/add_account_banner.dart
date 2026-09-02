import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/account_switch_controller.dart';

/// Giriş ekranının "hesap ekle" başlığı (Faz 32).
///
/// Kenar menüsünden **ikinci bir hesap eklemek** için gelindiğinde görünür.
/// Mevcut oturum hâlâ açık: kullanıcı vazgeçip panele dönebilsin diye
/// buradaki düğme var. Normal girişte hiçbir şey çizilmez.
class TAddAccountBanner extends StatelessWidget {
  const TAddAccountBanner({super.key});

  @override
  Widget build(BuildContext context) {
    // Ayakta değilse "hesap ekle" kipi de yok demektir; denetleyiciyi burada
    // kurmuyoruz (bkz. AccountSwitchController.liveInstance).
    final controller = AccountSwitchController.liveInstance;
    if (controller == null) return const SizedBox.shrink();

    return Obx(() {
      if (!controller.addAccountMode.value) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: TSizes().spaceBtwSections),
        padding: EdgeInsets.all(TSizes().md),
        decoration: BoxDecoration(
          color: TColors().primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
          border: Border.all(color: TColors().primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Iconsax.profile_add, size: 18, color: TColors().primary),
            SizedBox(width: TSizes().sm),
            Expanded(
              child: Text(
                TTexts.accountAddBanner.tr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            SizedBox(width: TSizes().sm),
            TextButton(
              onPressed: controller.cancelAddAccount,
              child: Text(TTexts.accountAddBannerBack.tr),
            ),
          ],
        ),
      );
    });
  }
}
