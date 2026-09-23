// import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
// import 'package:cwt_ecommerce_admin_panel/utils/constants/enums.dart';
// import 'package:data_table_2/data_table_2.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:iconsax/iconsax.dart';
// import 'package:t_utils/t_utils.dart';

// import '../../../../../../routes/routes.dart';
// import '../../../../controllers/category/category_controller.dart';
// import '../../../../models/category_model.dart';

// class CategoryTable extends StatelessWidget {
//   const CategoryTable({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final controller = Get.put(CategoryController());
//     final roleController = RoleController.instance;

//     return Column(
//       children: [
//         /// Table Header
//         TTableHeader(
//           buttonText: 'Create New Category',
//           searchController: controller.searchTextController,
//           onCreatePressed: () => Get.toNamed(TRoutes.createCategory),
//           onSearchChanged: (value) => controller.searchQuery(value),
//           showCreateButton:
//               roleController.checkUserPermission(Permission.createCategory),
//           actions: [
//             Obx(
//               () => IconButton(
//                 tooltip: 'Refresh',
//                 onPressed: controller.isLoading.value
//                     ? null
//                     : () => controller.refreshData(),
//                 icon: controller.isLoading.value
//                     ? SizedBox(
//                         width: 20,
//                         height: 20,
//                         child: CircularProgressIndicator(strokeWidth: 2),
//                       )
//                     : const Icon(Icons.refresh),
//               ),
//             ),
//           ],
//         ),
//         SizedBox(height: TSizes().spaceBtwSections),

//         /// Table
//         Obx(
//           () {
//             final titleLarge = Theme.of(context).textTheme.titleLarge;
//             return TDataTable(
//               minWidth: 1100,
//               isLoading: controller.isLoading.value,
//               sortAscending: controller.sortAscending.value,
//               allItemsFetched: controller.allItemsFetched.value,
//               sortColumnIndex: controller.sortColumnIndex.value,
//               loadMoreButtonOnPressed: () => controller.fetchData(),
//               columns: [
//                 DataColumn2(label: Text(TTexts.ser.tr), fixedWidth: 40),
//                 DataColumn2(
//                     label: Text(TTexts.category.tr),
//                     onSort: (index, asc) => controller.sortByName(index, asc)),
//                 DataColumn2(label: Text(TTexts.description.tr)),
//                 DataColumn2(label: Text(TTexts.status.tr)),
//                 DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 126),
//               ],
//               rows:
//                   _buildExpandableRows(controller, roleController, titleLarge),
//             );
//           },
//         ),
//       ],
//     );
//   }

//   /// Build expandable tree rows — only true top-level parents
//   // List<DataRow> _buildExpandableRows(
//   //   CategoryController controller,
//   //   RoleController roleController,
//   //   BuildContext context,
//   // ) {
//   //   List<DataRow> rows = [];
//   //   int serialNumber = 0;

//   //   // Only true top-level parents: no parentId AND not a child of anyone
//   //   final parentCategories = controller.filteredItems
//   //       .where((item) => item.parentId.isEmpty)
//   //       .toList();

//   //   for (var category in parentCategories) {
//   //     serialNumber++;

//   //     rows.add(_buildDataRow(
//   //       controller,
//   //       roleController,
//   //       serialNumber,
//   //       category,
//   //       context,
//   //       level: 0,
//   //       hasChildren: category.subCategories.isNotEmpty,
//   //     ));

//   //     if (controller.expandedCategories.contains(category.id)) {
//   //       rows.addAll(
//   //         _buildSubcategoryRows(
//   //           controller,
//   //           roleController,
//   //           context,
//   //           category,
//   //           level: 1,
//   //         ),
//   //       );
//   //     }
//   //   }

//   //   return rows;
//   // }

//   List<DataRow> _buildExpandableRows(
//     CategoryController controller,
//     RoleController roleController,
//     TextStyle? titleStyle,
//   ) {
//     List<DataRow> rows = [];
//     int serialNumber = 0;

//     final allCategories = controller.allItems;

