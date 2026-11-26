import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/product_controller.dart';
import '../../../../controllers/product/sales_unit_service.dart';
import '../../../../models/product_model.dart';
import '../../../../models/sales_unit_model.dart';

/// FAZ 37 — ürün listesinde **seçili ürünlere toplu satış birimi**.
///
/// Yalnız doldurulan alanlar uygulanır; boş alan ürünün kayıtlı değerini
/// korur. Uç satırı bütün yazdığı için (Faz 36) her ürünün satırı burada
/// kayıtlı değerlerle tamamlanıp öyle gönderilir.
Future<void> showSalesUnitBulkDialog(BuildContext context) {
  final products = ProductController.instance.selectedProducts;
  if (products.isEmpty || !SalesUnitService.canWrite) return Future.value();

  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SalesUnitBulkDialog(products: products),
  );
}

/// Diyaloğun hesapladığı yazma planı.
class _BulkPlan {
  final rows = <SalesUnitRow>[];

  /// Satış birimi olmayan ve ad + miktar verilmeyen ürünler.
  int skipped = 0;

  /// Değerleri zaten girilenle aynı olan ürünler (gönderilmez).
  int unchanged = 0;

  /// Hiçbir alan doldurulmadı.
  bool empty = true;

  /// Bir alan geçersiz (doğrulayıcı mesajı alanın altında).
  bool invalid = false;

  static _BulkPlan compute(
    List<ProductModel> products, {
    required String nameText,
    required String sizeText,
    required String minText,
    required String stepText,
    required String palletText,
  }) {
    final plan = _BulkPlan();
    final texts = [nameText, sizeText, minText, stepText, palletText];
    plan.empty = texts.every((t) => t.trim().isEmpty);
    if (plan.empty) return plan;

    final name = nameText.trim();
    final size = SalesUnitRules.parseSize(sizeText);
    final min = SalesUnitRules.parseCount(minText);
    final step = SalesUnitRules.parseCount(stepText);
    final pallet = SalesUnitRules.parseCount(palletText);

    plan.invalid = SalesUnitService.nameError(name) != null ||
        SalesUnitService.sizeError(sizeText) != null ||
        [min, step, pallet].contains(-1);
    if (plan.invalid) return plan;

    for (final product in products) {
      final current = product.salesUnitRow;
      final rowSize = size ?? current.salesUnitSize;
      final rowName = name.isNotEmpty ? name : (current.salesUnitName ?? '');

      // Satış birimi olmayan üründe kurallar tek başına yazılamaz (sunucu
      // miktarsız satırı "kaldır" sayar) ve ad ile miktar birlikte gerekir.
      if (rowSize == null || rowName.trim().isEmpty) {
        plan.skipped++;
        continue;
      }

      final row = SalesUnitRow(
        productId: product.id,
        salesUnitName: rowName,
        salesUnitSize: rowSize,
        minOrderQty: min ?? current.minOrderQty,
        orderStep: step ?? current.orderStep,
        unitsPerPallet: pallet ?? current.unitsPerPallet,
      );

      if (row.sameAs(current)) {
        plan.unchanged++;
      } else {
        plan.rows.add(row);
      }
    }

    return plan;
  }
}

class _SalesUnitBulkDialog extends StatefulWidget {
  const _SalesUnitBulkDialog({required this.products});

  final List<ProductModel> products;

  @override
  State<_SalesUnitBulkDialog> createState() => _SalesUnitBulkDialogState();
}

