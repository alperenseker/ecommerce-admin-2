import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
// iconsax geçişli bağımlılık (pubspec'te dependency_overrides → vendor/);
// projedeki diğer dosyalardaki aynı uyarı.
// ignore: depend_on_referenced_packages
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../features/erp_management/controllers/app_scope_controller.dart';
import '../../../features/erp_management/models/erp_source_model.dart';
import '../../../features/erp_management/models/warehouse_model.dart';
import '../../../utils/constants/text_strings.dart';

/// FAZ 46 — **depo çoklu seçimi**: form alanı görünümünde bir kutu, dokununca
/// şirket şirket gruplu seçim penceresi açılır.
///
/// Ürün listesinin süzgeç panelinde ([compact]) ve Excel penceresinin
/// indirme sekmesinde kullanılıyor. Seçim pencerede "Применить" ile biter:
/// her kutucukta istek atılmaz.
class WarehouseMultiSelectField extends StatelessWidget {
  const WarehouseMultiSelectField({
    super.key,
    required this.warehouses,
    required this.selected,
    required this.onChanged,
    this.loading = false,
    this.compact = false,
    this.enabled = true,
    this.helperText,
  });

  final List<WarehouseModel> warehouses;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// Seçimin sonucu sunucudan okunuyor (kutuda dönen gösterge).
  final bool loading;

  /// Süzgeç paneli görünümü (dar, küçük yazı, etiketsiz).
  final bool compact;
  final bool enabled;
  final String? helperText;

  List<WarehouseModel> get _chosen =>
      warehouses.where((w) => selected.contains(w.guid)).toList();

  bool get _manyCompanies =>
      warehouses.map((w) => w.sourceKey).toSet().length > 1;

  String _label(WarehouseModel warehouse) => _manyCompanies
      ? '${WarehouseLabels.company(warehouse)} · ${warehouse.name}'
      : warehouse.name;

  String _summary(List<WarehouseModel> chosen) {
    if (chosen.isEmpty) return TTexts.warehouseFilterAll.tr;
    if (chosen.length == 1) return _label(chosen.first);
    // Geniş alanda adlar yan yana sığıyor; dar panelde sayı + aşağıda liste.
    return compact
        ? TTexts.warehouseFilterSelectedCount
            .trParams({'count': '${chosen.length}'})
        : chosen.map(_label).join(', ');
  }

  Future<void> _open(BuildContext context) async {
    final result = await showWarehousePickerDialog(
      context,
      warehouses: warehouses,
      selected: selected,
    );
    if (result == null || setEquals(result, selected)) return;
    onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chosen = _chosen;
    final canOpen = enabled && !loading && warehouses.isNotEmpty;

    final Widget suffix;
    if (loading) {
      suffix = Padding(
        padding: EdgeInsets.all(compact ? 6 : 10),
        child: const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (chosen.isNotEmpty && enabled) {
      suffix = Tooltip(
        message: TTexts.warehouseFilterReset.tr,
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: () => onChanged(<String>{}),
          child: Padding(
            padding: EdgeInsets.all(compact ? 6 : 8),
            child: Icon(Icons.close, size: compact ? 16 : 18),
          ),
        ),
      );
    } else {
      suffix = Padding(
        padding: EdgeInsets.all(compact ? 4 : 8),
        child: Icon(Icons.arrow_drop_down, size: compact ? 20 : 24),
      );
    }

    final decoration = compact
        // `_CompactRangeRow` ile aynı kutu (süzgeç panelinin diğer alanları).
        ? InputDecoration(
            enabled: enabled,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
            ),
            suffixIcon: suffix,
            suffixIconConstraints:
                const BoxConstraints(minWidth: 28, minHeight: 28),
          )
        // Excel penceresindeki açılır listelerle aynı görünüm.
        : InputDecoration(
            enabled: enabled,
            labelText: TTexts.warehouseFilterLabel.tr,
            helperText: helperText,
            helperMaxLines: 2,
            isDense: true,
            suffixIcon: suffix,
          );

    final textStyle = compact
        ? TextStyle(
            fontSize: 12,
            color: chosen.isEmpty ? Colors.grey.shade600 : null,
          )
        : theme.textTheme.bodyMedium
            ?.copyWith(color: chosen.isEmpty ? TColors().darkGrey : null);

    final field = Tooltip(
      message: chosen.length > 1 ? chosen.map(_label).join('\n') : '',
      waitDuration: const Duration(milliseconds: 400),
      child: InkWell(
        onTap: canOpen ? () => _open(context) : null,
        borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
        child: InputDecorator(
          decoration: decoration,
          child: Text(
            _summary(chosen),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          ),
        ),
      ),
    );

    if (!compact || chosen.length < 2) return field;

    // Dar panelde birden çok seçim: adlar kutunun altında (en çok 4).
    final small = TextStyle(fontSize: 11, color: Colors.grey.shade600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        field,
        SizedBox(height: TSizes().xs),
        for (final warehouse in chosen.take(4))
          Text(
            '• ${_label(warehouse)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small,
          ),
        if (chosen.length > 4) Text('+${chosen.length - 4}', style: small),
      ],
    );
  }
}

/// Depo seçim penceresi. Seçilen GUID kümesini döndürür; vazgeçilirse `null`.
Future<Set<String>?> showWarehousePickerDialog(
  BuildContext context, {
  required List<WarehouseModel> warehouses,
  required Set<String> selected,
}) {
  return showDialog<Set<String>>(
    context: context,
    builder: (_) => _WarehousePickerDialog(
      warehouses: warehouses,
      initial: selected,
    ),
  );
}

