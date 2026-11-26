import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../product_management/models/product_model.dart';
import '../../../../controllers/customer_product_rules_controller.dart';
import '../../../../models/customer_product_rule_model.dart';

/// Şirketin ürünlerinde arama → seçilenleri tabloya **taslak** satır olarak
/// ekler (hiçbir şey yazılmaz; "Kaydet" bekler). Taslak (yayında olmayan)
/// ürünler de listelenir — "her zaman göster" onlar için var (K35.10).
void showAddProductsDialog(BuildContext context) {
  showDialog(context: context, builder: (_) => const _AddProductsDialog());
}

class _AddProductsDialog extends StatefulWidget {
  const _AddProductsDialog();

  @override
  State<_AddProductsDialog> createState() => _AddProductsDialogState();
}

class _AddProductsDialogState extends State<_AddProductsDialog> {
  final controller = CustomerProductRulesController.instance;
  final _search = TextEditingController();
  Timer? _debounce;

  List<ProductModel> _results = const [];
  final Map<String, ProductModel> _picked = {};
  bool _loading = false;
  String _error = '';
  String _lastQuery = '';
  late String _visibility;

  @override
  void initState() {
    super.initState();
    // "Yalnız seçilenler" modunda eklemenin amacı neredeyse hep göstermek.
    _visibility = controller.selectedOnly ? CatalogVisibility.visible : CatalogVisibility.byDefault;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _run(text));
  }

  Future<void> _run(String text) async {
    final q = text.trim();
    if (q.length < 2) {
      setState(() {
        _results = const [];
        _error = '';
        _lastQuery = q;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
      _lastQuery = q;
    });
    try {
      final found = await controller.searchProducts(q);
      if (!mounted || q != _lastQuery) return;
      setState(() => _results = found);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _add() {
    final added = controller.addProducts(_picked.values.toList(), _visibility);
    Navigator.of(context).pop();
    if (added > 0) {
      TLoaders.successSnackBar(
        title: TTexts.customerRulesAddedTitle.tr,
        message: TTexts.customerRulesAddedBody.trParams({'count': '$added'}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!;
    final block = controller.company;

    return AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(
        text: '${TTexts.customerRulesAddProducts.tr} · ${block?.displayName ?? ''}',
        icon: Iconsax.add_circle,
      ),
      content: SizedBox(
        width: 760,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _search,
              autofocus: true,
              onChanged: _onChanged,
              onSubmitted: _run,
              decoration: InputDecoration(
                isDense: true,
                labelText: TTexts.customerRulesSearchProducts.tr,
                prefixIcon: const Icon(Iconsax.search_normal),
                suffixIcon: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
              ),
            ),
            SizedBox(height: TSizes().xs),
            Text(TTexts.customerRulesSearchHint.tr, style: small.apply(color: TColors().darkGrey)),
            SizedBox(height: TSizes().sm),
            if (_error.isNotEmpty)
              Text(_error, style: small.apply(color: Colors.red)),
            Expanded(child: _resultList(context)),
            const Divider(),
            Text(TTexts.customerRulesAddAs.tr, style: theme.textTheme.titleSmall),
            SizedBox(height: TSizes().xs),
            SegmentedButton<String>(
              segments: [
                for (final v in CatalogVisibility.all)
                  ButtonSegment(
                    value: v,
                    label: Text(CustomerProductRulesController.visibilityLabel(v)),
                  ),
              ],
              selected: {_visibility},
              onSelectionChanged: (s) => setState(() => _visibility = s.first),
            ),
            SizedBox(height: TSizes().xs),
            Text(
              _visibility == CatalogVisibility.byDefault
                  ? TTexts.customerRulesAddDefaultHint.tr
                  : _visibility == CatalogVisibility.hidden
                      ? TTexts.customerRulesAddHiddenHint.tr
                      : TTexts.customerRulesAddVisibleHint.tr,
              style: small.apply(color: TColors().darkGrey),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(TTexts.close.tr),
        ),
        ElevatedButton.icon(
          onPressed: _picked.isEmpty ? null : _add,
          icon: const Icon(Iconsax.add),
          label: Text(TTexts.customerRulesAddCount.trParams({'count': '${_picked.length}'})),
        ),
      ],
    );
  }

  Widget _resultList(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall!;

    if (_lastQuery.length < 2) {
      return Center(child: Text(TTexts.customerRulesSearchMin.tr, style: small));
    }
    if (!_loading && _results.isEmpty && _error.isEmpty) {
      return Center(child: Text(TTexts.customerRulesSearchNothing.tr, style: small));
    }

    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, i) {
        final p = _results[i];
        final exists = controller.hasRowFor(p.id);
        final picked = _picked.containsKey(p.id);
        final deleted = p.status == 'deleted';
        final missing = p.syncStatus == 'missing_in_erp';

        final details = <String>[
          if ((p.sku ?? '').isNotEmpty) p.sku!,
          if ((p.salesUnitName ?? '').isNotEmpty) p.salesUnitName!,
          if ((p.basePrice ?? 0) > 0)
            '${CustomerRuleLogic.formatMoney(p.basePrice!, controller.currency)}'
                '${p.baseUnit != null ? ' / ${p.baseUnit}' : ''}',
        ];

        final status = <String>[
          if (exists) TTexts.customerRulesAlreadyListed.tr,
          if (deleted)
            TTexts.customerRulesBadgeDeleted.tr
          else if (missing)
            TTexts.customerRulesBadgeMissing.tr
          else if (p.isActive != true)
            TTexts.customerRulesBadgeNotPublished.tr,
        ];

        return CheckboxListTile(
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: exists || picked,
          onChanged: exists
              ? null
              : (v) => setState(() {
                    if (v == true) {
                      _picked[p.id] = p;
                    } else {
                      _picked.remove(p.id);
                    }
                  }),
          title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [details.join(' · '), if (status.isNotEmpty) status.join(' · ')]
                .where((s) => s.isNotEmpty)
                .join('  —  '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: small.apply(
                color: (deleted || missing) ? Colors.red.shade700 : null),
          ),
        );
      },
    );
  }
}
