import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../erp_management/models/erp_source_model.dart';

/// Banka hesabının **şirketi** (Faz 30/31) — ekleme ve düzenleme formlarının
/// ortak alanı.
///
/// Rol davranışı:
/// - `admin` → yalnız **kendi kapsamındaki** şirketler. Tek şirketi varsa alan
///   **önseçili ve kilitli** (seçecek bir şey yok, ama neye yazdığını görsün).
/// - `superAdmin` → tüm aktif şirketler + **"şirketsiz"** seçeneği.
///
/// ⚠️ Kapsam **sunucuda** uygulanıyor (Faz 30): kapsam dışı şirket kimliği
/// gönderilirse API 404 döner. Buradaki daraltma yalnız arayüz kolaylığıdır.
///
/// Şirket bağlamı için **yeni bir mekanizma yok**: kaynak Faz 22'de kurulan
/// [AppScopeController].
class BankDetailsCompanyField extends StatelessWidget {
  const BankDetailsCompanyField({super.key, required this.selected});

  /// Formun seçili şirketi. `null` = seçilmedi, `''` = **şirketsiz**
  /// (yalnız superAdmin), dolu = şirket kimliği.
  final RxnString selected;

  @override
  Widget build(BuildContext context) {
    final scope = AppScopeController.instance;

    return Obx(() {
      // Ataması olmayan admin: API zaten 400/404 döner, form doldurtmayalım.
      if (!scope.isSuperAdmin && scope.sources.isEmpty) {
        return _note(context, TTexts.scopeNoAssignment.tr, warning: true);
      }

      final locked = lockedSource(scope);
      if (locked != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              // `value` yerine `initialValue`: Flutter 3.38'de `value` kullanım dışı.
              initialValue: locked.id,
              isExpanded: true,
              decoration: _decoration(),
              items: [
                DropdownMenuItem(
                  value: locked.id,
                  child: Text(locked.displayName, overflow: TextOverflow.ellipsis),
                ),
              ],
              // Kilit: tek şirketli adminin seçeceği bir şey yok.
              onChanged: null,
            ),
            _note(context, TTexts.bankDetailsCompanyLockedHint.tr),
          ],
        );
      }

      final options = _options(scope);

      return DropdownButtonFormField<String>(
        initialValue: selected.value,
        isExpanded: true,
        decoration: _decoration(),
        items: [
          // Şirketsiz satırı yalnız superAdmin açabilir/bırakabilir; müşteri
          // ekranında görünmez, `admin` listede bile göremez.
          if (scope.isSuperAdmin)
            DropdownMenuItem(
              value: '',
              child: Text(TTexts.bankDetailsNoCompany.tr, overflow: TextOverflow.ellipsis),
            ),
          ...options.map(
            (source) => DropdownMenuItem(
              value: source.id,
              child: Text(source.displayName, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        // Zorunlu alan — superAdmin'in bilinçli "şirketsiz" (`''`) seçimi hariç.
        validator: (value) => value == null ? TTexts.bankDetailsCompanyRequired.tr : null,
        onChanged: (value) => selected.value = value,
      );
    });
  }

  InputDecoration _decoration() => InputDecoration(
        labelText: TTexts.bankDetailsCompany.tr,
        prefixIcon: const Icon(Icons.apartment),
        helperText: TTexts.bankDetailsCompanyHelper.tr,
        helperMaxLines: 3,
      );

  /// Açılır listenin şirketleri: aktif olanlar, artı **seçili olan** şirket
  /// (pasife alınmış olsa bile) — yoksa açılır listenin değeri listede
  /// bulunmaz ve widget hata verir. (`ErpSourceController.dropdownCategories`
  /// ile aynı desen.)
  List<ErpSourceModel> _options(AppScopeController scope) {
    final list = scope.selectableSources;

    final current = selected.value;
    if (current != null && current.isNotEmpty && !list.any((s) => s.id == current)) {
      final found = scope.sourceOf(current);
      if (found != null) list.add(found);
    }

    return list;
  }

  Widget _note(BuildContext context, String text, {bool warning = false}) {
    final color = warning ? Colors.orange.shade800 : TColors().darkGrey;

    return Padding(
      padding: EdgeInsets.only(top: TSizes().xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning ? Iconsax.warning_2 : Iconsax.info_circle, size: 16, color: color),
          SizedBox(width: TSizes().spaceBtwItems / 2),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall!.apply(color: color),
            ),
          ),
        ],
      ),
    );
  }

  /// Alanın kilitli olduğu durum: **tek şirketli admin**. Şirketi o, seçim yok.
  /// `null` dönerse alan seçilebilir.
  static ErpSourceModel? lockedSource(AppScopeController scope) {
    if (scope.isSuperAdmin) return null;
    return scope.sources.length == 1 ? scope.sources.first : null;
  }
}

/// Formun API'ye gerçekten göndereceği şirket değeri.
///
/// Tek şirketli adminde açılır liste kilitli olduğu için [selected] hiç
/// dolmayabilir; o durumda değer kapsamdan okunuyor. `null` dönerse form
/// gönderilmemeli (ataması olmayan admin).
String? effectiveBankDetailsErpSourceId(RxnString selected) {
  final scope = AppScopeController.instance;
  final locked = BankDetailsCompanyField.lockedSource(scope);
  if (locked != null) return locked.id;
  return selected.value;
}
