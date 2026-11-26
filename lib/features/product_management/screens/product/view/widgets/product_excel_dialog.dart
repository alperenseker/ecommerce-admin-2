import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../common/widgets/warehouses/warehouse_picker.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../data_management/controllers/category/category_controller.dart';
import '../../../../../data_management/models/category_model.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/product/product_controller.dart';
import '../../../../controllers/product/product_excel_controller.dart';
import '../../../../models/product_import_result_model.dart';

/// Ürünleri Excel ile toplu düzenleme penceresi: indir → düzenle → yükle.
void showProductExcelDialog(BuildContext context) {
  final controller = Get.put(ProductExcelController());
  controller.resetImport();
  // FAZ 46 — depo süzgecinin seçenekleri her açılışta tazelenir (senkron
  // depo listesini değiştirmiş olabilir). Okunamazsa süzgeç gizli kalır.
  controller.loadWarehouses();

  showDialog(
    context: context,
    builder: (_) => const _ProductExcelDialog(),
  ).then((_) {
    // Yükleme uygulandıysa listedeki veri eskidi.
    if (controller.applied.value != null) {
      ProductController.instance.refreshData();
    }
    controller.resetImport();
  });
}

class _ProductExcelDialog extends StatelessWidget {
  const _ProductExcelDialog();

