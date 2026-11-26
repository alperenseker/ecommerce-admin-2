import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../product_management/models/sales_unit_model.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../../../../models/customer_product_rule_model.dart';

/// Kural tablosu: ürün, SKU, satış birimi, liste fiyatı (müşterinin listesi,
/// taban birim), özel fiyat (taban birim; satış birimi varsa ambalaj fiyatı
/// önizlemesi), görünürlük (+ "müşteri görür mü"), kaynak rozeti, not.
///
/// Hücreler kendi `Obx`'leriyle yeniden çizilir; tablo yalnız satır listesi,
/// süzgeç ya da seçim değişince yeniden kurulur (her tuşta değil).
class CustomerRulesTable extends StatelessWidget {
  const CustomerRulesTable({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;

    return TContainer(
      child: Obx(() {
        final filtered = controller.filteredRows;
        final display = filtered.take(controller.displayedCount.value).toList();
        final canWrite = controller.canWrite && !controller.isSaving.value;
        final priceLocked = controller.priceLocked;
        final selectedOnly = controller.selectedOnly;
        final currency = controller.currency;

        return TDataTable(
          minWidth: 1500,
          dataRowHeight: 88,
          isLoading: controller.isLoading.value,
          allItemsFetched: display.length >= filtered.length,
          hideLoadMore: display.length >= filtered.length,
          loadMoreButtonOnPressed: controller.loadMore,
          emptyWidget: Padding(
            padding: EdgeInsets.all(TSizes().defaultSpace),
            child: Text(
              controller.rows.isEmpty
                  ? TTexts.customerRulesEmpty.tr
                  : TTexts.customerRulesNoMatch.tr,
              textAlign: TextAlign.center,
            ),
          ),
          columns: [
            DataColumn2(label: Text(TTexts.product.tr), size: ColumnSize.L),
            DataColumn2(label: Text(TTexts.sku.tr), fixedWidth: 140),
            DataColumn2(label: Text(TTexts.excelFieldSalesUnitName.tr), fixedWidth: 140),
            DataColumn2(label: Text(TTexts.customerRulesListPrice.tr), fixedWidth: 160),
            DataColumn2(label: Text(TTexts.customerRulesSpecialPrice.tr), fixedWidth: 210),
            DataColumn2(label: Text(TTexts.customerRulesVisibility.tr), fixedWidth: 210),
            DataColumn2(label: Text(TTexts.customerRulesSource.tr), fixedWidth: 80),
            DataColumn2(label: Text(TTexts.customerRulesNote.tr), fixedWidth: 220),
            const DataColumn2(label: SizedBox.shrink(), fixedWidth: 52),
          ],
          rows: display
              .map((row) => DataRow(
                    selected: row.selected.value,
                    onSelectChanged: (v) => row.selected.value = v ?? false,
                    cells: [
                      DataCell(_ProductCell(row: row)),
                      DataCell(Text(row.original.sku ?? '—',
                          maxLines: 2, overflow: TextOverflow.ellipsis)),
                      DataCell(_SalesUnitCell(rule: row.original)),
                      DataCell(_ListPriceCell(rule: row.original, currency: currency)),
                      DataCell(_SpecialPriceCell(
                        row: row,
                        currency: currency,
                        locked: priceLocked,
                        canWrite: canWrite,
                      )),
                      DataCell(_VisibilityCell(
                          row: row, canWrite: canWrite, selectedOnly: selectedOnly)),
                      DataCell(_SourceCell(rule: row.original)),
                      DataCell(_NoteCell(row: row, canWrite: canWrite)),
                      DataCell(_ActionCell(row: row, canWrite: canWrite)),
                    ],
                  ))
              .toList(),
        );
      }),
    );
  }
}

// ─── hücreler ───────────────────────────────────────────────────────────────

Widget _badge(String text, Color color) => Container(
      margin: const EdgeInsets.only(right: 4, top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );

class _ProductCell extends StatelessWidget {
  const _ProductCell({required this.row});

  final RuleRowState row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final rule = row.original;
      final error = row.error.value;
      final removed = row.removed.value;
      final dirty = row.isDirty;

      final badges = <Widget>[
        if (row.isDraft && row.becomesEmpty)
          _badge(TTexts.customerRulesBadgeEmpty.tr, Colors.grey.shade700)
        else if (row.isDraft)
          _badge(TTexts.customerRulesBadgeNew.tr, Colors.blue.shade700),
        if (removed) _badge(TTexts.customerRulesBadgeRemoved.tr, Colors.red.shade700),
        if (!row.isDraft && dirty && !removed)
          _badge(TTexts.customerRulesBadgeChanged.tr, Colors.orange.shade800),
        if (!row.isDraft && !removed && row.becomesEmpty)
          _badge(TTexts.customerRulesBadgeWillRemove.tr, Colors.red.shade700),
        if (rule.isDeleted)
          _badge(TTexts.customerRulesBadgeDeleted.tr, Colors.red.shade700)
        else if (rule.isMissingInErp)
          _badge(TTexts.customerRulesBadgeMissing.tr, Colors.red.shade700)
        else if (!rule.isActive)
          _badge(TTexts.customerRulesBadgeNotPublished.tr, Colors.grey.shade700),
      ];

      return Row(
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
                  rule.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    color: error != null ? Colors.red : null,
                    decoration: removed ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (badges.isNotEmpty) Wrap(children: badges),
                if (error != null)
                  Text(error,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall!.apply(color: Colors.red)),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _SalesUnitCell extends StatelessWidget {
  const _SalesUnitCell({required this.rule});

  final CustomerProductRule rule;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall!;
    if (!rule.hasSalesUnit) {
      return Text(rule.baseUnit ?? '—', style: small);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rule.salesUnitName ?? '—', maxLines: 2, overflow: TextOverflow.ellipsis),
        Text('${SalesUnitRules.formatQty(rule.salesUnitSize!)} ${rule.baseUnit ?? ''}'.trim(),
            style: small),
      ],
    );
  }
}

/// Müşterinin listesinden fiyat: taban birim başına, satış birimi varsa
/// ambalaj başına da.
class _ListPriceCell extends StatelessWidget {
  const _ListPriceCell({required this.rule, required this.currency});

