import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/app_scope_controller.dart';
import '../../../controllers/erp_source_controller.dart';
import '../../../models/global_switches_model.dart';

/// Şirketler ekranının en üstündeki "Genel ayarlar" kartı — **altı anahtar**.
///
/// Hepsi `settings` tablosunun `GLOBAL_SETTINGS` satırında duruyor ve
/// `PUT /api/settings` ile **kısmi** güncelleniyor: vergi/kargo/puan ayarları
/// ezilmiyor. Bu alanların panelde tek sahibi bu karttır.
///
/// ⚠️ Faz 28: "misafire fiyat gösterme" artık **şirket başına** karar veriliyor
/// (`ErpSourceCard`). Buradaki anahtar yalnız **yedek** — kendi kararını
/// vermemiş şirketler için geçerli.
///
/// 🔴 Faz 31: kayıt ve ödeme üçlüsünü **yalnız `superAdmin` çevirir** (K29.6).
/// `admin` üçünü de **görür ama çeviremez** — görünmez yapılmadı, kilitlendi:
/// şirket admininin sistemin neden o modda olduğunu görebilmesi gerekiyor,
/// özellikle ödeme kapalıyken.
///
/// 🔴 Faz 33: kilit **kartın tamamına** yayıldı. Anahtarların hepsi
/// `PUT /api/settings`'e gidiyor, yani `admin` için hiçbiri yazılamıyor —
/// üstteki ikisi (misafir fiyatı yedeği, gecelik senkron) Faz 31'de kilitsiz
/// kalmıştı ve iyimser güncelleme yüzünden "çevrildi sanıp geri dönen" bir
/// anahtar gösteriyordu (K33.2: ekranda yalan kontrol kalmaz). Sebep artık
/// kartın **en başında bir kez** yazıyor; "Kayıt ve ödeme" bölümündeki kopya
/// kaldırıldı.
class GlobalSettingsCard extends StatelessWidget {
  const GlobalSettingsCard({super.key, required this.controller});

  final ErpSourceController controller;

  @override
  Widget build(BuildContext context) {
    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text: TTexts.globalSettings.tr, icon: Iconsax.setting_2),
          SizedBox(height: TSizes().spaceBtwSections),

          Obx(() {
            // Kartın BÜTÜN anahtarları `PUT /api/settings`'e gidiyor ve o uç
            // `superAdmin` kilidinde (K29.6). Kilit **arayüz kolaylığıdır**;
            // gerçek kapı ucun rol niteliğidir.
            final canWrite = AppScopeController.instance.canWriteGlobalResources;
            final locked = !canWrite || controller.switchesLoading.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sebep kartın EN BAŞINDA bir kez. Faz 33'e kadar yalnız
                // "Kayıt ve ödeme" bölümünde yazıyordu; artık kartın tamamı
                // için geçerli, iki kez yazmak gürültü olurdu.
                if (!canWrite) ...[
                  _hint(context, TTexts.globalSwitchSuperAdminOnly.tr, warning: true),
                  SizedBox(height: TSizes().spaceBtwItems),
                ],

                /// -- Misafire fiyat gösterme
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: controller.hidePricesForGuests.value,
                  onChanged:
                      locked ? null : (value) => controller.toggleHidePricesForGuests(value),
                  title: Text(TTexts.hidePricesForGuests.tr),
                  subtitle: Text(TTexts.hidePricesForGuestsDesc.tr),
                ),
                _hint(context, TTexts.hidePricesForGuestsHint.tr),
                // Faz 28 — bu anahtar artık YEDEK: kendi kararını vermemiş
                // (açılır listede "genel ayara uy" seçili) şirketler için
                // geçerli. Şirketin kendi seçimi bunu ezer.
                _hint(context, TTexts.hidePricesForGuestsFallbackHint.tr),
                // Faz 33 — `admin` genel yedeği çeviremiyor ama kendi
                // şirketinin kararını şirket kartından çevirebiliyor. İpucu
                // onu oraya yönlendiriyor; yoksa kilitli anahtar "hiçbir şey
                // yapamam" gibi okunur.
                if (!canWrite) _hint(context, TTexts.guestPricesCompanyCardHint.tr),
                SizedBox(height: TSizes().spaceBtwSections),

                /// -- FAZ 48: herkes stokta olmayan ürünü sipariş edebilir
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: controller.orderWithoutStockForAll.value,
                  onChanged: locked
                      ? null
                      : (value) => controller.toggleOrderWithoutStockForAll(value),
                  title: Text(TTexts.orderWithoutStockForAll.tr),
                  subtitle: Text(TTexts.orderWithoutStockForAllDesc.tr),
                ),
                _hint(context, TTexts.orderWithoutStockForAllHint.tr),
                SizedBox(height: TSizes().spaceBtwSections),

