import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../routes/routes.dart';
import '../../../../../utils/constants/text_strings.dart';
import '../../../controllers/app_scope_controller.dart';
import '../../../controllers/erp_source_controller.dart';
import '../../../models/erp_source_model.dart';
import '../../../models/price_category_model.dart';
import '../../../models/sync_run_model.dart';
import 'stock_warehouses_section.dart';

/// Tek bir şirketin (1C bağlantısının) satırı.
///
/// **Bağlantı bilgileri (adres, kullanıcı, şifre) buradan değiştirilemez** —
/// `code` `products.erpsource` ile bağlı, şifre sunucudaki `appsettings`'te.
/// Panelden yönetilen alanlar: ad, aktiflik, misafir varsayılan fiyat listesi,
/// senkron ayarları.
///
/// **FAZ 43:** "listesi yoksa ürünleri gizle" (`hideWhenNoCategory`) anahtarı
/// kaldırıldı — API hiçbir sorguda kullanmıyordu (ölü ayar). Kolon ve API
/// alanı yerinde duruyor (veri silme yok); panel artık okumuyor/yazmıyor.
///
/// 🔴 **Faz 33 — rol davranışı.** Kartın kontrolleri iki gruba ayrıldı:
///  * **Şirkete ait** (her ikisi de `admin`'e AÇIK, dar uçlardan yazılıyor):
///    varsayılan fiyat listesi (K33.1) ve misafir fiyat kararı (Faz 28).
///  * **Bağlantı ve senkron** (`superAdmin`, `PUT /api/erp-sources/{id}`):
///    ad, aktiflik, senkron anahtarı/saati (K33.3).
///
/// **FAZ 46:** şirkete ait gruba "Склады для остатков на сайте" eklendi
/// ([StockWarehousesSection], dar uç `PATCH {id}/stock-warehouses`).
///
/// İkinci grup `admin`'de **kilitli** (`onChanged: null`) ve sebebi kartta
/// **bir kez** yazıyor — görünmez YAPILMADI (K33.2): şirket admininin sistemin
/// neden o hâlde olduğunu görebilmesi gerekiyor. Kilit **arayüz kolaylığıdır**;
/// gerçek kapı ucun kendi rol niteliğidir.
class ErpSourceCard extends StatelessWidget {
  const ErpSourceCard({super.key, required this.controller, required this.source});

  final ErpSourceController controller;
  final ErpSourceModel source;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final busy = controller.busySourceId.value == source.id;
      final categories = controller.dropdownCategories(source);
      final run = controller.latestRuns[source.id];

      // Bağlantı/senkron alanlarını yazabiliyor muyuz (K33.3). Varsayılan
      // fiyat listesi ve misafir fiyat kararı BUNA BAKMIYOR — onlar şirkete
      // ait ve kendi dar uçlarından yazılıyor.
      final canWriteConnection = AppScopeController.instance.canWriteCompanyConnection;
      final connectionLocked = busy || !canWriteConnection;