  final CustomerProductRule rule;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall!;
    final price = rule.listPrice;
    final cur = rule.currency ?? currency;
    if (price == null) {
      return Text(TTexts.customerRulesNoListPrice.tr, style: small.apply(color: TColors().darkGrey));
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${CustomerRuleLogic.formatMoney(price, cur)}'
            '${rule.baseUnit != null ? ' / ${rule.baseUnit}' : ''}'),
        if (rule.hasSalesUnit)
          Text(
            '${CustomerRuleLogic.formatMoney(price * rule.salesUnitSize!, cur)} / ${rule.salesUnitName ?? ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small,
          ),
        if (rule.isDraft)
          Text(TTexts.customerRulesListPriceDraft.tr,
              style: small.apply(color: TColors().darkGrey)),
      ],
    );
  }
}

/// Özel fiyat — TABAN birim başına. K35.15: kanal `script` değilse sütun
/// kilitli (sebep sayfanın üstünde bir kez yazılı); uyuyan bir özel fiyat
/// yalnız kaldırılabilir.
class _SpecialPriceCell extends StatelessWidget {
  const _SpecialPriceCell({
    required this.row,
    required this.currency,
    required this.locked,
    required this.canWrite,
  });

  final RuleRowState row;
  final String? currency;
  final bool locked;
  final bool canWrite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!;
    final rule = row.original;
    final cur = rule.currency ?? currency;
    final unit = rule.baseUnit;

    return Obx(() {
      row.watch();
      final removed = row.removed.value;

      if (locked) {
        final stored = rule.specialPrice;
        if (stored == null) {
          return Row(children: [
            Icon(Iconsax.lock, size: 14, color: TColors().darkGrey),
            SizedBox(width: TSizes().xs),
            Text('—', style: small),
          ]);
        }
        final cleared = row.price.text.trim().isEmpty;
        return Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${CustomerRuleLogic.formatMoney(stored, cur)}${unit != null ? ' / $unit' : ''}',
                    style: theme.textTheme.bodyMedium!.copyWith(
                      decoration: cleared || removed ? TextDecoration.lineThrough : null,
                      color: TColors().darkGrey,
                    ),
                  ),
                  Text(
                    cleared ? TTexts.customerRulesPriceWillClear.tr : TTexts.customerRulesPriceSleeping.tr,
                    maxLines: 2,
                    style: small.apply(color: Colors.orange.shade800),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: cleared ? TTexts.customerRulesRestore.tr : TTexts.customerRulesClearPrice.tr,
              iconSize: 18,
              onPressed: (!canWrite || removed)
                  ? null
                  : () {
                      row.price.text = cleared ? CustomerRuleLogic.editText(stored) : '';
                      row.touch();
                    },
              icon: Icon(cleared ? Iconsax.undo : Iconsax.close_circle),
            ),
          ],
        );
      }

      final value = row.priceValue;
      final valid = value != null && !value.isNaN && value > 0;
      String? preview;
      if (valid && rule.hasSalesUnit) {
        preview = '= ${CustomerRuleLogic.formatMoney(value * rule.salesUnitSize!, cur)}'
            ' / ${rule.salesUnitName ?? ''}';
      } else if (valid && rule.listPrice != null && rule.listPrice! > 0) {
        final diff = (value - rule.listPrice!) / rule.listPrice! * 100;
        preview = TTexts.customerRulesVsList.trParams({
          'percent': '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1).replaceAll('.', ',')}',
        });
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: row.price,
            enabled: canWrite && !removed,
            onChanged: (_) => row.touch(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]'))],
            decoration: InputDecoration(
              isDense: true,
              hintText: '—',
              suffixText: '${cur ?? ''}${unit != null ? '/$unit' : ''}',
            ),
          ),
          if (preview != null)
            Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
        ],
      );
    });
  }
}

