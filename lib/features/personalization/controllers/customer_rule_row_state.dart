import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../models/customer_product_rule_model.dart';

/// FAZ 43 — "özel ürünler" tablosunun satır durumu. Denetleyiciden ayrı dosyada:
/// web'e bağımlı değil (dosya indirme/seçme yok), saf Dart testinde de kurulabilir.

/// Kural satırının ekrandaki, **düzenlenebilir** hâli.
///
/// [original] sunucunun bildiği kural (arama ile eklenmiş satırda taslak);
/// alanlar onun üstünde düzenlenir, "Kaydet"e kadar hiçbir şey yazılmaz.
class RuleRowState {
  RuleRowState(CustomerProductRule rule)
      : original = rule,
        price = TextEditingController(
            text: rule.specialPrice == null ? '' : CustomerRuleLogic.editText(rule.specialPrice!)),
        note = TextEditingController(text: rule.note ?? ''),
        visibility = rule.visibility.obs;

  CustomerProductRule original;
  final TextEditingController price;
  final TextEditingController note;
  final RxString visibility;

  final RxBool selected = false.obs;

  /// Satır "kuralı kaldır" ile işaretli: kayıtta boş kural gider, sunucu siler.
  final RxBool removed = false.obs;

  /// Son doğrulama ya da sunucu hatası; temizse `null`.
  final RxnString error = RxnString();

  /// Metin alanları Rx değil; her tuşta artar ki satırın kirli/önizleme
  /// hâli yeniden çizilsin.
  final RxInt edits = 0.obs;

  String get productId => original.productId;
  bool get isDraft => original.isDraft;

  void touch() {
    error.value = null;
    edits.value++;
  }

  /// Obx içinde çağrılınca satırın metin düzenlemelerine abone olur.
  void watch() => edits.value;

  /// Formdaki özel fiyat: boş → null, geçersiz → NaN.
  double? get priceValue => CustomerRuleLogic.parsePrice(price.text);

  String? get noteValue {
    final n = note.text.trim();
    return n.isEmpty ? null : n;
  }

  /// Kayıtta bu satır ne olacak: boş kural (kural kalmaz) mı.
  bool get becomesEmpty {
    watch();
    if (removed.value) return true;
    final p = priceValue;
    return (p == null) && visibility.value == CatalogVisibility.byDefault;
  }

  /// Sunucudaki kuraldan farklı mı (taslak: dolu bir kural olacaksa).
  bool get isDirty {
    watch();
    if (isDraft) return !becomesEmpty;
    if (removed.value) return true;
    final p = priceValue;
    if (p != null && p.isNaN) return true;
    return !CustomerRuleLogic.samePrice(p, original.specialPrice) ||
        visibility.value != original.visibility ||
        (noteValue ?? '') != (original.note ?? '');
  }

  /// Gönderilecek satır — kuralın BÜTÜNÜ. [priceLocked] (K35.15) iken özel
  /// fiyat formdan değil kayıttan gelir: değişmeyen fiyat 409 almaz.
  CustomerProductRuleInput toInput({required bool priceLocked}) {
    if (removed.value) return CustomerProductRuleInput(productId: productId);
    return CustomerProductRuleInput(
      productId: productId,
      specialPrice: priceLocked ? _lockedPrice : priceValue,
      visibility: visibility.value,
      note: noteValue,
    );
  }

  /// Kilitli sütunda tek izin verilen değişiklik: uyuyan özel fiyatı
  /// kaldırmak (sunucu null fiyatı K35.15'e takmıyor).
  double? get _lockedPrice => price.text.trim().isEmpty ? null : original.specialPrice;

  /// Satırın şu anki hâliyle müşteri ürünü görür mü (sunucu kuralının aynası).
  bool visibleToCustomer({required bool selectedOnly}) {
    if (becomesEmpty) {
      return CustomerRuleLogic.visibleToCustomer(
        visibility: CatalogVisibility.byDefault,
        selectedOnly: selectedOnly,
        isActive: original.isActive,
        status: original.status,
        syncStatus: original.syncStatus,
      );
    }
    return CustomerRuleLogic.visibleToCustomer(
      visibility: visibility.value,
      selectedOnly: selectedOnly,
      isActive: original.isActive,
      status: original.status,
      syncStatus: original.syncStatus,
    );
  }

  /// Sunucudan dönen kuralla satırı yeniler (kayıttan sonra).
  void reset(CustomerProductRule rule) {
    original = rule;
    price.text = rule.specialPrice == null ? '' : CustomerRuleLogic.editText(rule.specialPrice!);
    note.text = rule.note ?? '';
    visibility.value = rule.visibility;
    removed.value = false;
    error.value = null;
    edits.value++;
  }

  void discard() => reset(original);

  void dispose() {
    price.dispose();
    note.dispose();
  }
}
