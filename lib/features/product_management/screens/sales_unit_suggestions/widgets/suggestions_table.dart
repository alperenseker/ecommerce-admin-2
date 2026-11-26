import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../controllers/product/sales_unit_service.dart';
import '../../../controllers/product/sales_unit_suggestions_controller.dart';
import '../../../models/sales_unit_model.dart';

/// Öneri tablosu: ürün adı (eşleşen parça vurgulu), önerilen miktar ve ad
/// (düzenlenebilir), seçilenlere verilmiş minimum / adım / palet.
///
/// Satır seçimi bir şey yazmaz; kayıt üst çubuktaki onaylı düğmede.
class SalesUnitSuggestionsTable extends StatelessWidget {
  const SalesUnitSuggestionsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SalesUnitSuggestionsController.instance;
    final scope = AppScopeController.instance;

    return TContainer(
      child: Obx(() {
        final canEdit = SalesUnitService.canWrite && !controller.isSaving.value;
        final filtered = controller.filteredRows;
        final display = filtered.take(controller.displayedCount.value).toList();
        final showCompany = scope.showsMultipleSources;

        return TDataTable(
          minWidth: 1000,
          isLoading: controller.isLoading.value,
          allItemsFetched: display.length >= filtered.length,
          hideLoadMore: display.length >= filtered.length,
          loadMoreButtonOnPressed: controller.loadMore,
          emptyWidget: Padding(
            padding: EdgeInsets.all(TSizes().defaultSpace),
            child: Text(TTexts.salesUnitSuggestionsEmpty.tr),
          ),
          columns: [
            DataColumn2(label: Text(TTexts.product.tr), size: ColumnSize.L),
            if (showCompany)
              DataColumn2(label: Text(TTexts.scopeCompany.tr), fixedWidth: 120),
            DataColumn2(
                label: Text(TTexts.salesUnitSuggestionsMatched.tr), fixedWidth: 150),
            DataColumn2(label: Text(TTexts.salesUnitSizeLabelGeneric.tr), fixedWidth: 130),
            DataColumn2(label: Text(TTexts.salesUnitName.tr), fixedWidth: 230),
            DataColumn2(
                label: Text(TTexts.salesUnitSuggestionsRules.tr), fixedWidth: 190),
          ],
          rows: display
              .map((row) => _buildRow(context, row, controller, scope,
                  canEdit: canEdit, showCompany: showCompany))
              .toList(),
        );
      }),
    );
  }

  DataRow _buildRow(
    BuildContext context,
    SalesUnitSuggestionRow row,
    SalesUnitSuggestionsController controller,
    AppScopeController scope, {
    required bool canEdit,
    required bool showCompany,
  }) {
    final theme = Theme.of(context);
    final s = row.suggestion;
    final error = row.error.value;
    final rules = SalesUnitService.rulesSummary(
      minOrderQty: row.minOrderQty.value,
      orderStep: row.orderStep.value,
      unitsPerPallet: row.unitsPerPallet.value,
    );

    return DataRow(
      selected: row.selected.value,
      onSelectChanged: (value) => row.selected.value = value ?? false,
      cells: [
        // Ürün: ad + (yayında değilse) rozet + satır hatası
        DataCell(
          Row(
            children: [
              if (error != null) ...[
                Tooltip(
                  message: error,
                  child: const Icon(Iconsax.danger, color: Colors.red, size: 18),
                ),
                SizedBox(width: TSizes().xs),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge!
                          .apply(color: error != null ? Colors.red : null),
                    ),
                    Text(
                      [
                        s.isSet
                            ? TTexts.salesUnitSuggestionsKindSet.tr
                            : TTexts.salesUnitSuggestionsKindWeight.tr,
                        if (!s.isActive) TTexts.salesUnitSuggestionsInactive.tr,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (showCompany)
          DataCell(scope.sourceChip(s.erpSource, compact: true)),

        // Addaki eşleşen parça
        DataCell(
          TContainer(
            padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: 2),
            backgroundColor: Colors.amber.withValues(alpha: 0.2),
            child: Text(s.matchedText, style: theme.textTheme.labelLarge),
          ),
        ),

        // Önerilen miktar (düzenlenebilir)
        DataCell(
          TextField(
            controller: row.size,
            enabled: canEdit,
            onChanged: (_) => row.error.value = null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: InputDecoration(
              isDense: true,
              suffixText: s.baseUnit ?? '',
            ),
          ),
        ),

        // Önerilen ad (düzenlenebilir)
        DataCell(
          TextField(
            controller: row.name,
            enabled: canEdit,
            onChanged: (_) => row.error.value = null,
            inputFormatters: [
              LengthLimitingTextInputFormatter(SalesUnitRules.maxNameLength),
            ],
            decoration: const InputDecoration(isDense: true),
          ),
        ),

        // Minimum / adım / palet (üst çubuktan verilir)
        DataCell(
          Row(
            children: [
              Expanded(
                child: Text(
                  rules.isEmpty ? '—' : rules,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (rules.isNotEmpty)
                IconButton(
                  tooltip: TTexts.salesUnitSuggestionsClearRules.tr,
                  onPressed: canEdit ? () => controller.clearRowRules(row) : null,
                  icon: const Icon(Iconsax.close_circle, size: 18),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
