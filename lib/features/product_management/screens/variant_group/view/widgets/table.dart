import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/enums.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../role_management/controllers/role/role_controller.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/variant_group/variant_group_controller.dart';
import '../../../../models/variant_group_model.dart';
import 'create_group_dialog.dart';

/// Variant groups table with two tabs: Groups and Excluded Products.
class VariantGroupTable extends StatelessWidget {
  const VariantGroupTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(VariantGroupController());
    final canEdit = RoleController.instance.checkUserPermission(Permission.updateProducts);

    return Column(
      children: [
        // ── Gray header (create button, search bar, refresh) ──────────────
        TTableHeader(
          buttonText: TTexts.variantGroupCreate.tr,
          showCreateButton: canEdit,
          onCreatePressed: () => showCreateVariantGroupDialog(context),
          searchController: controller.searchTextController,
          onSearchChanged: (value) => controller.searchQuery(value),
          actions: [
            Obx(
              () => IconButton(
                tooltip: 'Refresh',
                onPressed: controller.isLoading.value ? null : () => controller.refreshData(),
                icon: controller.isLoading.value
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
              ),
            ),
          ],
        ),

        SizedBox(height: TSizes().spaceBtwItems),

        // ── Unified white surface: tabs + tables ──────────────────────────
        TContainer(
          child: Column(
            children: [
              Obx(
                () => TabBar(
                  controller: controller.tabController,
                  onTap: (index) => controller.onTabChanged(index),
                  labelColor: TColors().primary,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: TColors().primary,
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(TTexts.variantGroupsTab.tr),
                          const SizedBox(width: 6),
                          _countBadge(context, controller.filteredItems.length),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(TTexts.variantExclusionsTab.tr),
                          const SizedBox(width: 6),
                          _countBadge(context, controller.filteredExclusions.length),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),
              Obx(
                () => controller.currentTabIndex.value == 0
                    ? _buildGroupsTable(context, controller, canEdit)
                    : _buildExclusionsTable(context, controller, canEdit),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _countBadge(BuildContext context, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: TColors().primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$count', style: TextStyle(color: TColors().primary)),
    );
  }

  // ── Tab 0: groups ──────────────────────────────────────────────────────

  Widget _buildGroupsTable(
      BuildContext context, VariantGroupController controller, bool canEdit) {
    return TDataTable(
      minWidth: 700,
      isLoading: controller.isLoading.value,
      sortAscending: controller.sortAscending.value,
      allItemsFetched: controller.allItemsFetched.value,
      sortColumnIndex: controller.sortColumnIndex.value,
      hideLoadMore: true,
      columns: [
        DataColumn2(
          label: Text(TTexts.variantParentProduct.tr),
          onSort: (index, asc) => controller.sortByName(index, asc),
          size: ColumnSize.L,
        ),
        // Grup tek şirketli (Faz 20); kolon yalnız birden çok şirket görene.
        if (AppScopeController.instance.showsMultipleSources)
          DataColumn2(label: Text(TTexts.scopeCompany.tr), fixedWidth: 110),
        DataColumn2(label: Text(TTexts.variantMembers.tr), size: ColumnSize.S),
        DataColumn2(label: Text(TTexts.variantManualEdited.tr), size: ColumnSize.S),
        DataColumn2(label: Text(TTexts.action.tr), size: ColumnSize.S),
      ],
      rows: controller.filteredItems
          .map((item) => _buildGroupRow(context, controller, item, canEdit))
          .toList(),
    );
  }

  DataRow _buildGroupRow(BuildContext context, VariantGroupController controller,
      VariantGroupModel item, bool canEdit) {
    return DataRow(
      cells: [
        // Parent product (image + name)
        DataCell(
          Row(
            children: [
              (item.parentImage ?? '').isNotEmpty
                  ? TNetworkThumb(url: item.parentImage!)
                  : const TImage(image: TImages.defaultImage, imageType: ImageType.asset),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: Text(
                  item.parentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          onTap: () => _openDetails(item),
        ),

        if (AppScopeController.instance.showsMultipleSources)
          DataCell(AppScopeController.instance
              .sourceChip(item.erpSource, compact: true)),

        // Member count
        DataCell(Text('${item.memberCount}', style: Theme.of(context).textTheme.bodyLarge)),

        // Manual edits chip
        DataCell(
          TContainer(
            borderRadius: BorderRadius.circular(100),
            backgroundColor: item.hasManualEdits
                ? Colors.amber.withValues(alpha: 0.2)
                : Colors.green.withValues(alpha: 0.2),
            padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: TSizes().sm / 4),
            child: Text(
              item.hasManualEdits ? TTexts.variantManual.tr : TTexts.variantAuto.tr,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ),

        // Actions
        DataCell(
          TTableActionButtons(
            edit: true,
            delete: canEdit,
            onEditPressed: () => _openDetails(item),
            onDeletePressed: () => controller.confirmAndDissolveGroup(item),
          ),
        ),
      ],
    );
  }

  void _openDetails(VariantGroupModel item) {
    Get.toNamed(
      TRoutes.variantGroupDetails,
      parameters: {'parentProductId': item.parentProductId},
    );
  }

  // ── Tab 1: excluded products ───────────────────────────────────────────

  Widget _buildExclusionsTable(
      BuildContext context, VariantGroupController controller, bool canEdit) {
    return TDataTable(
      minWidth: 700,
      isLoading: controller.exclusionsLoading.value,
      sortAscending: true,
      allItemsFetched: true,
      sortColumnIndex: 0,
      hideLoadMore: true,
      emptyWidget: Padding(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Text(TTexts.variantNoExclusions.tr),
      ),
      columns: [
        DataColumn2(label: Text(TTexts.product.tr), size: ColumnSize.L),
        DataColumn2(label: Text(TTexts.sku.tr), size: ColumnSize.S),
        DataColumn2(label: Text(TTexts.variantExcludedAt.tr), size: ColumnSize.M),
        DataColumn2(label: Text(TTexts.action.tr), size: ColumnSize.S),
      ],
      rows: controller.filteredExclusions
          .map((item) => _buildExclusionRow(context, controller, item, canEdit))
          .toList(),
    );
  }

  DataRow _buildExclusionRow(BuildContext context, VariantGroupController controller,
      VariantExclusionModel item, bool canEdit) {
    return DataRow(
      cells: [
        DataCell(Text(item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge)),
        DataCell(Text(item.sku ?? '-', style: Theme.of(context).textTheme.bodyLarge)),
        DataCell(Text(
          item.createdAt != null ? TFormatter.formatDate(item.createdAt) : '-',
          style: Theme.of(context).textTheme.bodyLarge,
        )),
        DataCell(
          canEdit
              ? IconButton(
                  tooltip: TTexts.variantExclusionRestore.tr,
                  icon: Icon(Iconsax.refresh_left_square, color: TColors().primary),
                  onPressed: () => controller.confirmAndRestoreExclusion(item),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