//     // Root categories
//     final parentCategories =
//         allCategories.where((item) => item.parentId.isEmpty).toList();

//     for (var category in parentCategories) {
//       serialNumber++;

//       final hasChildren = allCategories.any((c) => c.parentId == category.id);

//       rows.add(_buildDataRow(
//         controller,
//         roleController,
//         serialNumber,
//         category,
//         titleStyle,
//         level: 0,
//         hasChildren: hasChildren,
//       ));

//       if (controller.expandedCategories.contains(category.id)) {
//         rows.addAll(
//           _buildSubcategoryRows(
//             controller,
//             roleController,
//             category,
//             level: 1,
//             titleStyle: titleStyle,
//           ),
//         );
//       }
//     }

//     return rows;
//   }

//   /// Recursively build subcategory rows using nested subCategories list
//   // List<DataRow> _buildSubcategoryRows(
//   //   CategoryController controller,
//   //   RoleController roleController,
//   //   BuildContext context,
//   //   CategoryModel parent, {
//   //   required int level,
//   // }) {
//   //   List<DataRow> rows = [];

//   //   for (var subcategory in parent.subCategories) {
//   //     rows.add(_buildDataRow(
//   //       controller,
//   //       roleController,
//   //       0, // No serial number for children
//   //       subcategory,
//   //       context,
//   //       level: level,
//   //       hasChildren: subcategory.subCategories.isNotEmpty,
//   //     ));

//   //     if (controller.expandedCategories.contains(subcategory.id)) {
//   //       rows.addAll(
//   //         _buildSubcategoryRows(
//   //           controller,
//   //           roleController,
//   //           context,
//   //           subcategory,
//   //           level: level + 1,
//   //         ),
//   //       );
//   //     }
//   //   }

//   //   return rows;
//   // }

//   List<DataRow> _buildSubcategoryRows(
//     CategoryController controller,
//     RoleController roleController,
//     CategoryModel parent, {
//     required int level,
//     required TextStyle? titleStyle,
//   }) {
//     List<DataRow> rows = [];

//     // Find children using parentId
//     final children =
//         controller.filteredItems.where((c) => c.parentId == parent.id).toList();

//     for (var subcategory in children) {
//       final hasChildren =
//           controller.filteredItems.any((c) => c.parentId == subcategory.id);

//       rows.add(_buildDataRow(
//         controller,
//         roleController,
//         0, // No serial number for children
//         subcategory,
//         titleStyle,
//         level: level,
//         hasChildren: hasChildren,
//       ));

//       if (controller.expandedCategories.contains(subcategory.id)) {
//         rows.addAll(
//           _buildSubcategoryRows(
//             controller,
//             roleController,
//             subcategory,
//             level: level + 1,
//             titleStyle: titleStyle,
//           ),
//         );
//       }
//     }

//     return rows;
//   }

//   DataRow _buildDataRow(
//     CategoryController controller,
//     RoleController roleController,
//     int serialNumber,
//     CategoryModel item,
//     TextStyle? titleStyle, {
//     required int level,
//     required bool hasChildren,
//   }) {
//     final isExpanded = controller.expandedCategories.contains(item.id);

//     // Safe index lookup — returns -1 if item is only in subCategories (not flat list)
//     final flatIndex =
//         controller.filteredItems.indexWhere((e) => e.id == item.id);

//     return DataRow(
//       cells: [
//         // Serial number (only for parent categories)
//         DataCell(Text(level == 0 ? '$serialNumber' : '')),

//         // Category name with expand/collapse icon and indentation
//         DataCell(
//           Row(
//             children: [
//               // Indentation based on level
//               SizedBox(width: level * 24.0),

//               // Expand/collapse icon (only if has children)
//               if (hasChildren)
//                 GestureDetector(
//                   onTap: () => controller.toggleCategoryExpansion(item.id),
//                   child: Padding(
//                     padding: const EdgeInsets.only(right: 8.0),
//                     child: Icon(
//                       isExpanded
//                           ? Icons.keyboard_arrow_down
//                           : Icons.keyboard_arrow_right,
//                       size: 20,
//                     ),
//                   ),
//                 )
//               else
//                 const SizedBox(width: 28), // Spacer for alignment