      return TContainer(
        padding: EdgeInsets.all(TSizes().defaultSpace),
        margin: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(context, busy, connectionLocked),
            const Divider(),

            // Kilit sebebi kartta BİR KEZ. Her satırda tekrarlansaydı kart
            // okunmaz olurdu (Faz 31'in "Kayıt ve ödeme" bölümündeki desen).
            if (!canWriteConnection) ...[
              SizedBox(height: TSizes().xs),
              _note(context, TTexts.companyConnectionSuperAdminOnly.tr, Colors.orange.shade800),
            ],
            SizedBox(height: TSizes().spaceBtwItems),

            _defaultPriceCategory(context, categories, busy, canWriteConnection),
            SizedBox(height: TSizes().spaceBtwItems),

            _guestPrices(context, busy),
            SizedBox(height: TSizes().spaceBtwItems),

            // FAZ 46 (K46.4) — site stoğu depoları: şirkete ait, `admin`'e
            // AÇIK (dar uç). Depo listesi alınamazsa bölüm hiç çizilmez;
            // görünürken alt boşluğunu kendisi bırakır.
            StockWarehousesSection(
              key: ValueKey('stock-warehouses-${source.id}'),
              controller: controller,
              source: source,
              busy: busy,
              syncAvailable: controller.syncFeatureAvailable.value,
            ),

            _syncSettings(context, connectionLocked),

            if (controller.syncFeatureAvailable.value) ...[
              SizedBox(height: TSizes().spaceBtwItems),
              _lastRun(context, run),
            ],

            SizedBox(height: TSizes().spaceBtwSections),
            _actions(context, busy),
          ],
        ),
      );
    });
  }

  /// Faz 28 — **misafire fiyat gizleme**, şirket başına.
  ///
  /// Üç durumlu: genel ayara uy / gizle / göster. Anahtar yerine açılır liste,
  /// çünkü "genel ayara uy" bir üçüncü durum ve iki konumlu bir switch onu
  /// ifade edemez. Genel ayardaki anahtar artık yalnız **yedek**.
  ///
  /// Bu bölüm `admin`'e de açık (dar uç); bağlantı ve senkron alanları
  /// `superAdmin` kilidinde kalıyor.
  Widget _guestPrices(BuildContext context, bool busy) {
    final globalOn = controller.hidePricesForGuests.value;

    return DropdownButtonFormField<String>(
      initialValue: source.hidePricesForGuests == null
          ? 'global'
          : (source.hidePricesForGuests! ? 'hide' : 'show'),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: TTexts.hidePricesForGuests.tr,
        prefixIcon: const Icon(Iconsax.eye_slash),
        helperText: TTexts.guestPricesCompanyHint.tr,
        helperMaxLines: 3,
      ),
      items: [
        DropdownMenuItem(
          value: 'global',
          child: Text(
            '${TTexts.guestPricesUseGlobal.tr} · '
            '${globalOn ? TTexts.guestPricesHidden.tr : TTexts.guestPricesVisible.tr}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        DropdownMenuItem(value: 'hide', child: Text(TTexts.guestPricesHidden.tr)),
        DropdownMenuItem(value: 'show', child: Text(TTexts.guestPricesVisible.tr)),
      ],
      onChanged: busy
          ? null
          : (value) => controller.setGuestPriceVisibility(
                source,
                value == 'global' ? null : value == 'hide',
              ),
    );
  }

  /// Ad, kod, varsayılan/pasif rozeti ve aktiflik anahtarı.
  ///
  /// Ad ve aktiflik `PUT /api/erp-sources/{id}`'e gidiyor → `admin`'de
  /// [connectionLocked] (K33.3): düğme ve anahtar **tıklanamaz**, hiçbir
  /// istek üretilmez.
  Widget _header(BuildContext context, bool busy, bool connectionLocked) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Iconsax.buildings_2, size: 20),
        SizedBox(width: TSizes().spaceBtwItems / 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      source.displayName,
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Iconsax.edit, size: 18),
                    tooltip: connectionLocked
                        ? TTexts.companyConnectionSuperAdminOnly.tr
                        : TTexts.edit.tr,
                    onPressed: connectionLocked ? null : () => _openRenameDialog(context),
                  ),
                ],
              ),
              Wrap(
                spacing: TSizes().spaceBtwItems / 2,
                runSpacing: TSizes().xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _badge(context, source.code, TColors().darkGrey),
                  if (source.isDefault) _badge(context, TTexts.defaultErpSource.tr, TColors().info),
                  if (!source.isActive) _badge(context, TTexts.passive.tr, TColors().warning),
                ],
              ),
            ],
          ),
        ),
        // Varsayılan şirket pasife alınamaz — API de reddediyor.
        Tooltip(
          message: connectionLocked && !source.isDefault
              ? TTexts.companyConnectionSuperAdminOnly.tr
              : source.isDefault
                  ? TTexts.defaultErpSourceCannotBeDisabled.tr
                  : TTexts.active.tr,
          child: Switch(
            value: source.isActive,
            onChanged: connectionLocked || source.isDefault
                ? null
                : (value) => controller.updateSource(source, isActive: value),
          ),
        ),
      ],
    );
  }

  /// Misafir ziyaretçinin göreceği fiyat listesi — **şirkete aittir** (K33.1).
  ///
  /// 🔴 Kontrol `admin` için **AÇIK** kalır: kart zaten yalnız kapsamdaki
  /// şirketler için çiziliyor (`GET /api/erp-sources` sunucuda süzüyor), yani
  /// kartı gören admin o şirketi yazabilir. Yazma dar uçtan gidiyor
  /// (`PATCH {id}/default-price-category`), `PUT`'a hiç dokunulmuyor.
  ///
  /// ⚠️ **"— (atama yok)" seçeneği yalnız `superAdmin`'de** ([canClear]):
  /// temizleme dar uçta YOK (K33.4), `PUT`'ta kaldı. `admin`'e o seçeneği
  /// sunmak 400 ile biterdi — var olmayan bir seçenek göstermek K33.2'nin
  /// ihlalidir.
  Widget _defaultPriceCategory(
    BuildContext context,
    List<PriceCategoryModel> categories,
    bool busy,
    bool canClear,
  ) {
    final value = source.defaultPriceCategoryId;
    final missing = source.hasDefaultPriceCategory && !categories.any((c) => c.id == value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String?>(
          // Seçili kategori listede yoksa (silinmiş olabilir) boş göster;
          // yanlış listeye düşmektense "seçilmedi" göstermek doğrusu.
          // Atama hiç yoksa değer null kalır: `DropdownButton` null değeri
          // eşleşen bir madde olmadan da kabul ediyor, alan boş görünür ve
          // sebebi aşağıdaki uyarı satırı yazıyor.
          value: missing ? null : value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: TTexts.defaultPriceCategory.tr,
            helperText: TTexts.defaultPriceCategoryHelper.tr,
            helperMaxLines: 3,
            prefixIcon: const Icon(Iconsax.tag),
          ),
          items: [
            if (canClear)
              DropdownMenuItem<String?>(
                value: null,
                child: Text(TTexts.notSelected.tr),
              ),
            ...categories.map(
              (category) => DropdownMenuItem<String?>(
                value: category.id,
                child: Text(
                  '${category.label}  ·  ${category.code}'
                  '${category.isVisible ? '' : '  ·  ${TTexts.hiddenFromCustomers.tr}'}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: busy
              ? null
              : (selected) {
                  if (selected == null) {
                    // Temizleme yalnız `superAdmin`'in geniş `PUT`'undan
                    // geçer: boş dize "atamayı kaldır" demek (K33.4).
                    controller.updateSource(source, defaultPriceCategoryId: '');
                  } else {
                    controller.setDefaultPriceCategory(source, selected);
                  }
                },
        ),
        if (!source.hasDefaultPriceCategory) ...[
          SizedBox(height: TSizes().xs),
          _note(context, TTexts.defaultPriceCategoryMissing.tr, TColors().warning),
        ] else if (missing) ...[
          // Kayıtlı varsayılan artık şirketin aktif listeleri arasında değil
          // (1C'de silinmiş olabilir). Açılır liste boş görünüyor; sebebini
          // yazmazsak admin "seçilmiş sanıyordum" durumunda kalır.
          SizedBox(height: TSizes().xs),
          _note(context, TTexts.defaultPriceCategoryUnknown.tr, TColors().error),
        ],
      ],
    );
  }

  /// Senkron açık/kapalı + saat.
  ///
  /// İkisi de `PUT /api/erp-sources/{id}`'e gidiyor → `admin`'de kilitli
  /// (K33.3). Manuel tetik (`POST {id}/sync`) kilitli DEĞİL: o uç `admin`'e
  /// açık ve kapsamlı.
  Widget _syncSettings(BuildContext context, bool connectionLocked) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: source.syncEnabled,
            onChanged: connectionLocked
                ? null
                : (value) => controller.updateSource(source, syncEnabled: value),
            title: Text(TTexts.syncEnabled.tr),
            subtitle: Text(TTexts.syncEnabledDesc.tr),
          ),
        ),
        SizedBox(width: TSizes().spaceBtwItems),
        Expanded(
          child: DropdownButtonFormField<int>(
            value: source.syncHour,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: TTexts.syncHour.tr,
              helperText: TTexts.syncHourHelper.tr,
              helperMaxLines: 2,
              prefixIcon: const Icon(Iconsax.clock),
            ),
            items: List.generate(
              24,
              (hour) => DropdownMenuItem(
                value: hour,
                child: Text('${hour.toString().padLeft(2, '0')}:00'),
              ),
            ),
            onChanged: connectionLocked
                ? null
                : (value) {
                    if (value != null) controller.updateSource(source, syncHour: value);
                  },
          ),
        ),
      ],
    );
  }

  /// Son senkron koşusunun özeti (Faz 9). Koşu yoksa satır yine gösteriliyor.
  Widget _lastRun(BuildContext context, SyncRunModel? run) {
    if (run == null) {
      return _note(context, TTexts.syncRunNone.tr, TColors().darkGrey);
    }

    final color = run.isFailed
        ? TColors().error
        : run.isRunning
            ? TColors().info
            : TColors().success;

    // Sunucu saati UTC; koşu zamanı yerel saate çevrilerek gösteriliyor.
    final started = run.startedAt == null
        ? '—'
        : TFormatter.formatDateAndTime(run.startedAt!.toLocal());

    final summary = '${TTexts.syncRunAdded.tr}: ${run.added} · '
        '${TTexts.syncRunUpdated.tr}: ${run.updated} · '
        '${TTexts.syncRunStockChanged.tr}: ${run.stockChanged} · '
        '${TTexts.syncRunPriceChanged.tr}: ${run.priceChanged}';

    return TContainer(
      padding: EdgeInsets.all(TSizes().md),
      backgroundColor: color.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Iconsax.refresh_circle, size: 16, color: color),
              SizedBox(width: TSizes().spaceBtwItems / 2),
              Expanded(
                child: Text(
                  '${TTexts.lastSyncRun.tr}: $started · ${run.status}'
                  '${run.isScheduled ? ' (${TTexts.syncRunScheduled.tr})' : ''}',
                  style: Theme.of(context).textTheme.titleSmall!.apply(color: color),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Iconsax.refresh, size: 16),
                tooltip: TTexts.refresh.tr,
                onPressed: controller.refreshLatestRuns,
              ),
            ],
          ),
          SizedBox(height: TSizes().xs),
          Text(summary, style: Theme.of(context).textTheme.bodySmall),
          if (run.errorMessage != null) ...[
            SizedBox(height: TSizes().xs),
            Text(
              run.errorMessage!,
              style: Theme.of(context).textTheme.bodySmall!.apply(color: TColors().error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, bool busy) {
    return Wrap(
      spacing: TSizes().spaceBtwItems,
      runSpacing: TSizes().spaceBtwItems / 2,
      children: [
        OutlinedButton.icon(
          onPressed: busy ? null : () => controller.refreshCategoriesFromErp(source),
          icon: const Icon(Iconsax.tag, size: 16),
          label: Text(TTexts.refreshPriceCategoriesFromErp.tr),
        ),
        OutlinedButton.icon(
          onPressed: () => Get.toNamed(
            TRoutes.priceCategories,
            parameters: {'erpSourceId': source.id},
          ),
          icon: const Icon(Iconsax.money_change, size: 16),
          label: Text(TTexts.sidebarPriceCategories.tr),
        ),
        if (controller.syncFeatureAvailable.value)
          ElevatedButton.icon(
            onPressed: busy ? null : () => controller.triggerSync(source),
            icon: const Icon(Iconsax.refresh, size: 16),
            label: Text(TTexts.syncNow.tr),
          ),
      ],
    );
  }

  Widget _badge(BuildContext context, String text, Color color) {
    return TContainer(
      padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: TSizes().xs / 2),
      backgroundColor: color.withValues(alpha: 0.12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall!.apply(color: color),
      ),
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

  void _openRenameDialog(BuildContext context) {
    final nameController = TextEditingController(text: source.displayName);

    Get.dialog(
      Dialog(
        child: Container(
          width: 480,
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                TTexts.editErpSource.tr,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              TextFormField(
                controller: nameController,
                decoration: InputDecoration(labelText: TTexts.erpSourceDisplayName.tr),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),

              // Bağlantı alanları salt okunur: kod ürünlere bağlı, adres ve
              // kullanıcı adı veritabanından, şifre appsettings'ten geliyor.
              TextFormField(
                initialValue: source.code,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: TTexts.erpSourceCode.tr,
                  helperText: TTexts.erpSourceCodeHelper.tr,
                  helperMaxLines: 2,
                ),
              ),
              SizedBox(height: TSizes().spaceBtwInputFields),
              TextFormField(
                initialValue: source.baseUrl,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: TTexts.erpSourceBaseUrl.tr,
                  helperText: TTexts.erpSourceConnectionHelper.tr,
                  helperMaxLines: 2,
                ),
              ),
              SizedBox(height: TSizes().spaceBtwSections),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Get.back(), child: Text(TTexts.cancel.tr)),
                  SizedBox(width: TSizes().spaceBtwItems),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameController.text.trim();
                      Get.back();
                      if (name.isNotEmpty && name != source.displayName) {
                        controller.updateSource(source, displayName: name);
                      }
                    },
                    child: Text(TTexts.save.tr),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
