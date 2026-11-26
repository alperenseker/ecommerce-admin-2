import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/edit_product_controller.dart';
import '../../../../controllers/product/sales_unit_service.dart';
import '../../../../models/product_model.dart';
import '../../../../models/sales_unit_model.dart';

/// FAZ 37 — ürün formunun **"Satış birimi"** bölümü.
///
/// 1C birimi salt okunur; satış birimi adı/miktarı, minimum, adım ve palet
/// panelin alanlarıdır. Kayıt bölümün kendi düğmesiyle ya da formun "Kaydet"
/// düğmesiyle, ürün PUT'undan AYRI uçtan (`PUT /api/products/sales-units`)
/// yapılır.
///
/// Yetki yoksa alanlar **kilitli** ve sebebi bir kez yazılı — gizlenmez
/// (K33.2): admin ürünün neden ambalajla satıldığını görebilmeli.
class ProductSalesUnitSection extends StatelessWidget {
  const ProductSalesUnitSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = EditProductController.instance;
    final hintStyle =
        Theme.of(context).textTheme.bodySmall!.apply(color: TColors().darkGrey);

    return TContainer(
      child: Obx(() {
        final canWrite = SalesUnitService.canWrite;
        final product = controller.product.value;

        return Form(
          key: controller.salesUnitFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TTextWithIcon(text: TTexts.salesUnitSection.tr, icon: Iconsax.box),
              Divider(color: TColors().grey),
              SizedBox(height: TSizes().spaceBtwItems / 2),
              Text(TTexts.salesUnitSectionHint.tr, style: hintStyle),
              if (!canWrite) ...[
                SizedBox(height: TSizes().spaceBtwItems / 2),
                _note(context, TTexts.salesUnitNoPermission.tr,
                    Colors.orange.shade800),
              ],
              SizedBox(height: TSizes().spaceBtwItems),
              _fields(context, controller, product, canWrite),
              SizedBox(height: TSizes().spaceBtwItems),
              ListenableBuilder(
                listenable: controller.salesUnitFields,
                builder: (context, _) =>
                    _previewAndActions(context, controller, product, canWrite),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _fields(BuildContext context, EditProductController controller,
      ProductModel product, bool canWrite) {
    final unit = product.baseUnit;

    final baseUnit = TextFormField(
      // Ürün değişirse (kayıttan sonra) alan yeniden kurulsun.
      key: ValueKey('base-unit-${product.id}-$unit'),
      initialValue: unit ?? '—',
      readOnly: true,
      decoration: InputDecoration(
        labelText: TTexts.salesUnitBaseUnit.tr,
        prefixIcon: const Icon(Iconsax.lock),
        helperText: unit == null ? TTexts.salesUnitBaseUnitUnknown.tr : null,
        helperMaxLines: 2,
      ),
    );

    final name = TextFormField(
      controller: controller.salesUnitName,
      enabled: canWrite,
      decoration: InputDecoration(
        labelText: TTexts.salesUnitName.tr,
        hintText: TTexts.salesUnitNameHint.tr,
        prefixIcon: const Icon(Iconsax.box),
      ),
      inputFormatters: [
        LengthLimitingTextInputFormatter(SalesUnitRules.maxNameLength),
      ],
      validator: controller.validateSalesUnitName,
    );

    final size = TextFormField(
      controller: controller.salesUnitSize,
      enabled: canWrite,
      decoration: InputDecoration(
        labelText: TTexts.salesUnitSizeLabel
            .trParams({'unit': unit ?? TTexts.salesUnitBaseUnitShortUnknown.tr}),
        hintText: '33',
        prefixIcon: const Icon(Iconsax.weight),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: controller.validateSalesUnitSize,
    );

    Widget count(TextEditingController c, String label, String helper) =>
        TextFormField(
          controller: c,
          enabled: canWrite,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            prefixIcon: const Icon(Iconsax.unlimited),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) => SalesUnitService.countError(value ?? ''),
        );

    final min = count(controller.minOrderQty, TTexts.salesUnitMinOrderQty.tr,
        TTexts.salesUnitEmptyMeansOne.tr);
    final step = count(controller.orderStep, TTexts.salesUnitOrderStep.tr,
        TTexts.salesUnitEmptyMeansOne.tr);
    final pallet = count(controller.unitsPerPallet,
        TTexts.salesUnitUnitsPerPallet.tr, TTexts.salesUnitPalletHint.tr);

    final gap = SizedBox(width: TSizes().spaceBtwItems);
    final vGap = SizedBox(height: TSizes().spaceBtwItems);

    if (TDeviceUtils.isMobileScreen(context)) {
      return Column(
        children: [baseUnit, vGap, name, vGap, size, vGap, min, vGap, step, vGap, pallet],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: baseUnit),
            gap,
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
    );
  }

  /// Canlı önizleme ("1 Комплект 33 кг = 33 кг · 27 093 ₸ (821 ₸/кг) ·
  /// паллета 24 = 792 кг") ve "kaldır" düğmesi.
  Widget _previewAndActions(BuildContext context,
      EditProductController controller, ProductModel product, bool canWrite) {
    final theme = Theme.of(context);
    final unit = product.baseUnit ?? TTexts.salesUnitBaseUnitShortUnknown.tr;
    final sizeText = controller.salesUnitSize.text;
    final size = SalesUnitRules.parseSize(sizeText);
    final anyFilled = [
      controller.salesUnitName,
      controller.salesUnitSize,
      controller.minOrderQty,
      controller.orderStep,
      controller.unitsPerPallet,
    ].any((c) => c.text.trim().isNotEmpty);

    // Taban fiyat: Faz 36 API'si her üründe veriyor; eski yanıtta satış
    // birimsiz ürünün fiyatı zaten tabandır.
    final basePrice =
        product.basePrice ?? (product.hasSalesUnit ? null : product.price);

    List<String> lines;
    if (size == null) {
      lines = [TTexts.salesUnitPreviewNone.trParams({'unit': unit})];
    } else if (SalesUnitRules.checkSize(sizeText) != null) {
      lines = const [];
    } else {
      int? count(TextEditingController c) {
        final v = SalesUnitRules.parseCount(c.text);
        return (v == null || v < 1) ? null : v;
      }

      lines = SalesUnitService.previewLines(
        name: controller.salesUnitName.text,
        size: size,
        unit: unit,
        basePrice: basePrice,
        minOrderQty: count(controller.minOrderQty),
        orderStep: count(controller.orderStep),
        unitsPerPallet: count(controller.unitsPerPallet),
        stockBaseQty: product.stockBaseQty,
      );
    }

    final removalPending = product.hasSalesUnit && !anyFilled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lines.isNotEmpty)
          TContainer(
            width: double.infinity,
            backgroundColor: TColors().lightBackground,
            padding: EdgeInsets.all(TSizes().md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(TTexts.salesUnitPreviewTitle.tr,
                    style: theme.textTheme.labelMedium),
                SizedBox(height: TSizes().xs),
                Text(lines.first, style: theme.textTheme.titleSmall),
                for (final line in lines.skip(1)) ...[
                  SizedBox(height: TSizes().xs),
                  Text(line, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        if (removalPending) ...[
          SizedBox(height: TSizes().spaceBtwItems / 2),
          _note(context, TTexts.salesUnitRemovePending.tr, Colors.orange.shade800),
        ],
        SizedBox(height: TSizes().spaceBtwItems / 2),
        Wrap(
          spacing: TSizes().spaceBtwItems,
          runSpacing: TSizes().sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: canWrite && anyFilled ? controller.clearSalesUnitFields : null,
              icon: const Icon(Iconsax.trash, size: 18),
              label: Text(TTexts.salesUnitRemove.tr),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            ),
            // Yalnız satış birimini yazar, formun geri kalanına dokunmaz.
            // Ana "Kaydet" de yazar.
            Obx(() {
              final saving = controller.isSavingSalesUnit.value;
              return OutlinedButton.icon(
                onPressed: canWrite && !saving && controller.salesUnitDirty
                    ? controller.saveSalesUnitOnly
                    : null,
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Iconsax.tick_circle, size: 18),
                label: Text(TTexts.salesUnitSave.tr),
              );
            }),
          ],
        ),
        SizedBox(height: TSizes().xs),
        Text(
          TTexts.salesUnitSaveHint.tr,
          style: theme.textTheme.bodySmall!.apply(color: TColors().darkGrey),
        ),
      ],
    );
  }

  Widget _note(BuildContext context, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Iconsax.info_circle, size: 16, color: color),
        SizedBox(width: TSizes().spaceBtwItems / 2),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall!.apply(color: color),
          ),
        ),
      ],
    );
  }
}