//               // Category name
//               Expanded(
//                 child: Text(
//                   item.name.capitalize.toString(),
//                   style: titleStyle?.copyWith(
//                     fontWeight:
//                         level == 0 ? FontWeight.bold : FontWeight.normal,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),

//         // Description
//         DataCell(Text(item.description)),

//         // Is Active
//         DataCell(
//           TIconToggleSwitch<bool>(
//             current: item.isActive,
//             options: const [true, false],
//             loading: flatIndex != -1
//                 ? controller.statusToggleSwitchLoaders[flatIndex]
//                 : false,
//             icons: const [Icons.check_circle, Iconsax.close_circle],
//             onChanged: (value) async {
//               if (flatIndex != -1) {
//                 // Found in flat list (top-level or 1st-level sub)
//                 controller.statusToggleSwitch(
//                   index: flatIndex,
//                   toggle: value,
//                   item: item,
//                 );
//               } else {
//                 // Sub-subcategory: not in flat list, pass index: -1
//                 // Your controller needs to handle index: -1 by using item.id instead
//                 controller.statusToggleSwitch(
//                   index: -1,
//                   toggle: value,
//                   item: item,
//                 );
//               }
//             },
//           ),
//         ),

//         // Action buttons
//         DataCell(
//           TTableActionButtons(
//             onDeletePressed: () => controller.confirmAndDeleteItem(item),
//             onEditPressed: () => Get.toNamed(
//               TRoutes.editCategory,
//               arguments: item,
//               parameters: {'id': item.id},
//             ),
//             delete:
//                 roleController.checkUserPermission(Permission.deleteCategory),
//             edit: roleController.checkUserPermission(Permission.updateCategory),
//           ),
//         ),
//       ],
//     );
//   }
// }

import 'package:cwt_ecommerce_admin_panel/features/role_management/controllers/role/role_controller.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/text_strings.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/enums.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../routes/routes.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/category/category_controller.dart';
import '../../../../models/category_model.dart';

class CategoryTable extends StatefulWidget {
  const CategoryTable({super.key});

  @override
  State<CategoryTable> createState() => _CategoryTableState();
}

class _CategoryTableState extends State<CategoryTable> {
  late final CategoryController controller;
  late final RoleController roleController;
  late final AppScopeController scope;

  late final Worker _sourcesWorker;
  late final Worker _itemsWorker;
  late final Worker _expandedWorker;
  late final Worker _loadingWorker;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CategoryController());
    roleController = RoleController.instance;
    scope = AppScopeController.instance;

    // addPostFrameCallback guarantees the rebuild is deferred to after the
    // current frame fully commits — regardless of when GetX fires. This fixes
    // the _dependents.isEmpty assertion at all nesting depths.
