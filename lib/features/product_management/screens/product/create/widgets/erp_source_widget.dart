import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../controllers/product/create_product_controller.dart';

/// Yeni ürünün **şirketi** (Faz 23).
///
/// API (Faz 20) manuel ürünün şirketini gövdeden bekliyor:
/// - kapsamı **tek** şirket olan admin: alan gizli, sunucu o şirketi kullanır;
/// - superAdmin ya da çok şirketli admin: alan **zorunlu**, boşsa API 400 döner.
///
/// Sessiz varsayılan bilerek yok: ürünün şirketi fiyatını, gideceği 1C'yi ve
/// hangi adminin göreceğini belirliyor. Ürün oluştuktan sonra bu alan
/// **1C'nindir**, panel yalnız okur — düzenleme ekranında salt gösterimdir.
class ProductErpSourceWidget extends StatelessWidget {
  const ProductErpSourceWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // `Get.put` yerine varsa mevcut örnek: `put` fabrikayı değiştirip YENİ bir
    // örnek üretiyor, o da formdaki şirket seçimini sıfırlardı.
    final controller = Get.isRegistered<CreateProductController>()
        ? Get.find<CreateProductController>()
        : Get.put(CreateProductController());
    final scope = AppScopeController.instance;

    return Obx(() {
      // Tek şirketli admin: seçim yok, salt gösterim rozeti.
      if (!controller.erpSourceRequired) {
        if (scope.sources.isEmpty) {
          // Ataması olmayan admin: ürün de oluşturamaz (API 404 döner).
          return TContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TTextWithIcon(
                    text: TTexts.scopeCompany.tr, icon: Icons.apartment),
                SizedBox(height: TSizes().spaceBtwItems),
                Text(
                  TTexts.scopeNoAssignment.tr,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall!
                      .apply(color: Colors.orange.shade800),
                ),
              ],
            ),
          );
        }

        final source = scope.sources.first;
        return TContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TTextWithIcon(
                  text: TTexts.scopeCompany.tr, icon: Icons.apartment),
              SizedBox(height: TSizes().spaceBtwItems),
              Align(
                alignment: Alignment.centerLeft,
                child: scope.sourceChip(source.id),
              ),
            ],
          ),
        );
      }

      return TContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TTextWithIcon(
                text: TTexts.scopeCompany.tr, icon: Icons.apartment),
            SizedBox(height: TSizes().spaceBtwItems),
            Text(
              TTexts.productErpSourceHelper.tr,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall!
                  .apply(color: TColors().darkGrey),
            ),
            SizedBox(height: TSizes().spaceBtwItems),
            DropdownButtonFormField<String>(
              // `value` yerine `initialValue`: Flutter 3.38'de `value` kullanım
              // dışı ve ikisi de aynı şekilde davranıyor (değişince
              // `didUpdateWidget` seçimi yeniliyor).
              initialValue: controller.selectedErpSource.value,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: TTexts.scopeCompany.tr,
                prefixIcon: const Icon(Icons.apartment),
              ),
              items: scope.selectableSources
                  .map(
                    (source) => DropdownMenuItem<String>(
                      // Kod gönderiliyor: API kimliği de kodu da tanıyor, ama
                      // ürün tarafındaki kolon (`products.erpsource`) koddur —
                      // kategori süzgeci de o kodu karşılaştırıyor.
                      value: source.code,
                      child: Text(source.displayName,
                          overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (controller.selectedErpSource.value == value) return;
                controller.selectedErpSource.value = value;
                // Şirket değişince seçili kategori artık başka şirkete ait
                // olabilir; API 400 döndürmeden önce temizliyoruz.
                controller.selectedCategory.value = null;
              },
            ),
          ],
        ),
      );
    });
  }
}
