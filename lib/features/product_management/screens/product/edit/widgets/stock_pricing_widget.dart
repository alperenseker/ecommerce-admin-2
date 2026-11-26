import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/product/edit_product_controller.dart';

import 'package:t_utils/t_utils.dart';

class ProductStockAndPricing extends StatelessWidget {
  const ProductStockAndPricing({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final controller = EditProductController.instance;

    return Form(
      key: controller.stockPriceFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fields(context, controller),
          SizedBox(height: TSizes().spaceBtwItems / 2),
          // FAZ 37 — boş bırakılan ölçü gönderilmez; kullanıcı silindiğini
          // sanmasın (K33.2: yanlış bilgi verilmez).
          Text(
            TTexts.logisticsEmptyKeepsValue.tr,
            style: Theme.of(context)
                .textTheme
                .bodySmall!
                .apply(color: TColors().darkGrey),
          ),
        ],
      ),
    );
  }

  Widget _fields(BuildContext context, EditProductController controller) {
    return TDeviceUtils.isDesktopScreen(context)
        ? Column(
            children: [
              Row(
                children: [
                  Expanded(child: _stockField(controller)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  Expanded(child: _skuField(controller)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  Expanded(child: _priceField(controller)),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems),
              Row(
                children: [
                  Expanded(child: _unitsPerBoxField(controller)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  Expanded(child: _weightNetField(controller)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  Expanded(child: _weightGrossField(controller)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  Expanded(child: _volumeField(controller)),
                ],
              ),
            ],
          )
        : TDeviceUtils.isTabletScreen(context)
            ? Column(
                children: [
                  Row(
                    children: [
                      // Stock
                      Expanded(child: _stockField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                      // SKU
                      Expanded(child: _skuField(controller)),
                    ],
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),
                  Row(
                    children: [
                      // Price
                      Expanded(child: _priceField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                    ],
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),
                  Row(
                    children: [
                      // UnitsPerBox
                      Expanded(child: _unitsPerBoxField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                      // WeightNet
                      Expanded(child: _weightNetField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                      // WeightGross
                      Expanded(child: _weightGrossField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                      // Volume
                      Expanded(child: _volumeField(controller)),
                      SizedBox(width: TSizes().spaceBtwItems),
                    ],
                  ),
                ],
              )
            : Column(
                children: [
                  // Stock
                  _stockField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                  // SKU
                  _skuField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                  // Price
                  _priceField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),

                  // New Api fields
                  // UnitsPerBox
                  _unitsPerBoxField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                  // WeightNet
                  _weightNetField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                  // WeightGross
                  _weightGrossField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                  // Volume
                  _volumeField(controller),
                  SizedBox(height: TSizes().spaceBtwItems),
                ],
              );
  }

  Widget _priceField(EditProductController controller) {
    return TextFormField(
      readOnly: true,
      controller: controller.price,
      decoration: InputDecoration(
          labelText: TTexts.price.tr,
          hintText: 'Price with up-to 2 decimals',
          prefixIcon: Icon(Iconsax.money_send)),
      validator: (value) =>
          TValidator.validateEmptyText(TTexts.price.tr, value),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}$')),
      ],
    );
  }

  Widget _skuField(EditProductController controller) {
    return TextFormField(
      readOnly: true,
      controller: controller.sku,
      decoration: InputDecoration(
          labelText: TTexts.sku.tr,
          hintText: TTexts.addSkuHint.tr,
          prefixIcon: Icon(Iconsax.note_add)),
    );
  }

  Widget _stockField(EditProductController controller) {
    return TextFormField(
      readOnly: true,
      controller: controller.stock,
      decoration: InputDecoration(
          labelText: TTexts.stock.tr,
          hintText: TTexts.addStockHint.tr,
          prefixIcon: Icon(Iconsax.unlimited)),
      validator: (value) =>
          TValidator.validateEmptyText(TTexts.stock.tr, value),
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly
      ],
    );
  }

  // New Api fields widgets
  //
  // FAZ 37 — lojistik alanlar ZORUNLU DEĞİL. Eskiden boş ölçü 0 okunduğu için
  // "zorunlu" kuralı hep geçiyor, kayıt 0 yazıyordu; artık boş değer boş
  // kalıyor ve zorunluluk boş ölçülü her ürünün kaydını engellerdi. Boş alan
  // PUT gövdesine girmez = değer değişmez (`toUpdateJson`); biçim zaten
  // giriş süzgecinde.

  Widget _unitsPerBoxField(EditProductController controller) {
    return TextFormField(
      controller: controller.unitsPerBox,
      decoration: InputDecoration(
          labelText: TTexts.unitsPerBox.tr,
          hintText: TTexts.addUnitsPerBoxHint.tr,
          prefixIcon: Icon(Iconsax.unlimited)),
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly
      ],
    );
  }

  Widget _weightNetField(EditProductController controller) {
    return TextFormField(
      controller: controller.weightNet,
      decoration: InputDecoration(
          labelText: TTexts.weightNet.tr,
          hintText: 'Weight net with up-to 2 decimals',
          prefixIcon: Icon(Iconsax.unlimited)),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}$')),
      ],
    );
  }

  Widget _weightGrossField(EditProductController controller) {
    return TextFormField(
      controller: controller.weightGross,
      decoration: InputDecoration(
          labelText: TTexts.weightGross.tr,
          hintText: 'Weight gross with up-to 2 decimals',
          prefixIcon: Icon(Iconsax.unlimited)),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}$')),
      ],
    );
  }

  Widget _volumeField(EditProductController controller) {
    return TextFormField(
      controller: controller.volume,
      decoration: InputDecoration(
          labelText: TTexts.volume.tr,
          hintText: 'Volume with up-to 2 decimals',
          prefixIcon: Icon(Iconsax.unlimited)),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}$')),
      ],
    );
  }
}
