import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/product/sales_unit_service.dart';
import '../../../controllers/product/sales_unit_suggestions_controller.dart';
import '../../../models/sales_unit_model.dart';

/// Öneriler ekranının üst kısmı: açıklama, sunucu özeti, süzgeçler,
/// "seçilenlere minimum / adım / palet" alanları ve onaylı kayıt.
///
/// Yetki yoksa yazan kontroller **kilitli** ve sebebi yazılı (K33.2);
/// öneriler yine görünür.
class SalesUnitSuggestionsToolbar extends StatelessWidget {
  const SalesUnitSuggestionsToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SalesUnitSuggestionsController.instance;
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall!.apply(color: TColors().darkGrey);

    return TContainer(
      child: Obx(() {
        final canWrite = SalesUnitService.canWrite;
        final busy = controller.isSaving.value || controller.isLoading.value;
        final filtered = controller.filteredRows;
        final selected = controller.selectedRows.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(TTexts.salesUnitSuggestionsIntro.tr, style: theme.textTheme.bodyMedium),
            if (controller.serverMessage.value.isNotEmpty) ...[
              SizedBox(height: TSizes().xs),
              Text(controller.serverMessage.value, style: hintStyle),
            ],
            if (controller.loadError.value.isNotEmpty) ...[
              SizedBox(height: TSizes().xs),
              Text(controller.loadError.value,
                  style: theme.textTheme.bodySmall!.apply(color: Colors.red)),
            ],
            if (!canWrite) ...[
              SizedBox(height: TSizes().xs),
              Text(TTexts.salesUnitNoPermission.tr,
                  style: theme.textTheme.bodySmall!.apply(color: Colors.orange.shade800)),
            ],
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Süzgeçler ──────────────────────────────────────────────
            Wrap(
              spacing: TSizes().spaceBtwItems,
              runSpacing: TSizes().spaceBtwItems,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: controller.searchController,
                    onChanged: controller.setQuery,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: TTexts.salesUnitSuggestionsSearch.tr,
                      prefixIcon: const Icon(Iconsax.search_normal),
                    ),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String?>(
                    initialValue: controller.kindFilter.value,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: TTexts.salesUnitSuggestionsKind.tr,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(TTexts.salesUnitSuggestionsAll.tr)),
                      DropdownMenuItem(value: 'set', child: Text(TTexts.salesUnitSuggestionsKindSet.tr)),
                      DropdownMenuItem(value: 'weight', child: Text(TTexts.salesUnitSuggestionsKindWeight.tr)),
                    ],
                    onChanged: controller.setKind,
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<double?>(
                    // Liste yenilenince seçili miktar kaybolabiliyor; anahtar
                    // değişsin ki alan yeni değeri göstersin.
                    key: ValueKey('size-${controller.sizeFilter.value}-${controller.rows.length}'),
                    initialValue: controller.sizeFilter.value,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: TTexts.salesUnitSuggestionsSize.tr,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text(TTexts.salesUnitSuggestionsAll.tr)),
                      for (final entry in controller.sizeCounts)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text('${SalesUnitRules.formatQty(entry.key)} (${entry.value})'),
                        ),
                    ],
                    onChanged: controller.setSize,
                  ),
                ),
                IconButton(
                  tooltip: TTexts.salesUnitSuggestionsReload.tr,
                  onPressed: busy ? null : controller.load,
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
            const Divider(),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Seçim ──────────────────────────────────────────────────
            Wrap(
              spacing: TSizes().sm,
              runSpacing: TSizes().sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: filtered.isEmpty || busy
                      ? null
                      : () => controller.selectFiltered(true),
                  icon: const Icon(Iconsax.task_square, size: 18),
                  label: Text(TTexts.salesUnitSelectAll
                      .trParams({'count': '${filtered.length}'})),
                ),
                if (selected > 0) ...[
                  Text(
                    TTexts.salesUnitSelectedCount.trParams({'count': '$selected'}),
                    style: theme.textTheme.titleSmall,
                  ),
                  TextButton(
                    onPressed: busy ? null : controller.clearSelection,
                    child: Text(TTexts.salesUnitClearSelection.tr),
                  ),
                ],
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Seçilenlere minimum / adım / palet ─────────────────────
            Wrap(
              spacing: TSizes().sm,
              runSpacing: TSizes().sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(TTexts.salesUnitSuggestionsRulesTitle.tr,
                    style: theme.textTheme.titleSmall),
                _countField(controller.ruleMin, TTexts.salesUnitMinOrderQty.tr, canWrite && !busy),
                _countField(controller.ruleStep, TTexts.salesUnitOrderStep.tr, canWrite && !busy),
                _countField(controller.rulePallet, TTexts.salesUnitUnitsPerPallet.tr, canWrite && !busy),
                OutlinedButton(
                  onPressed: canWrite && !busy && selected > 0
                      ? () {
                          final problem = controller.applyRulesToSelected();
                          if (problem != null) {
                            TNotificationOverlay.warning(context: context, title: problem);
                          }
                        }
                      : null,
                  child: Text(TTexts.salesUnitSuggestionsSetRules.tr),
                ),
              ],
            ),
            SizedBox(height: TSizes().xs),
            Text(TTexts.salesUnitSuggestionsRulesHint.tr, style: hintStyle),
            SizedBox(height: TSizes().spaceBtwItems),

            // ── Kayıt (onaylı) ─────────────────────────────────────────
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: canWrite && !busy && selected > 0
                    ? () => _confirmAndApply(context, controller)
                    : null,
                icon: controller.isSaving.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Iconsax.tick_circle, size: 18),
                label: Text(TTexts.salesUnitSuggestionsApplySelected
                    .trParams({'count': '$selected'})),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _countField(TextEditingController c, String label, bool enabled) {
    return SizedBox(
      width: 130,
      child: TextField(
        controller: c,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(isDense: true, labelText: label),
      ),
    );
  }

  /// K35.1 — onaysız hiçbir şey yazılmaz: ne yazılacağı (ilk satırlar ve
  /// toplam) gösterilir, admin onaylarsa kaydedilir.
  Future<void> _confirmAndApply(
      BuildContext context, SalesUnitSuggestionsController controller) async {
    final selected = controller.selectedRows;
    if (selected.isEmpty) return;

    final sample = selected.take(6).map((row) {
      final rules = SalesUnitService.rulesSummary(
        minOrderQty: row.minOrderQty.value,
        orderStep: row.orderStep.value,
        unitsPerPallet: row.unitsPerPallet.value,
      );
      return '• ${row.suggestion.name}\n   → ${row.name.text.trim()} '
          '(${row.size.text.trim()} ${row.suggestion.baseUnit ?? ''})'
          '${rules.isEmpty ? '' : ' · $rules'}';
    }).join('\n');
    final more = selected.length > 6 ? '\n… +${selected.length - 6}' : '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TColors().lightBackground,
        title: Text(TTexts.salesUnitSuggestionsConfirmTitle.tr),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Text(
              '${TTexts.salesUnitSuggestionsConfirm.trParams({'count': '${selected.length}'})}'
              '\n\n$sample$more',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(TTexts.cancel.tr),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(TTexts.salesUnitApply.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) await controller.applySelected();
  }
}