class _VisibilityCell extends StatelessWidget {
  const _VisibilityCell({required this.row, required this.canWrite, required this.selectedOnly});

  final RuleRowState row;
  final bool canWrite;
  final bool selectedOnly;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall!;

    return Obx(() {
      final removed = row.removed.value;
      final value = row.visibility.value;
      final sees = row.visibleToCustomer(selectedOnly: selectedOnly);
      final rule = row.original;
      final cannotShow = value == CatalogVisibility.visible && rule.cannotForceVisible;

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButton<String>(
            value: value,
            isDense: true,
            isExpanded: true,
            items: [
              for (final v in CatalogVisibility.all)
                DropdownMenuItem(
                  value: v,
                  child: Text(CustomerProductRulesController.visibilityLabel(v),
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (!canWrite || removed)
                ? null
                : (v) {
                    if (v == null) return;
                    row.visibility.value = v;
                    row.touch();
                  },
          ),
          SizedBox(height: TSizes().xs),
          Tooltip(
            message: cannotShow
                ? TTexts.customerRulesCannotForceVisible.tr
                : TTexts.customerRulesSeesHint.tr,
            child: Row(
              children: [
                Icon(sees ? Iconsax.eye : Iconsax.eye_slash,
                    size: 14, color: sees ? Colors.green.shade700 : TColors().darkGrey),
                SizedBox(width: TSizes().xs),
                Flexible(
                  child: Text(
                    cannotShow
                        ? TTexts.customerRulesCannotForceVisibleShort.tr
                        : sees
                            ? TTexts.customerRulesCustomerSees.tr
                            : TTexts.customerRulesCustomerDoesNotSee.tr,
                    overflow: TextOverflow.ellipsis,
                    style: small.apply(
                        color: cannotShow
                            ? Colors.red.shade700
                            : sees
                                ? Colors.green.shade700
                                : TColors().darkGrey),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// Kaynak rozeti — bu dalgada hep "panel" (K35.7); kim/ne zaman ipucunda.
class _SourceCell extends StatelessWidget {
  const _SourceCell({required this.rule});

  final CustomerProductRule rule;

  @override
  Widget build(BuildContext context) {
    if (rule.isDraft) return const Text('—');
    final is1c = rule.source == '1c';
    final color = is1c ? Colors.purple.shade700 : Colors.blueGrey.shade700;
    final when = rule.updatedAt?.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final tip = [
      if (rule.updatedBy != null) rule.updatedBy!,
      if (when != null)
        '${two(when.day)}.${two(when.month)}.${when.year} ${two(when.hour)}:${two(when.minute)}',
    ].join(' · ');

    return Tooltip(
      message: tip.isEmpty ? rule.source : tip,
      child: _badge(is1c ? '1C' : TTexts.customerRulesSourcePanel.tr, color),
    );
  }
}

class _NoteCell extends StatelessWidget {
  const _NoteCell({required this.row, required this.canWrite});

  final RuleRowState row;
  final bool canWrite;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Önce oku: `canWrite && …` kısa devre yaparsa Obx hiçbir gözlenebilir
      // okumamış olur (yetkisiz kullanıcıda GetX hatası).
      final removed = row.removed.value;
      return TextField(
        controller: row.note,
        enabled: canWrite && !removed,
        onChanged: (_) => row.touch(),
        maxLines: 2,
        minLines: 1,
        inputFormatters: [LengthLimitingTextInputFormatter(CustomerRuleLogic.maxNoteLength)],
        decoration: InputDecoration(isDense: true, hintText: TTexts.customerRulesNoteHint.tr),
      );
    });
  }
}

class _ActionCell extends StatelessWidget {
  const _ActionCell({required this.row, required this.canWrite});

  final RuleRowState row;
  final bool canWrite;

  @override
  Widget build(BuildContext context) {
    final controller = CustomerProductRulesController.instance;
    return Obx(() => row.removed.value
        ? IconButton(
            tooltip: TTexts.customerRulesRestore.tr,
            onPressed: canWrite ? () => controller.restoreRow(row) : null,
            icon: const Icon(Iconsax.undo),
          )
        : IconButton(
            tooltip: row.isDraft ? TTexts.customerRulesDropDraft.tr : TTexts.customerRulesRemove.tr,
            onPressed: canWrite ? () => controller.removeRow(row) : null,
            icon: Icon(Iconsax.trash, color: canWrite ? Colors.red.shade700 : null),
          ));
  }
}