  @override
  Widget build(BuildContext context) {
    final controller = ProductExcelController.instance;

    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        backgroundColor: TColors().lightBackground,
        title: TTextWithIcon(
          text: TTexts.excelBulkEdit.tr,
          icon: Iconsax.document_download,
        ),
        content: SizedBox(
          width: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                TTexts.excelBulkEditSubtitle.tr,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              // FAZ 37 — satış birimi sütunlarının kuralı (sunucu da uygular).
              SizedBox(height: TSizes().xs),
              Text(
                TTexts.excelSalesUnitHint.tr,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              TabBar(
                labelColor: TColors().primary,
                indicatorColor: TColors().primary,
                tabs: [
                  Tab(text: TTexts.excelDownloadTab.tr),
                  Tab(text: TTexts.excelUploadTab.tr),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              SizedBox(
                height: 420,
                child: TabBarView(
                  children: [
                    SingleChildScrollView(child: _ExportPane(controller: controller)),
                    SingleChildScrollView(child: _ImportPane(controller: controller)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(TTexts.close.tr),
          ),
        ],
      ),
    );
  }
}

// ─── İndirme ────────────────────────────────────────────────────────────────

class _ExportPane extends StatelessWidget {
  const _ExportPane({required this.controller});

  final ProductExcelController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final filter = controller.filter.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kullanıcının en sık isteyeceği iki kesit tek tıkla.
          Wrap(
            spacing: TSizes().sm,
            runSpacing: TSizes().sm,
            children: [
              ActionChip(
                avatar: const Icon(Iconsax.flash_1, size: 16),
                label: Text(TTexts.excelPresetPublished.tr),
                onPressed: () =>
                    controller.setPreset(onlyMissingDescription: false),
              ),
              ActionChip(
                avatar: const Icon(Iconsax.flash_1, size: 16),
                label: Text(TTexts.excelPresetNoDescription.tr),
                onPressed: () =>
                    controller.setPreset(onlyMissingDescription: true),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwItems),
          const Divider(),
          SizedBox(height: TSizes().spaceBtwItems),

          if (controller.canPickCompany) ...[
            _CompanyPicker(controller: controller),
            SizedBox(height: TSizes().spaceBtwItems),
          ],

          // FAZ 46 — "Склад": yalnız seçili depolardan birinde şu an stoğu
          // olan ürünler (`WarehouseGuids`, sunucuda diğer süzgeçlerle VE).
          // Depo yoksa (uç / SQL / veri yok) alan gösterilmez.
          if (controller.warehouses.isNotEmpty) ...[
            WarehouseMultiSelectField(
              warehouses: controller.warehouses.toList(),
              selected: filter.warehouseGuids.toSet(),
              helperText: TTexts.warehouseFilterHelper.tr,
              onChanged: controller.setWarehouses,
            ),
            SizedBox(height: TSizes().spaceBtwItems),
          ],

          Row(
            children: [
              Expanded(
                child: _Dropdown<String?>(
                  label: TTexts.excelFilterVisibility.tr,
                  value: filter.status,
                  items: [
                    (null, TTexts.excelFilterAll.tr),
                    ('published', TTexts.published.tr),
                    ('draft', TTexts.draft.tr),
                  ],
                  onChanged: (value) => controller.filter.value = value == null
                      ? filter.copyWith(clearStatus: true)
                      : filter.copyWith(status: value),
                ),
              ),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: _Dropdown<bool?>(
                  label: TTexts.excelFilterOnSale.tr,
                  value: filter.isActive,
                  items: [
                    (null, TTexts.excelFilterAll.tr),
                    (true, TTexts.excelFilterOnSaleYes.tr),
                    (false, TTexts.excelFilterOnSaleNo.tr),
                  ],
                  onChanged: (value) => controller.filter.value = value == null
                      ? filter.copyWith(clearIsActive: true)
                      : filter.copyWith(isActive: value),
                ),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwItems),

          Row(
            children: [
              Expanded(flex: 2, child: _CategoryPicker(controller: controller)),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(
                child: _Dropdown<bool?>(
                  label: TTexts.excelFilterPrice.tr,
                  value: filter.hasPrice,
                  items: [
                    (null, TTexts.excelFilterAll.tr),
                    (true, TTexts.excelFilterHasPrice.tr),
                    (false, TTexts.excelFilterNoPrice.tr),
                  ],
                  onChanged: (value) => controller.filter.value = value == null
                      ? filter.copyWith(clearHasPrice: true)
                      : filter.copyWith(hasPrice: value),
                ),
              ),
            ],
          ),
          SizedBox(height: TSizes().spaceBtwItems),

          Text(TTexts.excelFilterMissing.tr,
              style: Theme.of(context).textTheme.titleSmall),
          SizedBox(height: TSizes().sm),
          Wrap(
            spacing: TSizes().sm,
            runSpacing: TSizes().sm,
            children: [
              _FilterChip(
                label: TTexts.excelFilterMissingDescription.tr,
                selected: filter.missingDescription,
                onSelected: (v) =>
                    controller.filter.value = filter.copyWith(missingDescription: v),
              ),
              _FilterChip(
                label: TTexts.excelFilterMissingShortDescription.tr,
                selected: filter.missingShortDescription,
                onSelected: (v) => controller.filter.value =
                    filter.copyWith(missingShortDescription: v),
              ),
              _FilterChip(
                label: TTexts.excelFilterMissingImage.tr,
                selected: filter.missingImage,
                onSelected: (v) =>
                    controller.filter.value = filter.copyWith(missingImage: v),
              ),
              _FilterChip(
                label: TTexts.excelFilterMissingMeasures.tr,
                selected: filter.missingMeasures,
                onSelected: (v) =>
                    controller.filter.value = filter.copyWith(missingMeasures: v),
              ),
            ],
          ),

          SizedBox(height: TSizes().spaceBtwSections),

          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed:
                  controller.isExporting.value ? null : controller.exportFile,
              icon: controller.isExporting.value
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Iconsax.document_download, size: 18),
              label: Text(controller.isExporting.value
                  ? TTexts.excelDownloading.tr
                  : TTexts.excelDownload.tr),
            ),
          ),

          // Süzgece uyan ürünler tek dosyaya sığmadıysa kullanıcı bunu
          // bilmeli: yoksa eksik dosyayı tam sanıp geri yükler.
          if (controller.lastExport.value?.isPartial == true) ...[
            SizedBox(height: TSizes().spaceBtwItems),
            _Banner(
              color: Colors.orange,
              icon: Iconsax.info_circle,
              text: TTexts.excelPartialFile.trParams({
                'total': '${controller.lastExport.value!.totalCount}',
                'size': '${controller.lastExport.value!.pageSize}',
                'page': '${controller.lastExport.value!.page}',
                'pages': '${controller.lastExport.value!.pageCount}',
              }),
            ),
          ],
        ],
      );
    });
  }
}

class _CompanyPicker extends StatelessWidget {
  const _CompanyPicker({required this.controller});

  final ProductExcelController controller;

  @override
  Widget build(BuildContext context) {
    final sources = AppScopeController.instance.sources;
    final filter = controller.filter.value;

    return _Dropdown<String?>(
      label: TTexts.excelFilterCompany.tr,
      value: filter.erpSource,
      items: [
        (null, TTexts.excelFilterAllCompanies.tr),
        ...sources.map((s) => (s.id, s.displayName.isEmpty ? s.code : s.displayName)),
      ],
      // FAZ 46: şirket değişince depo seçenekleri de o şirketinkine iner.
      onChanged: controller.setCompany,
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.controller});

  final ProductExcelController controller;

