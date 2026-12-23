import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/images/network_thumb.dart';
import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/enums.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../../role_management/controllers/role/role_controller.dart';
import '../../../../controllers/bulk_sale/bulk_sale_controller.dart';
import '../../../../models/bulk_sale_model.dart';

class BulkSalesTable extends StatelessWidget {
  const BulkSalesTable({super.key});

  /// `Obx` içinde okunur: sayfa adresten açılınca izinler sayfadan sonra gelir.
  bool get _canEdit => RoleController.instance.checkUserPermission(Permission.updateProducts);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(BulkSaleController());

    return Column(
      children: [
        Obx(
          () => TTableHeader(
            buttonText: TTexts.bulkSaleCreate.tr,
            showCreateButton: _canEdit,
            showDownloadCSVButton: false,
            showPrintTableButton: false,
            onCreatePressed: () => Get.toNamed(TRoutes.bulkSaleDetails),
            searchController: controller.searchTextController,
            onSearchChanged: (value) => controller.searchQuery(value),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: controller.isLoading.value ? null : () => controller.refreshData(),
                icon: controller.isLoading.value
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        SizedBox(height: TSizes().spaceBtwItems),
        Obx(() {
          final canEdit = _canEdit;
          final showCompanies = AppScopeController.instance.showsMultipleSources;

          return TDataTable(
            minWidth: 900,
            dataRowHeight: 76,
            isLoading: controller.isLoading.value,
            sortAscending: controller.sortAscending.value,
            allItemsFetched: controller.allItemsFetched.value,
            // Sıralanabilen tek kolon ad; tablo ilk açılışta sitedeki sırayla gelir.
            sortColumnIndex: controller.sortColumnIndex.value == 0 ? 0 : null,
            hideLoadMore: true,
            emptyWidget: Padding(
              padding: EdgeInsets.all(TSizes().defaultSpace),
              child: Text(TTexts.bulkSalesEmpty.tr),
            ),
            columns: [
              DataColumn2(
                label: Text(TTexts.bulkSaleName.tr),
                size: ColumnSize.L,
                onSort: (index, asc) => controller.sortByName(index, asc),
              ),
              if (showCompanies)
                DataColumn2(label: Text(TTexts.scopeCompany.tr), size: ColumnSize.M),
              DataColumn2(label: Text(TTexts.bulkSaleProducts.tr), size: ColumnSize.M),
              DataColumn2(label: Text(TTexts.bulkSaleActive.tr), fixedWidth: 190),
              DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 110),
            ],
            rows: controller.filteredItems
                .asMap()
                .entries
                .map((entry) => _buildRow(
                    context, controller, entry.key, entry.value, canEdit, showCompanies))
                .toList(),
          );
        }),
      ],
    );
  }

  DataRow _buildRow(BuildContext context, BulkSaleController controller, int index,
      BulkSaleGroupModel item, bool canEdit, bool showCompanies) {
    final textTheme = Theme.of(context).textTheme;

    return DataRow(
      cells: [
        // Ad + ilk ürünlerin görselleri
        DataCell(
          Row(
            children: [
              if (item.images.isEmpty)
                const TImage(image: TImages.defaultImage, imageType: ImageType.asset)
              else
                for (final url in item.images.take(3))
                  TNetworkThumb(url: url, width: 44, height: 44, padding: 2),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.titleLarge),
                    if (item.description.isNotEmpty)
                      Text(item.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          onTap: () => _openDetails(item),
        ),

        if (showCompanies)
          DataCell(
            Wrap(
              spacing: TSizes().xs,
              runSpacing: TSizes().xs,
              children: [
                for (final source in item.erpSources)
                  AppScopeController.instance.sourceChip(source, compact: true),
              ],
            ),
          ),

        // Ürün sayısı; sitede görünmeyen varsa ayrıca yazılır
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.itemCount}', style: textTheme.bodyLarge),
              if (item.visibleCount < item.itemCount)
                Text(
                  TTexts.bulkSaleVisibleCount.trParams({'count': '${item.visibleCount}'}),
                  style: textTheme.bodySmall!.apply(color: Colors.orange.shade800),
                ),
            ],
          ),
        ),

        DataCell(
          canEdit
              ? Obx(
                  () => TAnimatedToggleSwitch(
                    current: item.isActive,
                    loading: index < controller.statusToggleSwitchLoaders.length &&
                        controller.statusToggleSwitchLoaders[index],
                    onChanged: (value) async =>
                        controller.statusToggleSwitch(index: index, toggle: value, item: item),
                  ),
                )
              : Text(item.isActive ? TTexts.active.tr : TTexts.passive.tr,
                  style: textTheme.bodyLarge),
        ),

        DataCell(
          TTableActionButtons(
            edit: true,
            delete: canEdit,
            onEditPressed: () => _openDetails(item),
            onDeletePressed: () => controller.confirmAndDeleteGroup(item),
          ),
        ),
      ],
    );
  }

  void _openDetails(BulkSaleGroupModel item) =>
      Get.toNamed(TRoutes.bulkSaleDetails, parameters: {'id': item.id});
}
