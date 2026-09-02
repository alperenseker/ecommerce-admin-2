import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../../utils/constants/enums.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../role_management/controllers/role/role_controller.dart';
import '../../../../controllers/variant_group/variant_group_detail_controller.dart';
import 'add_members_dialog.dart';

/// Parent product summary + group level actions (add products, dissolve).
class VariantGroupHeader extends StatelessWidget {
  const VariantGroupHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = VariantGroupDetailController.instance;
    final canEdit = RoleController.instance.checkUserPermission(Permission.updateProducts);

    return Obx(() {
      final parent = controller.parentMember;

      return TContainer(
        child: Row(
          children: [
            // Parent image + name + meta
            (parent?.mainImage ?? '').isNotEmpty
                ? TNetworkThumb(url: parent!.mainImage!, width: 64, height: 64)
                : const TImage(
                    width: 64, height: 64, image: TImages.defaultImage, imageType: ImageType.asset),
            SizedBox(width: TSizes().spaceBtwItems),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parent?.name ?? controller.parentProductId.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  SizedBox(height: TSizes().xs),
                  Text(
                    '${TTexts.sku.tr}: ${parent?.sku ?? '-'}   •   '
                    '${TTexts.variantMembers.tr}: ${controller.members.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),

            // Actions
            if (canEdit) ...[
              SizedBox(width: TSizes().spaceBtwItems),
              ElevatedButton.icon(
                onPressed: () => showAddMembersDialog(context),
                icon: const Icon(Iconsax.add),
                label: Text(TTexts.variantAddProducts.tr),
              ),
              SizedBox(width: TSizes().spaceBtwItems),
              OutlinedButton.icon(
                onPressed: () => controller.confirmAndDissolveGroup(),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                icon: const Icon(Iconsax.trash),
                label: Text(TTexts.variantGroupDissolve.tr),
              ),
            ],
          ],
        ),
      );
    });
  }
}