  @override
  Widget build(BuildContext context) {
    final filter = controller.filter.value;

    final categories = Get.isRegistered<CategoryController>()
        ? CategoryController.instance.allItems.cast<CategoryModel>()
        : <CategoryModel>[];

    return _Dropdown<String?>(
      label: TTexts.excelFilterCategory.tr,
      value: filter.categoryId,
      items: [
        (null, TTexts.excelFilterAll.tr),
        ('none', TTexts.excelFilterNoCategory.tr),
        ...categories.map((c) => (c.id, c.name)),
      ],
      onChanged: (value) => controller.filter.value = value == null
          ? filter.copyWith(clearCategory: true)
          : filter.copyWith(categoryId: value),
    );
  }
}

// ─── Yükleme ────────────────────────────────────────────────────────────────

class _ImportPane extends StatelessWidget {
  const _ImportPane({required this.controller});

  final ProductExcelController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final preview = controller.preview.value;
      final applied = controller.applied.value;
      final result = applied ?? preview;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OutlinedButton.icon(
                onPressed:
                    controller.isImporting.value ? null : controller.pickAndPreview,
                icon: const Icon(Iconsax.document_upload, size: 18),
                label: Text(TTexts.excelPickFile.tr),
              ),
              SizedBox(width: TSizes().spaceBtwItems),
              if (controller.pickedFileName.value.isNotEmpty)
                Expanded(
                  child: Text(
                    controller.pickedFileName.value,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
            ],
          ),

          if (controller.isImporting.value) ...[
            SizedBox(height: TSizes().spaceBtwItems),
            Row(
              children: [
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: TSizes().sm),
                Text(applied == null && preview == null
                    ? TTexts.excelChecking.tr
                    : TTexts.excelApplying.tr),
              ],
            ),
          ],

          if (result != null) ...[
            SizedBox(height: TSizes().spaceBtwItems),
            const Divider(),
            SizedBox(height: TSizes().spaceBtwItems),
            _ResultView(controller: controller, result: result),
          ],
        ],
      );
    });
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.controller, required this.result});

  final ProductExcelController controller;
  final ProductImportResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              result.dryRun ? TTexts.excelPreviewTitle.tr : TTexts.excelApplied
                  .trParams({'count': '${result.updatedRows}'}),
              style: theme.textTheme.titleSmall,
            ),
            const Spacer(),
            if (result.file?.exportedAt != null)
              Text(
                TTexts.excelFileFrom.trParams({
                  'date': TFormatter.formatDateAndTime(result.file!.exportedAt),
                  'user': result.file?.exportedBy ?? '-',
                }),
                style: theme.textTheme.labelSmall,
              ),
          ],
        ),

        if (result.dryRun) ...[
          SizedBox(height: TSizes().sm),
          Text(TTexts.excelNothingWritten.tr, style: theme.textTheme.labelMedium),
        ],

        SizedBox(height: TSizes().spaceBtwItems),
        Wrap(
          spacing: TSizes().sm,
          runSpacing: TSizes().sm,
          children: [
            _Stat(label: TTexts.excelRowsTotal.tr, value: result.totalRows),
            _Stat(
              label: TTexts.excelRowsChanged.tr,
              value: result.dryRun ? result.changedRows : result.updatedRows,
              color: Colors.green,
            ),
            _Stat(label: TTexts.excelRowsUnchanged.tr, value: result.unchangedRows),
            if (result.errorRows > 0)
              _Stat(
                  label: TTexts.excelRowsError.tr,
                  value: result.errorRows,
                  color: Colors.red),
            if (result.warningRows > 0)
              _Stat(
                  label: TTexts.excelRowsWarning.tr,
                  value: result.warningRows,
                  color: Colors.orange),
          ],
        ),

        if (result.fieldCounts.isNotEmpty) ...[
          SizedBox(height: TSizes().spaceBtwItems),
          Text(TTexts.excelFieldBreakdown.tr, style: theme.textTheme.titleSmall),
          SizedBox(height: TSizes().sm),
          Wrap(
            spacing: TSizes().sm,
            runSpacing: TSizes().sm,
            children: result.fieldCounts.entries
                .map((e) => Chip(
                      label: Text('${controller.fieldLabel(e.key)}: ${e.value}'),
                      visualDensity: VisualDensity.compact,
                    ))
                .toList(),
          ),
        ],

        if (result.issues.isNotEmpty) ...[
          SizedBox(height: TSizes().spaceBtwItems),
          Text(TTexts.excelIssues.tr, style: theme.textTheme.titleSmall),
          SizedBox(height: TSizes().sm),
          if (result.errorRows > 0)
            _Banner(
              color: Colors.orange,
              icon: Iconsax.info_circle,
              text: TTexts.excelBlockedByErrors.tr,
            ),
          SizedBox(height: TSizes().sm),
          _IssueList(issues: result.issues),
        ],

        if (result.sample.isNotEmpty) ...[
          SizedBox(height: TSizes().spaceBtwItems),
          Text(TTexts.excelSampleChanges.tr, style: theme.textTheme.titleSmall),
          SizedBox(height: TSizes().sm),
          _ChangeTable(controller: controller, changes: result.sample),
        ],

        if (result.dryRun) ...[
          SizedBox(height: TSizes().spaceBtwSections),
          if (!result.hasChanges)
            Text(TTexts.excelNoChanges.tr, style: theme.textTheme.labelLarge)
          else
            FilledButton.icon(
              onPressed: controller.canApply ? controller.applyImport : null,
              icon: const Icon(Iconsax.tick_circle, size: 18),
              label: Text(TTexts.excelApply.tr),
            ),
        ],
      ],
    );
  }
}

