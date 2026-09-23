import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../models/company_model.dart';

/// Sicilde bulunan şirketin onay penceresi.
///
/// Web'deki `showCompanyConfirmModal` ile aynı iş: kaydı **admin onaylamadan**
/// hesap açılmaz. Onaylanırsa `true` döner.
Future<bool> showCompanyConfirmDialog(CompanyModel company) async {
  final result = await Get.dialog<bool>(
    Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: SingleChildScrollView(
          child: Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Iconsax.buildings_2, size: 20, color: TColors().primary),
                    SizedBox(width: TSizes().spaceBtwItems / 2),
                    Expanded(
                      child: Text(
                        TTexts.companyConfirmTitle.tr,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: TSizes().sm),
                Text(
                  TTexts.companyConfirmSubtitle.tr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SizedBox(height: TSizes().spaceBtwSections),

                TContainer(
                  backgroundColor: TColors().lightBackground,
                  padding: EdgeInsets.all(TSizes().md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row(context, TTexts.iinBin.tr, company.iin),
                      _row(context, TTexts.companyName.tr, company.nameRu),
                      if (company.director.isNotEmpty) _row(context, TTexts.companyDirector.tr, company.director),
                      if (company.address.isNotEmpty) _row(context, TTexts.address.tr, company.address),
                    ],
                  ),
                ),
                SizedBox(height: TSizes().spaceBtwSections),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text(TTexts.cancel.tr),
                    ),
                    SizedBox(width: TSizes().spaceBtwItems),
                    ElevatedButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(TTexts.confirm.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    barrierDismissible: false,
  );

  return result ?? false;
}

/// Sicilde bulunamayan BIN için elle giriş penceresi (IP akışı).
///
/// `{name, director}` döner; vazgeçilirse `null`. Bu yoldan açılan hesabın
/// tipi **`retail`** olur — web ve mobil de böyle yapıyor, çünkü resmi bir
/// şirket kaydıyla doğrulanmamış bir BIN'e şirket hesabı verilmiyor.
Future<Map<String, String>?> showIpCompanyDialog() async {
  final nameController = TextEditingController();
  final directorController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final result = await Get.dialog<Map<String, String>>(
    Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 480,
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: SingleChildScrollView(
          child: Builder(
            builder: (context) => Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Iconsax.info_circle, size: 20, color: TColors().primary),
                      SizedBox(width: TSizes().spaceBtwItems / 2),
                      Expanded(
                        child: Text(
                          TTexts.ipCompanyTitle.tr,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: TSizes().sm),
                  Text(
                    TTexts.ipCompanySubtitle.tr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  SizedBox(height: TSizes().spaceBtwSections),

                  TextFormField(
                    controller: nameController,
                    validator: (value) => TValidator.validateEmptyText(TTexts.companyName.tr, value),
                    decoration: InputDecoration(
                      labelText: TTexts.companyName.tr,
                      prefixIcon: Icon(Iconsax.buildings_2, color: TColors().primary),
                    ),
                  ),
                  SizedBox(height: TSizes().spaceBtwInputFields),

                  TextFormField(
                    controller: directorController,
                    validator: (value) => TValidator.validateEmptyText(TTexts.companyDirector.tr, value),
                    decoration: InputDecoration(
                      labelText: TTexts.companyDirector.tr,
                      prefixIcon: Icon(Iconsax.user, color: TColors().primary),
                    ),
                  ),
                  SizedBox(height: TSizes().spaceBtwItems),

                  Text(
                    TTexts.ipCompanyNote.tr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  SizedBox(height: TSizes().spaceBtwSections),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text(TTexts.cancel.tr),
                      ),
                      SizedBox(width: TSizes().spaceBtwItems),
                      ElevatedButton(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          Get.back(result: {
                            'name': nameController.text.trim(),
                            'director': directorController.text.trim(),
                          });
                        },
                        child: Text(TTexts.confirm.tr),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    barrierDismissible: false,
  );

  // Denetleyiciler bilerek `dispose` edilmiyor: `Get.dialog` sonuç döndüğünde
  // pencere hâlâ kapanma animasyonundayken çiziliyor olabilir ve atılmış bir
  // `TextEditingController` o karede çökme üretir. Pencere ömürlük, sızıntı
  // yok denecek kadar küçük — panelin diğer pencereleri de böyle.
  return result;
}

Widget _row(BuildContext context, String label, String value) {
  return Padding(
    padding: EdgeInsets.only(bottom: TSizes().sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium!.apply(fontWeightDelta: 2),
          ),
        ),
      ],
    ),
  );
}
