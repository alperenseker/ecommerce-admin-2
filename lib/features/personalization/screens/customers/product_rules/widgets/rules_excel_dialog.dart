import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../../../../models/customer_product_rule_model.dart';

/// Kural Excel'i: indir → düzenle → yükle (müşteri × şirket dosyası).
///
/// Yükleme iki adımlı (ürün Excel'iyle aynı karar): önce sunucu "ne olacak"
/// der (`dryRun`), admin gördükten sonra uygular. Tek satır hatalıysa hiçbir
/// şey yazılmaz. Başka müşterinin dosyası sunucuda reddedilir.
void showRulesExcelDialog(BuildContext context) {
  final controller = CustomerProductRulesController.instance;
  controller.resetImport();
  showDialog(context: context, builder: (_) => const _RulesExcelDialog())
      .then((_) => controller.resetImport());
}

class _RulesExcelDialog extends StatelessWidget {
  const _RulesExcelDialog();

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;
    final block = controller.company;

    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        backgroundColor: TColors().lightBackground,
        title: TTextWithIcon(
          text: '${TTexts.customerRulesExcel.tr} · ${block?.displayName ?? ''}',
          icon: Iconsax.document_download,
        ),
        content: SizedBox(
          width: 760,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                TTexts.customerRulesExcelIntro.trParams({
                  'customer': controller.customerName.value,
                  'company': block?.displayName ?? '',
                }),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              SizedBox(height: TSizes().xs),
              Text(TTexts.customerRulesExcelColumnsHint.tr,
                  style: Theme.of(context).textTheme.labelMedium),
              if (controller.priceLocked) ...[
                SizedBox(height: TSizes().xs),
                Text(TTexts.customerRulesExcelPriceLocked.tr,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium!
                        .apply(color: Colors.orange.shade800)),
              ],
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
                height: 400,
                child: TabBarView(
                  children: [
                    SingleChildScrollView(child: _ExportPane(controller: controller)),
                    _ImportPane(controller: controller),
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

class _ExportPane extends StatefulWidget {
  const _ExportPane({required this.controller});

  final CustomerProductRulesController controller;

  @override
  State<_ExportPane> createState() => _ExportPaneState();
}

class _ExportPaneState extends State<_ExportPane> {
  bool _allProducts = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final small = Theme.of(context).textTheme.bodySmall!.apply(color: TColors().darkGrey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RadioGroup<bool>(
          groupValue: _allProducts,
          onChanged: (v) => setState(() => _allProducts = v ?? false),
          child: Column(
            children: [
              RadioListTile<bool>(
                value: false,
                contentPadding: EdgeInsets.zero,
                title: Text(TTexts.customerRulesExportOnlyRules.tr),
                subtitle: Text(TTexts.customerRulesExportOnlyRulesHint.tr, style: small),
              ),
              RadioListTile<bool>(
                value: true,
                contentPadding: EdgeInsets.zero,
                title: Text(TTexts.customerRulesExportAll.tr),
                subtitle: Text(TTexts.customerRulesExportAllHint.tr, style: small),
              ),
            ],
          ),
        ),
        SizedBox(height: TSizes().spaceBtwItems),
        Obx(() => ElevatedButton.icon(
              onPressed: controller.isExporting.value
                  ? null
                  : () => controller.exportExcel(allProducts: _allProducts),
              icon: controller.isExporting.value
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Iconsax.document_download),
              label: Text(TTexts.excelDownloadTab.tr),
            )),
        SizedBox(height: TSizes().sm),
        Text(TTexts.customerRulesExportUnsavedHint.tr, style: small),
      ],
    );
  }
}

// ─── Yükleme ────────────────────────────────────────────────────────────────

class _ImportPane extends StatelessWidget {
  const _ImportPane({required this.controller});

  final CustomerProductRulesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!;

