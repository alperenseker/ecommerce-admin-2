import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../../../../models/customer_product_rule_model.dart';
import 'add_products_dialog.dart';
import 'rules_excel_dialog.dart';

/// Süzgeçler, ürün ekleme, Excel, seçim çubuğu (toplu görünürlük / kuralı
/// kaldır) ve kayıt çubuğu. Yetki yoksa yazan düğmeler kilitli (K33.2);
/// süzgeçler ve Excel indirme açık.
class CustomerRulesToolbar extends StatelessWidget {
  const CustomerRulesToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;
    final theme = Theme.of(context);

    return TContainer(
      child: Obx(() {
        final block = controller.company;
        final canWrite = controller.canWrite;
        final busy = controller.isSaving.value || controller.isLoading.value;
        final filtered = controller.filteredRows;
        final selected = controller.selectedRows.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── süzgeçler + eylemler ──
            Wrap(
              spacing: TSizes().spaceBtwItems,
              runSpacing: TSizes().spaceBtwItems,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    controller: controller.searchController,
                    onChanged: controller.setQuery,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: TTexts.customerRulesSearch.tr,
                      prefixIcon: const Icon(Iconsax.search_normal),
                    ),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('vis-${controller.selectedCode.value}-${controller.visibilityFilter.value}'),
                    initialValue: controller.visibilityFilter.value,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: TTexts.customerRulesVisibility.tr,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(TTexts.customerRulesFilterAll.tr)),
                      for (final v in CatalogVisibility.all)
                        DropdownMenuItem(
                          value: v,
                          child: Text(CustomerProductRulesController.visibilityLabel(v)),
                        ),
                    ],
                    onChanged: (v) => controller.visibilityFilter.value = v,
                  ),
                ),
                FilterChip(
                  label: Text(TTexts.customerRulesFilterSpecial.tr),
                  selected: controller.onlySpecialPrice.value,
                  onSelected: (v) => controller.onlySpecialPrice.value = v,
                ),
                FilterChip(
                  label: Text(TTexts.customerRulesFilterChanged.tr),
                  selected: controller.onlyChanged.value,
                  onSelected: (v) => controller.onlyChanged.value = v,
                ),
                ElevatedButton.icon(
                  onPressed: (block == null || !canWrite || busy)
                      ? null
                      : () => showAddProductsDialog(context),
                  icon: const Icon(Iconsax.add),
                  label: Text(TTexts.customerRulesAddProducts.tr),
                ),
                OutlinedButton.icon(
                  onPressed: (block == null || busy) ? null : () => showRulesExcelDialog(context),
                  icon: const Icon(Iconsax.document_download),
                  label: Text(TTexts.customerRulesExcel.tr),
                ),
                IconButton(
                  tooltip: TTexts.refresh.tr,
                  onPressed: busy ? null : () => _reload(controller),
                  icon: controller.isLoading.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Iconsax.refresh),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── seçim çubuğu ──
            Wrap(
              spacing: TSizes().sm,
              runSpacing: TSizes().sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: filtered.isEmpty ? null : () => controller.selectAllFiltered(true),
                  icon: const Icon(Iconsax.task_square, size: 18),
                  label: Text(TTexts.customerRulesSelectFiltered
                      .trParams({'count': '${filtered.length}'})),
                ),
                if (selected > 0) ...[
                  Text(TTexts.customerRulesSelectedCount.trParams({'count': '$selected'}),
                      style: theme.textTheme.titleSmall),
                  TextButton(
                    onPressed: controller.clearSelection,
                    child: Text(TTexts.customerRulesClearSelection.tr),
                  ),
                  const SizedBox(width: 8),
                  Text('${TTexts.customerRulesVisibility.tr}:', style: theme.textTheme.bodyMedium),
                  for (final v in CatalogVisibility.all)
                    OutlinedButton(
                      onPressed: canWrite ? () => controller.setVisibilityForSelected(v) : null,
                      child: Text(CustomerProductRulesController.visibilityLabel(v)),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                    onPressed: canWrite ? controller.removeSelected : null,
                    icon: const Icon(Iconsax.trash, size: 18),
                    label: Text(TTexts.customerRulesRemoveSelected.tr),
                  ),
                ],
              ],
            ),
            if (selected > 0) ...[
              SizedBox(height: TSizes().xs),
              Text(TTexts.customerRulesBulkHint.tr,
                  style: theme.textTheme.bodySmall!.apply(color: TColors().darkGrey)),
            ],

            // ── kayıt çubuğu ──
            const _SaveBar(),
          ],
        );
      }),
    );
  }

  void _reload(CustomerProductRulesController controller) {
    if (!controller.hasChanges) {
      controller.load();
      return;
    }
    Get.defaultDialog(
      title: TTexts.customerRulesUnsavedTitle.tr,
      middleText: TTexts.customerRulesUnsavedBody.tr,
      textConfirm: TTexts.customerRulesDiscard.tr,
      textCancel: TTexts.cancel.tr,
      onConfirm: () {
        Get.back();
        controller.discardChanges();
        controller.load();
      },
    );
  }
}

/// "Kaydedilmemiş değişiklik: N — Geri al · Kaydet". Metin düzenlemeleri de
/// sayılır (satırların `edits` sayacı).
class _SaveBar extends StatelessWidget {
  const _SaveBar();

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;
    final theme = Theme.of(context);

    return Obx(() {
      final dirty = controller.dirtyRows.length;
      final drafts = controller.rows.where((r) => r.isDraft && r.becomesEmpty).length;
      if (dirty == 0 && drafts == 0) return const SizedBox.shrink();

      final busy = controller.isSaving.value;
      return Padding(
        padding: EdgeInsets.only(top: TSizes().spaceBtwItems),
        child: TContainer(
          padding: EdgeInsets.all(TSizes().sm),
          backgroundColor: Colors.orange.withValues(alpha: 0.12),
          child: Wrap(
            spacing: TSizes().spaceBtwItems,
            runSpacing: TSizes().sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Iconsax.warning_2, size: 18, color: Colors.orange.shade800),
              Text(TTexts.customerRulesUnsavedCount.trParams({'count': '$dirty'}),
                  style: theme.textTheme.titleSmall),
              if (drafts > 0)
                Text(TTexts.customerRulesEmptyDrafts.trParams({'count': '$drafts'}),
                    style: theme.textTheme.bodySmall),
              TextButton.icon(
                onPressed: busy ? null : controller.discardChanges,
                icon: const Icon(Iconsax.undo, size: 18),
                label: Text(TTexts.customerRulesDiscard.tr),
              ),
              ElevatedButton.icon(
                onPressed: (busy || dirty == 0 || !controller.canWrite) ? null : controller.save,
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Iconsax.save_2, size: 18),
                label: Text(TTexts.customerRulesSave.trParams({'count': '$dirty'})),
              ),
            ],
          ),
        ),
      );
    });
  }
}