class _WarehousePickerDialog extends StatefulWidget {
  const _WarehousePickerDialog({
    required this.warehouses,
    required this.initial,
  });

  final List<WarehouseModel> warehouses;
  final Set<String> initial;

  @override
  State<_WarehousePickerDialog> createState() => _WarehousePickerDialogState();
}

class _WarehousePickerDialogState extends State<_WarehousePickerDialog> {
  // Listede olmayan (eskimiş) seçim pencereye taşınmaz.
  late final Set<String> _selected = widget.initial
      .where((guid) => widget.warehouses.any((w) => w.guid == guid))
      .toSet();

  void _toggle(String guid, bool value) => setState(() {
        if (value) {
          _selected.add(guid);
        } else {
          _selected.remove(guid);
        }
      });

  void _toggleGroup(List<WarehouseModel> group) {
    final allSelected = group.every((w) => _selected.contains(w.guid));
    setState(() {
      for (final warehouse in group) {
        if (allSelected) {
          _selected.remove(warehouse.guid);
        } else {
          _selected.add(warehouse.guid);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = WarehouseModel.groupBySource(widget.warehouses);
    final grouped = groups.length > 1;

    return AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(
        text: TTexts.warehousePickerTitle.tr,
        icon: Iconsax.building_4,
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              TTexts.warehousePickerHint.tr,
              style: theme.textTheme.bodySmall!.apply(color: TColors().darkGrey),
            ),
            SizedBox(height: TSizes().spaceBtwItems),
            Flexible(
              child: TContainer(
                backgroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: TSizes().sm,
                  vertical: TSizes().xs,
                ),
                // Satırların mürekkep efekti renkli kutunun altında kalmasın.
                child: Material(
                  type: MaterialType.transparency,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final group in groups) ...[
                          if (grouped) _groupHeader(group.value),
                          for (final warehouse in group.value)
                            WarehouseOptionTile(
                              warehouse: warehouse,
                              selected: _selected.contains(warehouse.guid),
                              onChanged: (value) =>
                                  _toggle(warehouse.guid, value),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _selected.isEmpty ? null : () => setState(_selected.clear),
          child: Text(TTexts.warehousePickerClear.tr),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TTexts.cancel.tr),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.of(context).pop(Set<String>.of(_selected)),
          icon: const Icon(Iconsax.tick_circle, size: 18),
          label: Text(TTexts.warehousePickerApply.tr),
        ),
      ],
    );
  }

  /// superAdmin "Tüm şirketler"deyken depolar şirket rozetinin altında.
  Widget _groupHeader(List<WarehouseModel> group) {
    final allSelected = group.every((w) => _selected.contains(w.guid));

    return Padding(
      padding: EdgeInsets.only(top: TSizes().sm),
      child: Row(
        children: [
          WarehouseLabels.companyChip(group.first),
          const Spacer(),
          TextButton(
            onPressed: () => _toggleGroup(group),
            child: Text(allSelected
                ? TTexts.warehousePickerClearGroup.tr
                : TTexts.warehousePickerSelectGroup.tr),
          ),
        ],
      ),
    );
  }
}

/// Tek depo satırı: kutucuk, ad ve depoda şu an stoğu olan ürün sayısı.
/// Seçim penceresinde ve şirket kartındaki "site stoğu depoları"nda aynı.
///
/// ⚠️ `CheckboxListTile`: renkli bir kutunun içine konacaksa arada bir
/// `Material` olmalı (yoksa mürekkep efekti görünmez, debug'da uyarı).
class WarehouseOptionTile extends StatelessWidget {
  const WarehouseOptionTile({
    super.key,
    required this.warehouse,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final WarehouseModel warehouse;
  final bool selected;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final empty = warehouse.productsInStock == 0;
    final tone = empty ? Colors.grey : TColors().primary;

    return CheckboxListTile(
      value: selected,
      onChanged: enabled ? (value) => onChanged(value ?? false) : null,
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Row(
        children: [
          Expanded(
            child: Text(
              warehouse.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          SizedBox(width: TSizes().sm),
          // Ürün listesi sekmelerindeki sayı rozetiyle aynı görünüm.
          Tooltip(
            message: TTexts.warehouseProductsInStock.tr,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${warehouse.productsInStock}',
                style: TextStyle(color: tone, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Deponun şirketine ait gösterim yardımcıları (ad, rozet).
class WarehouseLabels {
  WarehouseLabels._();

  static ErpSourceModel? _source(WarehouseModel warehouse) {
    if (!Get.isRegistered<AppScopeController>()) return null;
    final scope = AppScopeController.instance;
    return scope.sourceOf(warehouse.erpSourceId) ??
        scope.sourceOf(warehouse.erpSourceCode);
  }

  /// Şirketin görünen adı; çözülemezse kodu.
  static String company(WarehouseModel warehouse) {
    final source = _source(warehouse);
    if (source != null && source.displayName.isNotEmpty) {
      return source.displayName;
    }
    return warehouse.erpSourceCode.isNotEmpty
        ? warehouse.erpSourceCode
        : warehouse.erpSourceId;
  }

  /// Panelin her yerindeki şirket rozeti (renk koda göre sabit).
  static Widget companyChip(WarehouseModel warehouse) {
    final source = _source(warehouse);
    if (source == null) return Text(company(warehouse));
    return AppScopeController.instance.sourceChip(source.id);
  }
}