void scheduleRebuild() {
  if (!mounted) return;
  // If we're not in a build phase, update immediately
  if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.persistentCallbacks) {
    setState(() {});
  } else {
    // Only defer when we're actually mid-build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }
}

    // Şirket listesi asenkron geliyor; gelince şirket kolonu ve kök koruması
    // yeniden hesaplanmalı (tablo StatefulWidget, Obx ile sarılı değil).
    _sourcesWorker = ever(scope.sources, (_) => scheduleRebuild());
    _itemsWorker = ever(controller.filteredItems, (_) => scheduleRebuild());
    _expandedWorker =
        ever(controller.expandedCategories, (_) => scheduleRebuild());
    _loadingWorker = ever(controller.isLoading, (_) => scheduleRebuild());
  }

  @override
  void dispose() {
    _sourcesWorker.dispose();
    _itemsWorker.dispose();
    _expandedWorker.dispose();
    _loadingWorker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;

    return Column(
      children: [
        TTableHeader(
          buttonText: 'Create New Category',
          searchController: controller.searchTextController,
          onCreatePressed: () => Get.toNamed(TRoutes.createCategory),
          onSearchChanged: (value) => controller.searchQuery(value),
          // Bu düğme **kök** kategori açıyor; kök = şirketin düğümü ve yalnız
          // superAdmin açabiliyor (Faz 20-EK). `admin` alt kategorisini satır
          // içindeki "alt kategori ekle" düğmesinden açar.
          showCreateButton:
              roleController.checkUserPermission(Permission.createCategory) &&
                  scope.canWriteCategoryRoot,
          actions: [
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
        SizedBox(height: TSizes().spaceBtwSections),
        TDataTable(
          minWidth: 1100,
          isLoading: controller.isLoading.value,
          sortAscending: controller.sortAscending.value,
          allItemsFetched: controller.allItemsFetched.value,
          sortColumnIndex: controller.sortColumnIndex.value,
          loadMoreButtonOnPressed: () => controller.fetchData(),
          columns: [
            DataColumn2(label: Text(TTexts.ser.tr), fixedWidth: 40),
            DataColumn2(
              label: Text(TTexts.category.tr),
              onSort: (index, asc) => controller.sortByName(index, asc),
            ),
            // Şirket kolonu: ağaç Faz 20-EK'te şirkete bağlandı (iki kök:
            // Fores, Foral). Yalnız birden çok şirket görülebiliyorsa çizilir.
            if (scope.showsMultipleSources)
              DataColumn2(label: Text(TTexts.scopeCompany.tr), fixedWidth: 120),
            DataColumn2(label: Text(TTexts.description.tr)),
            DataColumn2(label: Text(TTexts.status.tr)),
            DataColumn2(label: Text(TTexts.action.tr), fixedWidth: 210),
          ],
          rows: _buildExpandableRows(titleStyle),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Row builders
  // ---------------------------------------------------------------------------

  List<DataRow> _buildExpandableRows(TextStyle? titleStyle) {
    final List<DataRow> rows = [];
    int serialNumber = 0;

    final allCategories = controller.filteredItems;
    final isSearching = controller.searchTextController.text.isNotEmpty;

    if (isSearching) {
      // Flat list — show every match regardless of parent/child
      for (final category in allCategories) {
        serialNumber++;
        rows.add(_buildDataRow(
          serialNumber,
          category,
          titleStyle,
          level: 0,
          hasChildren: false, // no expand/collapse in search results
        ));
      }
      return rows;
    }

    // Normal tree view when not searching
    final parentCategories =
        allCategories.where((item) => item.parentId.isEmpty).toList();

    for (final category in parentCategories) {
      serialNumber++;
      final hasChildren = allCategories.any((c) => c.parentId == category.id);

      rows.add(_buildDataRow(
        serialNumber,
        category,
        titleStyle,
        level: 0,
        hasChildren: hasChildren,
      ));

      if (controller.expandedCategories.contains(category.id)) {
        rows.addAll(_buildSubcategoryRows(
          category,
          level: 1,
          titleStyle: titleStyle,
        ));
      }
    }

    return rows;
  }

  List<DataRow> _buildSubcategoryRows(
    CategoryModel parent, {
    required int level,
    required TextStyle? titleStyle,
  }) {
    // Guard: cap nesting depth to prevent runaway recursion if data is circular
    if (level > 10) return [];

    final List<DataRow> rows = [];
    final children =
        controller.filteredItems.where((c) => c.parentId == parent.id).toList();

    for (final subcategory in children) {
      final hasChildren =
          controller.filteredItems.any((c) => c.parentId == subcategory.id);

      rows.add(_buildDataRow(
        0,
        subcategory,
        titleStyle,
        level: level,
        hasChildren: hasChildren,
      ));

      if (controller.expandedCategories.contains(subcategory.id)) {
        rows.addAll(_buildSubcategoryRows(
          subcategory,
          level: level + 1,
          titleStyle: titleStyle,
        ));
      }
    }

    return rows;
  }

  DataRow _buildDataRow(
    int serialNumber,
    CategoryModel item,
    TextStyle? titleStyle, {
    required int level,
    required bool hasChildren,
  }) {
    final isExpanded = controller.expandedCategories.contains(item.id);
    final flatIndex =
        controller.filteredItems.indexWhere((e) => e.id == item.id);

    return DataRow(
      key: ValueKey(item.id),
      cells: [
        DataCell(Text(level == 0 ? '$serialNumber' : '')),
        DataCell(
          Row(
            children: [
              SizedBox(width: level * 24.0),
              if (hasChildren)
                GestureDetector(
                  onTap: () => controller.toggleCategoryExpansion(item.id),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      size: 20,
                    ),
                  ),
                )
              else
                const SizedBox(width: 28),
              Expanded(
                child: Text(
                  item.name.capitalize.toString(),
                  style: titleStyle?.copyWith(
                    fontWeight:
                        level == 0 ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (scope.showsMultipleSources)
          DataCell(scope.sourceChip(item.erpSourceCode, compact: true)),
        DataCell(Text(item.description)),
        DataCell(
          _ToggleCell(
            key: ValueKey('toggle_${item.id}'),
            item: item,
            loading: flatIndex != -1
                ? controller.statusToggleSwitchLoaders[flatIndex]
                : false,
            flatIndex: flatIndex,
            onChanged: (value) => controller.statusToggleSwitch(
              index: flatIndex,
              toggle: value,
              item: item,
            ),
          ),
        ),
        DataCell(
          _ActionCell(
            key: ValueKey('actions_${item.id}'),
            item: item,
            // Kök düğüm `admin`'e kapalı (Faz 20-EK): yeniden adlandırmak
            // şirketi değiştirmek, silmek alt ağacın tamamını silmek demek.
            // API 403 döndürüyor; panel düğmeyi hiç göstermiyor.
            canDelete:
                roleController.checkUserPermission(Permission.deleteCategory) &&
                    (!item.isRoot || scope.canWriteCategoryRoot),
            canEdit:
                roleController.checkUserPermission(Permission.updateCategory) &&
                    (!item.isRoot || scope.canWriteCategoryRoot),
            // Alt kategori ekleme: `admin`'in tek kategori yazma yolu.
            canAddChild:
                roleController.checkUserPermission(Permission.createCategory),
            onAddChild: () => Get.toNamed(
              TRoutes.createCategory,
              parameters: {'parentId': item.id},
            ),
            onProducts: () => Get.toNamed(
              TRoutes.categoryProducts,
              parameters: {'id': item.id},
            ),
            onDelete: () => controller.confirmAndDeleteItem(item),
            onEdit: () => Get.toNamed(
              TRoutes.editCategory,
              arguments: item,
              parameters: {'id': item.id},
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Private cell widgets
// ---------------------------------------------------------------------------

class _ToggleCell extends StatelessWidget {
  const _ToggleCell({
    super.key,
    required this.item,
    required this.loading,
    required this.flatIndex,
    required this.onChanged,
  });

  final CategoryModel item;
  final bool loading;
  final int flatIndex;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return TIconToggleSwitch<bool>(
      current: item.isActive,
      options: const [true, false],
      loading: loading,
      icons: const [Icons.check_circle, Iconsax.close_circle],
      onChanged: onChanged,
    );
  }
}

class _ActionCell extends StatelessWidget {
  const _ActionCell({
    super.key,
    required this.item,
    required this.canDelete,
    required this.canEdit,
    required this.canAddChild,
    required this.onDelete,
    required this.onEdit,
    required this.onAddChild,
    required this.onProducts,
  });

  final CategoryModel item;
  final bool canDelete;
  final bool canEdit;
  final bool canAddChild;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onAddChild;
  final VoidCallback onProducts;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: TTexts.categoryProductsOpen.tr,
          icon: const Icon(Iconsax.box, size: 18),
          onPressed: onProducts,
        ),
        if (canAddChild)
          IconButton(
            tooltip: TTexts.categoryAddChild.tr,
            icon: const Icon(Iconsax.add_square, size: 18),
            onPressed: onAddChild,
          ),
        TTableActionButtons(
          onDeletePressed: onDelete,
          onEditPressed: onEdit,
          delete: canDelete,
          edit: canEdit,
        ),
      ],
    );
  }
}