    return Obx(() {
      final preview = controller.importPreview.value;
      final applied = controller.importApplied.value;
      final busy = controller.isImporting.value;
      final result = applied ?? preview;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: TSizes().spaceBtwItems,
            runSpacing: TSizes().sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: (busy || !controller.canWrite) ? null : controller.pickAndPreview,
                icon: busy
                    ? const SizedBox(
                        width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Iconsax.document_upload),
                label: Text(TTexts.customerRulesPickFile.tr),
              ),
              if (controller.pickedFileName.value.isNotEmpty)
                Text(controller.pickedFileName.value, style: small),
              ElevatedButton.icon(
                onPressed: controller.canApplyImport ? controller.applyImport : null,
                icon: const Icon(Iconsax.tick_circle),
                label: Text(TTexts.customerRulesApplyFile.tr),
              ),
            ],
          ),
          if (controller.hasChanges && preview != null && applied == null) ...[
            SizedBox(height: TSizes().xs),
            Text(TTexts.customerRulesImportUnsaved.tr,
                style: small.apply(color: Colors.orange.shade800)),
          ],
          if (controller.importWarning.value.isNotEmpty) ...[
            SizedBox(height: TSizes().xs),
            Text(controller.importWarning.value,
                style: small.apply(color: Colors.orange.shade800)),
          ],
          if (controller.importError.value.isNotEmpty) ...[
            SizedBox(height: TSizes().xs),
            Text(controller.importError.value, style: small.apply(color: Colors.red)),
          ],
          if (result != null) ...[
            SizedBox(height: TSizes().sm),
            Text(
              applied != null
                  ? TTexts.customerRulesImportApplied.tr
                  : result.hasErrors
                      ? TTexts.customerRulesImportHasErrors.trParams({'count': '${result.errorCount}'})
                      : result.hasChanges
                          ? TTexts.customerRulesImportPreview.tr
                          : TTexts.customerRulesImportNoChanges.tr,
              style: theme.textTheme.titleSmall!.apply(
                color: applied != null
                    ? Colors.green.shade700
                    : result.hasErrors
                        ? Colors.red
                        : null,
              ),
            ),
            Text(
              TTexts.customerRulesImportSummary.trParams({
                'read': '${result.rowsRead}',
                'inserted': '${result.inserted}',
                'updated': '${result.updated}',
                'deleted': '${result.deleted}',
                'unchanged': '${result.unchanged}',
                'errors': '${result.errorCount}',
              }),
              style: small,
            ),
            for (final e in result.fileErrors)
              Text(e, style: small.apply(color: Colors.red)),
            SizedBox(height: TSizes().sm),
            Expanded(child: _ChangeList(result: result)),
          ] else
            const Spacer(),
        ],
      );
    });
  }
}

/// Önizlemenin satırları: önce hatalılar, sonra değişenler (aynı kalanlar
/// listelenmez; sayısı özette).
class _ChangeList extends StatelessWidget {
  const _ChangeList({required this.result});

  final CustomerRuleImportResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!;
    final rows = [
      ...result.changes.where((c) => c.isError),
      ...result.changes.where((c) => !c.isError && c.action != 'unchanged'),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    String price(double? v) => v == null ? '—' : CustomerRuleLogic.editText(v);
    String vis(String v) => CustomerProductRulesController.visibilityLabel(v);

    return ListView.separated(
      itemCount: rows.length,
      separatorBuilder: (_, __) => const Divider(height: 8),
      itemBuilder: (context, i) {
        final c = rows[i];
        final color = switch (c.action) {
          'error' => Colors.red,
          'delete' => Colors.red.shade700,
          'insert' => Colors.blue.shade700,
          _ => Colors.orange.shade800,
        };
        final changes = <String>[
          if (c.oldSpecialPrice != c.newSpecialPrice)
            '${TTexts.customerRulesSpecialPrice.tr}: ${price(c.oldSpecialPrice)} → ${price(c.newSpecialPrice)}',
          if (c.oldVisibility != c.newVisibility)
            '${TTexts.customerRulesVisibility.tr}: ${vis(c.oldVisibility)} → ${vis(c.newVisibility)}',
          if ((c.oldNote ?? '') != (c.newNote ?? ''))
            '${TTexts.customerRulesNote.tr}: ${c.oldNote ?? '—'} → ${c.newNote ?? '—'}',
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('#${c.row}  ', style: small),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(_actionLabel(c.action),
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(c.productName ?? c.productId ?? '—',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
            for (final line in changes) Text(line, style: small),
            for (final e in c.errors) Text('• $e', style: small.apply(color: Colors.red)),
            for (final w in c.warnings) Text('• $w', style: small.apply(color: Colors.orange.shade800)),
          ],
        );
      },
    );
  }

  static String _actionLabel(String action) => switch (action) {
        'insert' => TTexts.customerRulesActionInsert.tr,
        'update' => TTexts.customerRulesActionUpdate.tr,
        'delete' => TTexts.customerRulesActionDelete.tr,
        'error' => TTexts.customerRulesActionError.tr,
        _ => TTexts.customerRulesActionUnchanged.tr,
      };
}