class _IssueList extends StatelessWidget {
  const _IssueList({required this.issues});

  final List<ProductImportIssue> issues;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(TSizes().cardRadiusSm),
      ),
      child: Scrollbar(
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.all(TSizes().sm),
          itemCount: issues.length,
          separatorBuilder: (_, __) => const Divider(height: 8),
          itemBuilder: (context, index) {
            final issue = issues[index];
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  issue.isError ? Iconsax.close_circle : Iconsax.warning_2,
                  size: 16,
                  color: issue.isError ? Colors.red : Colors.orange,
                ),
                SizedBox(width: TSizes().sm),
                Expanded(
                  child: Text(
                    '${TTexts.excelRow.tr} ${issue.row}'
                    '${issue.productName?.isNotEmpty == true ? " · ${issue.productName}" : ""}'
                    '\n${issue.message}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChangeTable extends StatelessWidget {
  const _ChangeTable({required this.controller, required this.changes});

  final ProductExcelController controller;
  final List<ProductImportChange> changes;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelMedium;

    return Container(
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(TSizes().cardRadiusSm),
      ),
      child: Scrollbar(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(TSizes().sm),
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(2.6),
              1: FlexColumnWidth(1.2),
              2: FlexColumnWidth(2),
              3: FlexColumnWidth(2),
            },
            children: [
              TableRow(
                children: [
                  Text(TTexts.name.tr, style: labelStyle),
                  Text(TTexts.excelField.tr, style: labelStyle),
                  Text(TTexts.excelBefore.tr, style: labelStyle),
                  Text(TTexts.excelAfter.tr, style: labelStyle),
                ]
                    .map((w) => Padding(
                          padding: EdgeInsets.only(bottom: TSizes().sm),
                          child: DefaultTextStyle.merge(
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              child: w),
                        ))
                    .toList(),
              ),
              ...changes.map(
                (c) => TableRow(
                  children: [
                    c.productName,
                    controller.fieldLabel(c.field),
                    _short(c.oldValue),
                    _short(c.newValue),
                  ]
                      .map((text) => Padding(
                            padding: EdgeInsets.symmetric(vertical: TSizes().xs),
                            child: Text(text, style: labelStyle),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Uzun açıklamalar tabloyu okunmaz hâle getiriyor; kısaltılıyor.
  static String _short(String? value) {
    if (value == null || value.isEmpty) return '—';
    return value.length <= 60 ? value : '${value.substring(0, 60)}…';
  }
}

// ─── Küçük parçalar ─────────────────────────────────────────────────────────

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: items.any((i) => i.$1 == value) ? value : items.first.$1,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: items
          .map((i) => DropdownMenuItem<T>(
                value: i.$1,
                child: Text(i.$2, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) => onChanged(v as T),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? Theme.of(context).textTheme.bodyLarge?.color;

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: TSizes().md, vertical: TSizes().sm),
      decoration: BoxDecoration(
        color: (color ?? Colors.grey).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(TSizes().cardRadiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$value',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: tone, fontWeight: FontWeight.bold)),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.color, required this.icon, required this.text});

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(TSizes().sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(TSizes().cardRadiusSm),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          SizedBox(width: TSizes().sm),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.labelMedium),
          ),
        ],
      ),
    );
  }
}
