import 'package:cwt_ecommerce_admin_panel/common/widgets/images/network_thumb.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/screens/product/view/widgets/product_filter_widget.dart';
import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../../utils/constants/enums.dart';
import '../../../../../../utils/constants/image_strings.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/product/product_controller.dart';
import '../../../../models/product_model.dart';
import 'product_excel_dialog.dart';

class ProductTable extends StatelessWidget {
  const ProductTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProductController());
    final roleController = RoleController.instance;
    final scope = AppScopeController.instance;

    return Column(
      children: [
        // ── Gray header (search bar, actions) ────────────────────
        TTableHeader(
          showCreateButton: false,
          searchController: controller.searchTextController,
          onSearchChanged: (value) => controller.searchQuery(value),
          actions: [
            // Toplu düzenleme: ürünü tek tek açmadan Excel üzerinden.
            OutlinedButton.icon(
              onPressed: () => showProductExcelDialog(context),
              icon: const Icon(Iconsax.document_download, size: 18),
              label: Text(TTexts.excelBulkEdit.tr),
            ),
            SizedBox(width: TSizes().sm),
            Obx(
              () => IconButton(
                tooltip: 'Refresh',
                onPressed: controller.isLoading.value
                    ? null
                    : () => controller.refreshData(),
                icon: controller.isLoading.value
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

        // ── Unified white surface: tabs + table + filter sidebar ──
        TContainer(
          padding: EdgeInsets.zero,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Table pane ──────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(TSizes().defaultSpace),
                    child: Column(
                      children: [
                        Obx(() {
                          final publishedFiltered = controller
                              .applyFilters(controller.publishedProducts)
                              .length;

                          final draftFiltered = controller
                              .applyFilters(controller.draftProducts)
                              .length;

                          return TabBar(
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
                                    Text(TTexts.published.tr),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: TColors()
                                            .primary
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$publishedFiltered',
                                        style:
                                            TextStyle(color: TColors().primary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Tab(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(TTexts.draft.tr),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: TColors()
                                            .primary
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$draftFiltered',
                                        style:
                                            TextStyle(color: TColors().primary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }),
                        SizedBox(height: TSizes().spaceBtwSections),
                        Obx(
                          () {
                            final allItemsForTab =
                                controller.currentTabIndex.value == 0
                                    ? controller.publishedProducts
                                    : controller.draftProducts;
                            final filteredItems =
                                controller.applyFilters(allItemsForTab);
                            final displayItems = filteredItems
                                .take(controller.displayedCount.value)
                                .toList();

                            return TDataTable(
                              minWidth: 900,
                              isLoading: controller.isLoading.value,
                              sortAscending: controller.sortAscending.value,
                              allItemsFetched: controller.allItemsFetched.value,
                              sortColumnIndex: controller.sortColumnIndex.value,
                              hideLoadMore: controller.displayedCount.value >=
                                  filteredItems.length,
                              loadMoreButtonOnPressed: controller.loadMore,
                              // Ürün adı dışındaki kolonlar içerikleri kadar
                              // sabit genişlikte; kalan tüm alanı ürün adı
                              // kolonu alır.
                              columns: [
                                DataColumn2(
                                  label: Text(TTexts.product.tr),
                                  onSort: (index, asc) =>
                                      controller.sortByName(index, asc),
                                  size: ColumnSize.L,
                                ),
                                // Şirket kolonu: yalnız birden çok şirket
                                // görülebiliyorsa (superAdmin ya da çok
                                // şirketli admin). Tek şirketli adminde her
                                // satır aynı değeri yazardı.
                                if (controller.showErpSourceColumn)
                                  DataColumn2(
                                    label: Text(TTexts.scopeCompany.tr),
                                    fixedWidth: 120,
                                  ),
                                DataColumn2(
                                  label: Text(TTexts.price.tr),
                                  // Fiyat + indirim rozeti yan yana sığsın.
                                  fixedWidth: 150,
                                ),
                                DataColumn2(
                                  label: Text(TTexts.stock.tr),
                                  fixedWidth: 70,
                                ),
                                // Toggle 84px + hücre boşluğu.
                                DataColumn2(
                                  label: Text(TTexts.featured.tr),
                                  fixedWidth: 105,
                                ),
                                DataColumn2(
                                  label: Text(TTexts.newArrival.tr),
                                  fixedWidth: 105,
                                ),
                                DataColumn2(
                                  label: Text(TTexts.active.tr),
                                  fixedWidth: 105,
                                ),
                                DataColumn2(
                                  label: Text(TTexts.action.tr),
                                  fixedWidth: 75,
                                ),
                              ],
                              rows: displayItems.asMap().entries.map((entry) {
                                final item = entry.value;
                                final realIndex = controller.allItems
                                    .indexWhere((p) => p.id == item.id);
                                return buildDataRow(
                                  controller,
                                  roleController,
                                  scope,
                                  realIndex,
                                  item,
                                  context,
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Thin internal divider ───────────────────────
                const VerticalDivider(width: 1, thickness: 0.5),

                // ── Filter sidebar pane ─────────────────────────
                ProductSidebarFilter(controller: controller),
              ],
            ),
          ),
        ),
      ],
    );
  }

  DataRow buildDataRow(
    ProductController controller,
    RoleController roleController,
    AppScopeController scope,
    int index,
    ProductModel item,
    BuildContext context,
  ) {
    final canEdit = roleController.checkUserPermission(Permission.updateProducts);
    void openProduct() => Get.toNamed(
          TRoutes.editProduct,
          arguments: item,
          parameters: {'id': item.id},
        );

    // Satır seçimi yok: ürün adına tıklamak, sondaki ikonla aynı detay
    // sayfasını açar.
    return DataRow(
      cells: [
        // Title, Description and Image
        DataCell(
          onTap: canEdit ? openProduct : null,
          Row(
            children: [
              (item.thumbnail ?? '').isNotEmpty
                  ? TNetworkThumb(url: item.thumbnail!)
                  : const TImage(
                      image: TImages.defaultImage,
                      imageType: ImageType.asset,
                    ),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: Text(
                  item.title.capitalize.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),

        // Şirket (yalnız çok şirketli görünümde). Şirketi çözülemeyen ürün
        // (kapsam dışı kalmış/silinmiş şirket) gri "Şirket yok" rozeti alır.
        if (controller.showErpSourceColumn)
          DataCell(
            scope.sourceChip(
              item.erpSource,
              compact: true,
              fallback: TTexts.orderLegacyNoCompany.tr,
            ),
          ),

        // Price and Sale Tag
        DataCell(
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TSizes().sm,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.getProductPriceWithoutSalePrice.isNotEmpty &&
                        item.getProductPriceWithoutSalePrice !=
                            item.getProductPrice)
                      Text(
                        item.getProductPriceWithoutSalePrice,
                        style: Theme.of(context).textTheme.labelLarge!.apply(
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey,
                            ),
                      ),
                    Text(
                      item.getProductPrice,
                      style: Theme.of(context).textTheme.bodyLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (item.getMaxDiscountPercentage != null &&
                  item.getMaxDiscountPercentage!.isNotEmpty)
                TContainer(
                  borderRadius: BorderRadius.circular(100),
                  backgroundColor: Colors.green.withValues(alpha: 0.2),
                  padding: EdgeInsets.symmetric(
                    horizontal: TSizes().sm,
                    vertical: TSizes().sm / 4,
                  ),
                  child: Text(
                    '-${item.getMaxDiscountPercentage!}%',
                    style: Theme.of(context).textTheme.labelLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),

        // Stock
        DataCell(
          Text(
            item.getStockTotal.toString(),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),

        // Featured
        DataCell(
          TIconToggleSwitch<bool>(
            current: item.isFeatured ?? false,
            options: const [true, false],
            loading: controller.featuredToggleSwitchLoaders[index],
            icons: const [Icons.check_circle, Iconsax.close_circle],
            onChanged: (value) => controller.featuredToggleSwitch(
              index: index,
              toggle: value,
              item: item,
            ),
          ),
        ),

        // Is New Arrival
        DataCell(
          TIconToggleSwitch<bool>(
            current: item.isNewArrival ?? false,
            options: const [true, false],
            loading: controller.newArrivaltoggleSwitchLoaders[index],
            icons: const [Icons.check_circle, Iconsax.close_circle],
            onChanged: (value) => controller.newArrivalToggleSwitch(
              index: index,
              toggle: value,
              item: item,
            ),
          ),
        ),

        // Is Active
        DataCell(
          TIconToggleSwitch<bool>(
            current: item.isActive ?? false,
            options: const [true, false],
            loading: controller.statusToggleSwitchLoaders[index],
            icons: const [Icons.check_circle, Iconsax.close_circle],
            onChanged: (value) => controller.statusToggleSwitch(
              index: index,
              toggle: value,
              item: item,
            ),
          ),
        ),

        // Actions
        DataCell(
          TTableActionButtons(
            onEditPressed: openProduct,
            edit: canEdit,
            delete: false,
          ),
        ),
      ],
    );
  }
}