class _SalesUnitBulkDialogState extends State<_SalesUnitBulkDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _size = TextEditingController();
  final _min = TextEditingController();
  final _step = TextEditingController();
  final _pallet = TextEditingController();
  late final Listenable _fields =
      Listenable.merge([_name, _size, _min, _step, _pallet]);

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _size, _min, _step, _pallet]) {
      c.dispose();
    }
    super.dispose();
  }

  _BulkPlan get _plan => _BulkPlan.compute(
        widget.products,
        nameText: _name.text,
        sizeText: _size.text,
        minText: _min.text,
        stepText: _step.text,
        palletText: _pallet.text,
      );

  Future<void> _apply() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final plan = _plan;
    if (plan.rows.isEmpty) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final written = await SalesUnitService.save(plan.rows);
      if (!mounted) return;
      Navigator.of(context).pop();

      final overlayContext = Get.context;
      if (overlayContext != null && overlayContext.mounted) {
        TNotificationOverlay.success(
          context: overlayContext,
          title: TTexts.salesUnitSaved.trParams({'count': '${written.length}'}),
        );
      }
    } on SalesUnitWriteException catch (e) {
      if (mounted) setState(() => _error = _describe(e, plan.rows));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Satır hatalarını ürün adıyla yazar (sunucu yalnız kimlik ve sıra veriyor).
  String _describe(SalesUnitWriteException e, List<SalesUnitRow> sent) {
    if (e.issues.isEmpty) return e.message;

    final titles = {for (final p in widget.products) p.id: p.title};
    final lines = e.issues.take(8).map((issue) {
      final id = issue.productId ??
          (issue.index >= 0 && issue.index < sent.length
              ? sent[issue.index].productId
              : '');
      return '• ${titles[id] ?? id}: ${issue.message}';
    });
    final more = e.issues.length > 8 ? '\n… +${e.issues.length - 8}' : '';
    return '${TTexts.salesUnitNothingWritten.tr}\n${lines.join('\n')}$more';
  }

  /// Seçili ürünlerin 1C birimleri: "кг (12), шт (1)" — farklı birimli
  /// ürünlere aynı miktarı vermek çoğu zaman yanlıştır, admin görsün.
  String _baseUnits() {
    final counts = <String, int>{};
    for (final p in widget.products) {
      final unit = p.baseUnit ?? '?';
      counts[unit] = (counts[unit] ?? 0) + 1;
    }
    return counts.entries.map((e) => '${e.key} (${e.value})').join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall!.apply(color: TColors().darkGrey);
    final mobile = TDeviceUtils.isMobileScreen(context);

    final name = TextFormField(
      controller: _name,
      enabled: !_saving,
      decoration: InputDecoration(
        labelText: TTexts.salesUnitName.tr,
        hintText: TTexts.salesUnitNameHint.tr,
        prefixIcon: const Icon(Iconsax.box),
      ),
      inputFormatters: [
        LengthLimitingTextInputFormatter(SalesUnitRules.maxNameLength),
      ],
      validator: (v) => SalesUnitService.nameError(v ?? ''),
    );

    final size = TextFormField(
      controller: _size,
      enabled: !_saving,
      decoration: InputDecoration(
        labelText: TTexts.salesUnitSizeLabelGeneric.tr,
        hintText: '33',
        prefixIcon: const Icon(Iconsax.weight),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: (v) => SalesUnitService.sizeError(v ?? ''),
    );

    Widget count(TextEditingController c, String label) => TextFormField(
          controller: c,
          enabled: !_saving,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Iconsax.unlimited),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) => SalesUnitService.countError(v ?? ''),
        );

    final min = count(_min, TTexts.salesUnitMinOrderQty.tr);
    final step = count(_step, TTexts.salesUnitOrderStep.tr);
    final pallet = count(_pallet, TTexts.salesUnitUnitsPerPallet.tr);

    final gap = SizedBox(width: TSizes().spaceBtwItems);
    final vGap = SizedBox(height: TSizes().spaceBtwItems);

    return AlertDialog(
      backgroundColor: TColors().lightBackground,
      title: TTextWithIcon(
        text: TTexts.salesUnitBulkTitle
            .trParams({'count': '${widget.products.length}'}),
        icon: Iconsax.box,
      ),
      content: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(TTexts.salesUnitBulkHint.tr, style: hintStyle),
                SizedBox(height: TSizes().xs),
                Text(
                  TTexts.salesUnitBulkBaseUnits.trParams({'list': _baseUnits()}),
                  style: hintStyle,
                ),
                vGap,
                if (mobile) ...[
                  name, vGap, size, vGap, min, vGap, step, vGap, pallet,
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: name),
                      gap,
                      Expanded(child: size),
                    ],
                  ),
                  vGap,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: min),
                      gap,
                      Expanded(child: step),
                      gap,
                      Expanded(child: pallet),
                    ],
                  ),
                ],
                vGap,
                ListenableBuilder(
                  listenable: _fields,
                  builder: (context, _) => _summary(context, _plan),
                ),
                if (_error != null) ...[
                  vGap,
                  Text(
                    _error!,
                    style: theme.textTheme.bodyMedium!.apply(color: Colors.red),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(TTexts.cancel.tr),
        ),
        ListenableBuilder(
          listenable: _fields,
          builder: (context, _) {
            final plan = _plan;
            final ready = !_saving && !plan.invalid && plan.rows.isNotEmpty;
            return ElevatedButton.icon(
              onPressed: ready ? _apply : null,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Iconsax.tick_circle, size: 18),
              label: Text(TTexts.salesUnitApplyCount
                  .trParams({'count': '${plan.rows.length}'})),
            );
          },
        ),
      ],
    );
  }

  Widget _summary(BuildContext context, _BulkPlan plan) {
    final theme = Theme.of(context);

    if (plan.empty) {
      return Text(TTexts.salesUnitBulkNothing.tr, style: theme.textTheme.bodyMedium);
    }
    if (plan.invalid) return const SizedBox.shrink();

    return TContainer(
      width: double.infinity,
      backgroundColor: Colors.white,
      padding: EdgeInsets.all(TSizes().md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TTexts.salesUnitBulkWillUpdate
                .trParams({'count': '${plan.rows.length}'}),
            style: theme.textTheme.titleSmall,
          ),
          if (plan.skipped > 0) ...[
            SizedBox(height: TSizes().xs),
            Text(
              TTexts.salesUnitBulkSkipped.trParams({'count': '${plan.skipped}'}),
              style: theme.textTheme.bodySmall!.apply(color: Colors.orange.shade800),
            ),
          ],
          if (plan.unchanged > 0) ...[
            SizedBox(height: TSizes().xs),
            Text(
              TTexts.salesUnitBulkUnchanged
                  .trParams({'count': '${plan.unchanged}'}),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
