import 'package:data_table_2/data_table_2.dart';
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
import '../../../../models/variant_group_model.dart';

/// Members of the variant group: reorder, make parent, remove.
class VariantGroupMembersTable extends StatelessWidget {
  const VariantGroupMembersTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = VariantGroupDetailController.instance;
    final canEdit = RoleController.instance.checkUserPermission(Permission.updateProducts);

    return TContainer(
      child: Obx(
        () => TDataTable(
          minWidth: 900,
          isLoading: controller.isLoading.value,
          sortAscending: true,
          allItemsFetched: true,
          sortColumnIndex: 0,
          hideLoadMore: true,
          columns: [
            DataColumn2(label: Text(TTexts.variantSortOrder.tr), fixedWidth: 100),
            DataColumn2(label: Text(TTexts.product.tr), size: ColumnSize.L),
            DataColumn2(label: Text(TTexts.sku.tr), size: ColumnSize.S),
            DataColumn2(label: Text(TTexts.variantDesign.tr), size: ColumnSize.S),
            DataColumn2(label: Text(TTexts.variantColor.tr), size: ColumnSize.S),
            // FAZ 37 — ambalaj seçeneğinin sitedeki etiketi (K35.6)
            DataColumn2(label: Text(TTexts.salesUnitSection.tr), size: ColumnSize.M),
            DataColumn2(label: Text(TTexts.stock.tr), size: ColumnSize.S),
            DataColumn2(label: Text(TTexts.status.tr), size: ColumnSize.S),
            DataColumn2(label: Text(TTexts.action.tr), size: ColumnSize.M),
          ],
          rows: controller.members
              .asMap()
              .entries
              .map((entry) =>
                  _buildRow(context, controller, entry.key, entry.value, canEdit))
              .toList(),
        ),
      ),
    );
  }

  DataRow _buildRow(BuildContext context, VariantGroupDetailController controller,
      int index, VariantGroupMemberModel member, bool canEdit) {
    return DataRow(
      cells: [
        // Reorder arrows
        DataCell(
          canEdit
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Iconsax.arrow_up_3, size: 18),
                      onPressed:
                          index == 0 ? null : () => controller.moveMember(member, -1),
                    ),
                    IconButton(
                      icon: const Icon(Iconsax.arrow_down, size: 18),
                      onPressed: index == controller.members.length - 1
                          ? null
                          : () => controller.moveMember(member, 1),
                    ),
                  ],
                )
              : Text('${index + 1}', style: Theme.of(context).textTheme.bodyLarge),
        ),

        // Product (image + name)
        DataCell(
          Row(
            children: [
              (member.mainImage ?? '').isNotEmpty
                  ? TNetworkThumb(url: member.mainImage!)
                  : const TImage(image: TImages.defaultImage, imageType: ImageType.asset),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),

        // SKU / design / color / stock
        DataCell(Text(member.sku ?? '-', style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(member.design ?? '-', style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(member.color ?? '-', style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(member.salesUnitName ?? '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text('${member.stockAmount}', style: Theme.of(context).textTheme.bodyLarge)),

        // Status badges (parent / manual)
        DataCell(
          Wrap(
            spacing: TSizes().xs,
            children: [
              if (member.isParent)
                _badge(context, TTexts.variantParent.tr, TColors().primary.withValues(alpha: 0.15)),
              if (member.isManual)
                _badge(context, TTexts.variantManual.tr, Colors.amber.withValues(alpha: 0.2)),
              if (!member.isParent && !member.isManual)
                _badge(context, TTexts.variantAuto.tr, Colors.green.withValues(alpha: 0.2)),
            ],
          ),
        ),

        // Actions
        DataCell(
          canEdit
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!member.isParent)
                      IconButton(
                        tooltip: TTexts.variantMakeParent.tr,
                        icon: Icon(Iconsax.crown_1, color: TColors().primary),
                        onPressed: () => controller.confirmAndMakeParent(member),
                      ),
                    IconButton(
                      tooltip: TTexts.variantMemberRemove.tr,
                      icon: const Icon(Iconsax.trash, color: Colors.red),
                      onPressed: () => controller.confirmAndRemoveMember(member),
                    ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _badge(BuildContext context, String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: TSizes().sm / 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(100)),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}