                /// -- Gecelik senkron zamanlayıcısı
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: controller.syncSchedulerEnabled.value,
                  onChanged: locked ? null : (value) => controller.toggleSyncScheduler(value),
                  title: Text(TTexts.syncSchedulerEnabled.tr),
                  subtitle: Text(TTexts.syncSchedulerEnabledDesc.tr),
                ),
                _hint(context, TTexts.syncSchedulerServerFlagHint.tr),
                SizedBox(height: TSizes().spaceBtwSections),

                /// -- Faz 29: kayıt ve ödeme (yalnız superAdmin)
                ..._registrationAndPayment(context, locked: locked),

                SizedBox(height: TSizes().spaceBtwItems / 2),
                _hint(context, TTexts.globalSettingsDelayHint.tr),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Kayıt anahtarları + ödeme modu.
  ///
  /// [locked] kartın tamamı için hesaplanıyor (Faz 33): bütün anahtarlar aynı
  /// uca (`PUT /api/settings`) gidiyor, dolayısıyla aynı kilide tabi. Sebep
  /// kartın başında bir kez yazılı — buradaki kopya **kaldırıldı**.
  List<Widget> _registrationAndPayment(BuildContext context, {required bool locked}) {
    return [
      Divider(height: TSizes().spaceBtwSections),
      TTextWithIcon(text: TTexts.registrationAndPayment.tr, icon: Iconsax.login_1),
      SizedBox(height: TSizes().spaceBtwItems),

      /// -- Perakende kayıt
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: controller.retailRegistrationEnabled.value,
        onChanged: locked ? null : (value) => controller.toggleRetailRegistration(value),
        title: Text(TTexts.retailRegistrationEnabled.tr),
        subtitle: Text(TTexts.retailRegistrationEnabledDesc.tr),
      ),

      /// -- Bayi kaydı
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: controller.companyRegistrationEnabled.value,
        onChanged: locked ? null : (value) => controller.toggleCompanyRegistration(value),
        title: Text(TTexts.companyRegistrationEnabled.tr),
        subtitle: Text(TTexts.companyRegistrationEnabledDesc.tr),
      ),
      _hint(context, TTexts.registrationSwitchHint.tr),
      SizedBox(height: TSizes().spaceBtwSections),

      /// -- Ödeme modu
      _paymentMode(context, locked: locked),
    ];
  }

  /// Ödeme modu — **anahtar değil açılır liste**.
  ///
  /// Bugün iki değer var ama K29.1 gereği kolon `TEXT` ve ileride üçüncü bir
  /// değer gelebilir; iki konumlu bir switch o günü taşıyamaz. Faz 28'de
  /// "misafir fiyatı" için aynı gerekçeyle üç durumlu açılır liste kullanıldı.
  Widget _paymentMode(BuildContext context, {required bool locked}) {
    final mode = controller.paymentMode.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          // `value` yerine `initialValue`: Flutter 3.38'de `value` kullanım
          // dışı ve ikisi de aynı davranıyor (değer değişince seçim yenileniyor).
          initialValue: mode,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: TTexts.paymentMode.tr,
            prefixIcon: const Icon(Iconsax.card),
            helperText: TTexts.paymentModeHint.tr,
            helperMaxLines: 3,
          ),
          items: const [
            DropdownMenuItem(
              value: GlobalSwitchesModel.paymentModeGateway,
              child: _PaymentModeLabel(TTexts.paymentModeGateway),
            ),
            DropdownMenuItem(
              value: GlobalSwitchesModel.paymentModeTransferOnly,
              child: _PaymentModeLabel(TTexts.paymentModeTransferOnly),
            ),
          ],
          onChanged: locked
              ? null
              : (value) {
                  if (value != null) controller.setPaymentMode(value);
                },
        ),
        SizedBox(height: TSizes().spaceBtwItems / 2),

        // `transfer_only` seçilmeden ÖNCE görülmesi gereken koşul: her aktif
        // şirketin en az bir aktif banka hesabı olmalı, yoksa o şirketin
        // müşterisi ödeme bilgisi göremez.
        _hint(context, TTexts.paymentModeTransferPrecondition.tr),

        // Canlı kontrol. Faz 30 SQL'i her şirkete satır kopyaladığı için bu
        // uyarı bugün çıkmayacak; **yeni bir şirket bağlandığında** çıkar.
        // Hesap listesi okunamadıysa (bankCoverageKnown = false) hiçbir şey
        // gösterilmiyor: "bilmiyorum"u "her şey yolunda" gibi sunmamak için.
        if (controller.bankCoverageKnown.value &&
            controller.companiesWithoutBankAccount.isNotEmpty)
          _hint(
            context,
            '${TTexts.paymentModeMissingBankDetails.tr}: '
            '${controller.companiesWithoutBankAccount.join(', ')}',
            warning: true,
          ),
      ],
    );
  }

  /// Kullanıcının panelden **göremeyeceği** koşulları anlatan ipucu satırı.
  Widget _hint(BuildContext context, String text, {bool warning = false}) {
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
}

/// `DropdownMenuItem` listesi `const` olabilsin diye ayrı widget: `.tr`
/// çalışma zamanında çözülüyor, sabit ifade içinde kullanılamaz.
class _PaymentModeLabel extends StatelessWidget {
  const _PaymentModeLabel(this.textKey);

  final String textKey;

  @override
  Widget build(BuildContext context) => Text(textKey.tr, overflow: TextOverflow.ellipsis);
}
