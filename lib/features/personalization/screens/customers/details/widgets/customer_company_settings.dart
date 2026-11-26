import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../controllers/customer_card_access.dart';
import '../../../../controllers/customer_detail_controller.dart';
import '../../../../models/customer_product_rule_model.dart';
import '../../../../models/user_company_setting_model.dart';
import '../../../../models/user_credit_limit_model.dart';
import 'customer_rule_rows.dart';

/// Müşterinin **şirket başına** ayarlanabilen HER ŞEYİ tek kartta toplar.
///
/// Önce üç ayrı kart vardı (fiyat listesi · kredi · stoksuz sipariş+minimum);
/// hepsi aynı "müşteri × şirket" matrisinin bir sütunuydu ve ekranı üç kez
/// aynı şirket listesiyle dolduruyordu. Kullanıcı kararı: **tek kart, şirket
/// başına liste.**
///
/// 🔴 **Kapsam:** üç uç da (`price-categories`, `credit-limits`,
/// `company-settings`) yalnız **kapsamdaki** şirketleri döndürüyor. Yani Fores
/// admini Foral'ın ya da Stark'ın müşteriye ne tanıdığını **göremez** — satır
/// hiç gelmez. (Fiyat listesi ucu bu kapsamı en son kazandı; öncesinde kilitli
/// ama OKUNABİLİR satır gösteriliyordu, bu bir sızıntıydı.)
///
/// 🔴 **Özel indirim oranı kartta YOK** (kullanıcı kararı): veritabanında ve
/// API'de duruyor ama hiçbir fiyat hesabına girmiyor. Kaydederken var olan
/// değer olduğu gibi geri gönderiliyor ki sessizce sıfırlanmasın.
///
/// **FAZ 43:** şirket bloğuna üç satır eklendi — katalog modu (K35.8), 1C
/// fiyat listesi önerisi (K35.11; Uygula · Yok say · 1C'den yenile) ve
/// "özel ürünler" özeti (müşteri × ürün kuralları; düzenleme ayrı sayfada).
/// Yazma K33.2 kilidinde (`CustomerCardAccess.canWrite`): yetki yoksa
/// düğmeler kilitli ve sebep bir kez yazılı, hiçbir şey gizlenmez.
class CustomerCompanySettings extends StatelessWidget {
  const CustomerCompanySettings({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CustomerDetailController.instance;

    return Obx(() {
      final yukleniyor = controller.companySettingsLoading.value ||
          controller.creditLimitsLoading.value ||
          controller.priceCategoriesLoading.value;

      if (yukleniyor) return const TAnimationLoader();

      // Şirket listesinin omurgası: şirket ayarları ucu. Üç uç da aynı kapsamı
      // döndürüyor, ama biri gecikirse/boş dönerse kart yine de çizilsin diye
      // tek bir kaynak seçildi.
      final sirketler = controller.companySettings;

      return TContainer(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Iconsax.buildings_2, size: 20),
                SizedBox(width: TSizes().spaceBtwItems / 2),
                Expanded(
                  child: Text(
                    TTexts.customerCompanySettings.tr,
                    style: Theme.of(context).textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                IconButton(
                  icon: const Icon(Iconsax.edit),
                  tooltip: TTexts.edit.tr,
                  onPressed: (sirketler.isEmpty ||
                          !controller.hasEditableCompanySetting ||
                          !CustomerCardAccess.canWrite)
                      ? null
                      : () => _openEditDialog(context, controller),
                ),
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems / 2),
            Text(
              TTexts.customerCompanySettingsDesc.tr,
              style: Theme.of(context).textTheme.bodySmall!.apply(color: TColors().darkGrey),
            ),
            // K33.2 — kilit sebebi kartta BİR KEZ.
            if (!CustomerCardAccess.canWrite) ...[
              SizedBox(height: TSizes().xs),
              Text(
                TTexts.customerCardNoPermission.tr,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall!
                    .apply(color: Colors.orange.shade800),
              ),
            ],
            SizedBox(height: TSizes().spaceBtwSections),

            if (sirketler.isEmpty)
              Text(TTexts.erpSourcesEmpty.tr)
            else
              ...sirketler.map((s) => Padding(
                    padding: EdgeInsets.only(bottom: TSizes().spaceBtwSections),
                    child: _CompanyBlock(
                      controller: controller,
                      ayar: s,
                      kredi: controller.creditFor(s.erpSourceId),
                      fiyatListesi: controller.priceCategoryLabelFor(s.erpSourceId),
                      locked: !controller.canEditCompanySetting(s.erpSourceId),
                    ),
                  )),
          ],
        ),
      );
    });
  }

  /// Şirket × ayar düzenlemesi — tek diyalog, üç bölüm.
  ///
  /// Kaydederken **yalnız değişen bölüm** yollanıyor. Hepsini her seferinde
  /// göndermek zararsız görünür ama değildir: fiyat listesi ucu yazdığı satıra
  /// `assigned_by = 'manual'` damgası vuruyor, yani dokunulmamış bir
  /// `'default'` ataması sessizce "elle seçilmiş"e dönerdi.
  void _openEditDialog(BuildContext context, CustomerDetailController controller) {
    // Kapsam dışı şirket zaten listede yok; yine de aynı süzgeç uygulanıyor ki
    // gövdeye kapsam dışı satır sızarsa API isteğin tamamını reddetmesin.
    final duzenlenebilir = controller.companySettings
        .where((s) => controller.canEditCompanySetting(s.erpSourceId))
        .toList();

    // ── şirket başına düzenleme durumu ────────────────────────────────
    final fiyat = <String, Rx<String?>>{};        // seçili fiyat listesi (null = atanmadı)
    final krediAcik = <String, RxBool>{};         // kredili alışveriş
    final krediSinirsiz = <String, RxBool>{};
    final krediTutar = <String, TextEditingController>{};
    final stok = <String, RxBool>{};              // stoksuz sipariş
    final minimum = <String, TextEditingController>{};
    final katalog = <String, RxString>{};         // FAZ 43 — katalog modu

    // Başlangıç değerleri — "değişti mi" karşılaştırması bunlara göre.
    final ilkFiyat = <String, String?>{};
    final ilkKredi = <String, String>{};
    final ilkSirket = <String, String>{};

    String krediImza(bool acik, bool sinirsiz, String tutar) => '$acik|$sinirsiz|$tutar';
    String sirketImza(bool s, String min, String mod) => '$s|$min|$mod';

    for (final s in duzenlenebilir) {
      final id = s.erpSourceId;
      final k = controller.creditFor(id);
      final a = controller.assignmentFor(id);

      fiyat[id] = Rx<String?>(a?.priceCategoryId);
      ilkFiyat[id] = a?.priceCategoryId;

      final acik = k?.creditActive ?? false;
      final sinirsiz = k?.isUnlimited ?? false;
      final tutar = (k != null && k.hasRow && !k.isUnlimited && k.creditLimit > 0)
          ? k.creditLimit.toStringAsFixed(2)
          : '';
      krediAcik[id] = acik.obs;
      krediSinirsiz[id] = sinirsiz.obs;
      krediTutar[id] = TextEditingController(text: tutar);
      ilkKredi[id] = krediImza(acik, sinirsiz, tutar);

      final min = s.minimumOrderAmount != null
          ? s.minimumOrderAmount!.toStringAsFixed(2)
          : '';
      stok[id] = s.canOrderWithoutStock.obs;
      minimum[id] = TextEditingController(text: min);
      katalog[id] = s.catalogMode.obs;
      ilkSirket[id] = sirketImza(s.canOrderWithoutStock, min, s.catalogMode);
    }

    Get.dialog(
      Dialog(
        child: Container(
          width: 680,
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TTexts.customerCompanySettings.tr,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: TSizes().spaceBtwItems / 2),
                Text(
                  TTexts.customerCompanySettingsHelper.tr,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall!
                      .apply(color: TColors().darkGrey),
                ),
                SizedBox(height: TSizes().spaceBtwSections),

                ...duzenlenebilir.map((s) {
                  final id = s.erpSourceId;
                  final secenekler = controller.priceCategoryOptions[id] ?? [];
                  final k = controller.creditFor(id);
                  final birim = k?.currency ?? '';

                  return Padding(
                    padding: EdgeInsets.only(bottom: TSizes().spaceBtwSections),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Iconsax.buildings_2, size: 18, color: TColors().primary),
                            SizedBox(width: TSizes().spaceBtwItems / 2),
                            Text(s.displayName,
                                style: Theme.of(context).textTheme.titleLarge),
                          ],
                        ),
                        SizedBox(height: TSizes().spaceBtwItems),

                        // ── 1) Fiyat listesi ──────────────────────────
                        Obx(() {
                          final secili = fiyat[id]!.value;
                          // Seçili kategori seçenekler arasında değilse (1C'de
                          // silinmiş / görünürlükten çıkarılmış) "atanmadı"ya düş.
                          final deger =
                              secenekler.any((c) => c.id == secili) ? secili : null;

                          return DropdownButtonFormField<String?>(
                            initialValue: deger,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: TTexts.priceCategory.tr,
                              prefixIcon: const Icon(Iconsax.money_change),
                            ),
                            items: [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text(TTexts.priceCategoryNotAssigned.tr),
                              ),
                              ...secenekler.map(
                                (c) => DropdownMenuItem<String?>(
                                  value: c.id,
                                  child: Text('${c.label}  ·  ${c.code}',
                                      overflow: TextOverflow.ellipsis),
                                ),
                              ),
                            ],
                            onChanged: (v) => fiyat[id]!.value = v,
                          );
                        }),
                        SizedBox(height: TSizes().spaceBtwInputFields),

                        // ── 2) Kredi ──────────────────────────────────
                        Obx(() => SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(TTexts.creditActiveDesc.tr),
                              value: krediAcik[id]!.value,
                              onChanged: (v) => krediAcik[id]!.value = v,
                            )),
                        Obx(() {
                          // Kredi kapalıyken limit alanlarını göstermek
                          // yanıltıcı: bypass kapalıysa limit hiç devreye girmez.
                          if (!krediAcik[id]!.value) return const SizedBox.shrink();

                          return Padding(
                            padding: EdgeInsets.only(left: TSizes().md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Obx(() => CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      title: Text(TTexts.creditUnlimited.tr),
                                      value: krediSinirsiz[id]!.value,
                                      onChanged: (v) =>
                                          krediSinirsiz[id]!.value = v ?? false,
                                    )),
                                Obx(() {
                                  if (krediSinirsiz[id]!.value) {
                                    return const SizedBox.shrink();
                                  }
                                  return TextFormField(
                                    controller: krediTutar[id],
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: TTexts.creditLimit.tr,
                                      prefixIcon: const Icon(Iconsax.wallet),
                                      // Para birimi ŞİRKETE göre: müşterinin o
                                      // şirketteki listesinin birimi. Dönüşüm yok.
                                      suffixText: birim,
                                      helperText: (k != null && k.usedCredit > 0)
                                          ? '${TTexts.usedCredit.tr}: '
                                              '${k.usedCredit.toStringAsFixed(2)} $birim'
                                          : null,
                                    ),
                                  );
                                }),
                              ],
                            ),
                          );
                        }),
                        SizedBox(height: TSizes().spaceBtwInputFields),

                        // ── 3) Stoksuz sipariş + minimum tutar ────────
                        Obx(() => SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(TTexts.orderWithoutStock.tr),
                              subtitle: Text(TTexts.orderWithoutStockDesc.tr),
                              value: stok[id]!.value,
                              onChanged: (v) => stok[id]!.value = v,
                            )),
                        Padding(
                          padding: EdgeInsets.only(left: TSizes().md),
                          child: TextFormField(
                            controller: minimum[id],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: TTexts.minimumOrderAmount.tr,
                              prefixIcon: const Icon(Iconsax.money),
                              // Kredi limitiyle AYNI birim: karşılaştırma çocuk
                              // siparişin subtotal'ı üzerinden ve o tutar
                              // şirketin fiyat listesi birimindedir.
                              suffixText: birim,
                              helperText: TTexts.minimumOrderAmountHelper.tr,
                            ),
                          ),
                        ),
                        SizedBox(height: TSizes().spaceBtwInputFields),

                        // ── 4) Katalog modu (FAZ 43, K35.8) ────────────
                        Obx(() => CatalogModeField(
                              value: katalog[id]!.value,
                              block: controller.ruleBlockFor(id),
                              rulesUnknown: controller.productRuleBlocks.isEmpty &&
                                  controller.productRulesError.value.isNotEmpty,
                              onChanged: (v) => katalog[id]!.value = v,
                            )),

                        SizedBox(height: TSizes().spaceBtwItems),
                        Divider(),
                      ],
                    ),
                  );
                }),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                        onPressed: () => Get.back(), child: Text(TTexts.cancel.tr)),
                    SizedBox(width: TSizes().spaceBtwItems),
                    ElevatedButton(
                      onPressed: () {
                        // ── değişen bölümleri ayıkla ──────────────────
                        final fiyatYuku = <String, String?>{};
                        final krediYuku = <UserCreditLimitItem>[];
                        final sirketYuku = <UserCompanySettingItem>[];

                        for (final s in duzenlenebilir) {
                          final id = s.erpSourceId;

                          if (fiyat[id]!.value != ilkFiyat[id]) {
                            fiyatYuku[id] = fiyat[id]!.value;
                          }

                          final acik = krediAcik[id]!.value;
                          final sinirsiz = krediSinirsiz[id]!.value;
                          final tutarMetni = krediTutar[id]!.text.trim();
                          if (krediImza(acik, sinirsiz, tutarMetni) != ilkKredi[id]) {
                            // Kredi kapatıldıysa satır SİLİNİR: "kredi yok"
                            // durumu satırın yokluğuyla ifade ediliyor.
                            krediYuku.add(!acik
                                ? UserCreditLimitItem(erpSourceId: id, remove: true)
                                : UserCreditLimitItem(
                                    erpSourceId: id,
                                    canBypassPayment: true,
                                    isUnlimited: sinirsiz,
                                    creditLimit: sinirsiz
                                        ? 0
                                        : double.tryParse(
                                                tutarMetni.replaceAll(',', '.')) ??
                                            0,
                                  ));
                          }

                          final stokAcik = stok[id]!.value;
                          final minMetni = minimum[id]!.text.trim();
                          final mod = katalog[id]!.value;
                          if (sirketImza(stokAcik, minMetni, mod) != ilkSirket[id]) {
                            final min = minMetni.isEmpty
                                ? null
                                : double.tryParse(minMetni.replaceAll(',', '.'));

                            // Stoksuz sipariş kapalı + minimum yok + indirim 0
                            // + katalog tam ise satırı SİL (silmek modu da
                            // `full`'e döndürür). İndirim doluysa ya da mod
                            // "yalnız seçilenler"se satır KORUNUR: kartta
                            // görünmeyen/seçili bir değeri sessizce silmeyelim.
                            //
                            // Mod yalnız DEĞİŞTİYSE gönderilir; null giderse
                            // sunucu mevcut modu korur (FAZ 42 sözleşmesi).
                            sirketYuku.add((!stokAcik &&
                                    min == null &&
                                    s.customDiscountRate == 0 &&
                                    mod == CatalogMode.full)
                                ? UserCompanySettingItem(erpSourceId: id, remove: true)
                                : UserCompanySettingItem(
                                    erpSourceId: id,
                                    canOrderWithoutStock: stokAcik,
                                    customDiscountRate: s.customDiscountRate,
                                    minimumOrderAmount: min,
                                    catalogMode: mod != s.catalogMode ? mod : null,
                                  ));
                          }
                        }

                        Get.back();
                        controller
                            .saveCompanyMatrix(
                              priceSelections: fiyatYuku,
                              creditItems: krediYuku,
                              settingItems: sirketYuku,
                            )
                            // Katalog modu kuralların "müşteri görür mü"
                            // hesabını değiştirir: özet tazelensin.
                            .then((_) => controller.getProductRuleSummary());
                      },
                      child: Text(TTexts.save.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tek şirketin bütün ayarları — okunur özet: fiyat listesi, 1C önerisi,
/// kredi, stoksuz sipariş, minimum tutar, katalog modu, özel ürünler.
class _CompanyBlock extends StatelessWidget {
  const _CompanyBlock({
    required this.controller,
    required this.ayar,
    required this.kredi,
    required this.fiyatListesi,
    required this.locked,
  });

  final CustomerDetailController controller;
  final UserCompanySetting ayar;
  final UserCreditLimit? kredi;
  final String? fiyatListesi;

  /// Kapsam dışı şirket. Uygulamada API o satırı hiç döndürmüyor; bu, gövdeye
  /// sızarsa diye duran savunma.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Iconsax.buildings_2, size: 18, color: TColors().primary),
            SizedBox(width: TSizes().spaceBtwItems / 2),
            Text(ayar.displayName, style: Theme.of(context).textTheme.titleLarge),
            if (locked) ...[
              SizedBox(width: TSizes().spaceBtwItems / 2),
              Tooltip(
                message: TTexts.companySettingOtherCompany.tr,
                child: Icon(Iconsax.lock, size: 14, color: TColors().darkGrey),
              ),
            ],
          ],
        ),
        SizedBox(height: TSizes().spaceBtwItems / 2),

        _satir(context, TTexts.priceCategory.tr,
            fiyatListesi ?? TTexts.priceCategoryNotAssigned.tr,
            vurgu: fiyatListesi != null),

        // FAZ 43 — 1C sözleşmesindeki fiyat tipi (öneri).
        PriceSuggestionRow(controller: controller, erpSourceId: ayar.erpSourceId,
            erpSourceCode: ayar.erpSourceCode),

        _satir(context, TTexts.creditLimit.tr, _krediMetni(),
            vurgu: kredi?.creditActive ?? false,
            renk: _krediRengi()),

        _satir(
          context,
          TTexts.orderWithoutStock.tr,
          ayar.canOrderWithoutStock ? TTexts.enabled.tr : TTexts.disabled.tr,
          vurgu: ayar.canOrderWithoutStock,
          renk: ayar.canOrderWithoutStock ? Colors.green : null,
        ),

        _satir(
          context,
          TTexts.minimumOrderAmount.tr,
          ayar.minimumOrderAmount != null
              ? '${ayar.minimumOrderAmount!.toStringAsFixed(2)} ${kredi?.currency ?? ''}'.trim()
              : TTexts.companySettingNone.tr,
          vurgu: ayar.minimumOrderAmount != null,
        ),

        // FAZ 43 — katalog modu (K35.8) ve özel ürünler özeti.
        CatalogModeRow(controller: controller, setting: ayar),
        SpecialProductsRow(controller: controller, setting: ayar),
      ],
    );
  }

  String _krediMetni() {
    final k = kredi;
    if (k == null || !k.creditActive) return TTexts.creditNone.tr;
    if (k.isUnlimited) return TTexts.creditUnlimited.tr;

    final birim = k.currency ?? '';
    final kalan = k.availableCredit ?? 0;
    return '${k.creditLimit.toStringAsFixed(2)} $birim'
        '  ·  ${TTexts.availableCredit.tr}: ${kalan.toStringAsFixed(2)} $birim';
  }

  Color? _krediRengi() {
    final k = kredi;
    if (k == null || !k.creditActive) return null;
    if (k.isUnlimited) return TColors().primary;
    return (k.availableCredit ?? 0) > 0 ? Colors.green : Colors.red;
  }

  Widget _satir(BuildContext context, String etiket, String deger,
      {bool vurgu = false, Color? renk}) {
    final c = renk ?? (vurgu ? TColors().primary : TColors().darkGrey);

    // Görünüm ve dar ekran davranışı tek yerde: CardRuleRow (customer_rule_rows.dart).
    return CardRuleRow(
      label: etiket,
      color: c,
      child: Text(deger, style: Theme.of(context).textTheme.titleMedium!.apply(color: c)),
    );
  }
}
