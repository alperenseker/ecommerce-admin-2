import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/bank_details/bank_details_repository.dart';
import '../../../data/repositories/erp_sources/erp_source_repository.dart';
import '../../../data/repositories/price_categories/price_category_repository.dart';
import '../../../data/repositories/setting/setting_repository.dart';
import '../../../data/repositories/warehouses/warehouse_repository.dart';
import '../../../utils/constants/text_strings.dart';
import '../models/erp_source_model.dart';
import '../models/global_switches_model.dart';
import '../models/price_category_model.dart';
import '../models/sync_run_model.dart';
import '../models/warehouse_model.dart';

/// Şirketler ekranının denetleyicisi: şirket listesi, her şirketin misafir
/// varsayılan fiyat listesi, senkron ayarları ve **beş genel anahtar**
/// (Faz 31'de kayıt/ödeme üçlüsü eklendi).
class ErpSourceController extends GetxController {
  static ErpSourceController get instance => Get.find();

  final ErpSourceRepository erpSourceRepository = Get.find<ErpSourceRepository>();
  final PriceCategoryRepository priceCategoryRepository = Get.find<PriceCategoryRepository>();
  final SettingsRepository settingsRepository = Get.find<SettingsRepository>();

  /// Yalnız "ödeme modu havaleye alınabilir mi" kontrolü için okunuyor —
  /// banka hesaplarının ekranı başka yerde (Uygulama ayarları).
  final BankDetailsRepository bankDetailsRepository = Get.find<BankDetailsRepository>();

  /// FAZ 46 — şirket kartındaki "site stoğu depoları" bölümünün seçenekleri.
  final WarehouseRepository warehouseRepository = Get.find<WarehouseRepository>();

  final RxBool loading = false.obs;
  final RxList<ErpSourceModel> sources = <ErpSourceModel>[].obs;

  /// Şirket kimliği → o şirketin **aktif** kategorileri (görünür olmayanlar dahil).
  /// Açılır liste görünür olanları gösteriyor; seçili kategori görünürlükten
  /// çıkarılmışsa yine de adıyla görünsün diye tamamı tutuluyor.
  final RxMap<String, List<PriceCategoryModel>> categoriesBySource =
      <String, List<PriceCategoryModel>>{}.obs;

  /// Kaydetme sürerken tekrar tıklanmasın diye: işlem gören şirketin kimliği.
  final RxString busySourceId = ''.obs;

  // ─── Genel anahtarlar ────────────────────────────────────────────────────
  final RxBool switchesLoading = false.obs;
  final RxBool hidePricesForGuests = false.obs;
  final RxBool syncSchedulerEnabled = true.obs;

  // ─── Faz 29 anahtarları (Faz 31 paneli) ──────────────────────
  // Üçünü de yalnız superAdmin çevirir (K29.6). `admin` **görür ama
  // çeviremez**: sistemin neden o modda olduğunu görebilmesi gerekiyor,
  // özellikle ödeme kapalıyken.
  final RxBool retailRegistrationEnabled = true.obs;
  final RxBool companyRegistrationEnabled = true.obs;
  final RxString paymentMode = GlobalSwitchesModel.paymentModeGateway.obs;

  /// FAZ 48 — "herkes stokta olmayan ürünü sipariş edebilir".
  final RxBool orderWithoutStockForAll = false.obs;

  /// Aktif banka hesabı **hiç olmayan** aktif şirketlerin görünen adları.
  ///
  /// `transfer_only` seçilmeden önceki canlı uyarının kaynağı: hesabı olmayan
  /// şirketin müşterisi nereye ödeme yapacağını göremez. Faz 30 SQL'i her
  /// şirkete satır kopyaladığı için bugün boş çıkıyor; **yeni bir şirket
  /// bağlandığında** işe yarayacak.
  final RxList<String> companiesWithoutBankAccount = <String>[].obs;

  /// Yukarıdaki liste gerçekten ölçülebildi mi. Banka hesapları okunamazsa
  /// (yetki, ağ) uyarı **gösterilmiyor** — boş liste ile "bilmiyorum"
  /// karışmasın, yanlış bir "her şey yolunda" izlenimi doğmasın.
  final RxBool bankCoverageKnown = false.obs;

  // ─── Son senkron koşuları (Faz 9) ────────────────────────────────────────
  /// Şirket kimliği → o şirketin son koşusu.
  final RxMap<String, SyncRunModel> latestRuns = <String, SyncRunModel>{}.obs;

  /// `GET /api/sync-runs/latest` cevap verdi mi. Uç yoksa senkron alanları
  /// ekranda **hiç gösterilmiyor** — ekran o uca bağlanmıyor.
  final RxBool syncFeatureAvailable = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAll();
  }

  /// Ekranın ihtiyacı olan her şeyi yükler.
  Future<void> fetchAll() async {
    try {
      loading.value = true;

      final list = await erpSourceRepository.getErpSources();
      sources.assignAll(list);

      await _loadCategories(list);
      await Future.wait([_loadGlobalSwitches(), _loadLatestRuns(), _loadBankCoverage()]);
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      loading.value = false;
    }
  }

  /// Her şirketin aktif kategorilerini çeker. Bir şirket okunamazsa **ekran
  /// düşmüyor**: o şirketin açılır listesi boş kalıyor, diğerleri çalışıyor.
  Future<void> _loadCategories(List<ErpSourceModel> list) async {
    final loaded = <String, List<PriceCategoryModel>>{};

    for (final source in list) {
      try {
        loaded[source.id] = await priceCategoryRepository.getByErpSource(source.id);
      } catch (e) {
        loaded[source.id] = <PriceCategoryModel>[];
      }
    }

    categoriesBySource.assignAll(loaded);
  }

  Future<void> _loadGlobalSwitches() async {
    try {
      switchesLoading.value = true;
      final switches = await settingsRepository.getGlobalSwitches();
      hidePricesForGuests.value = switches.hidePricesForGuests;
      syncSchedulerEnabled.value = switches.syncSchedulerEnabled;
      retailRegistrationEnabled.value = switches.retailRegistrationEnabled;
      companyRegistrationEnabled.value = switches.companyRegistrationEnabled;
      paymentMode.value = switches.paymentMode;
      orderWithoutStockForAll.value = switches.orderWithoutStockForAll;
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      switchesLoading.value = false;
    }
  }

  /// Hangi aktif şirketin **aktif** banka hesabı yok — `transfer_only`
  /// uyarısının verisi.
  ///
  /// `GET /api/bank-details` kapsamlı çalışıyor: `admin` yalnız kendi
  /// şirketlerinin satırlarını görür, `superAdmin` hepsini. Anahtarı zaten
  /// yalnız superAdmin çevirdiği için uyarı da tam listeyi görüyor.
  Future<void> _loadBankCoverage() async {
    try {
      // Depo listeyi `includeInactive: true` ile çekiyor; pasif hesap
      // "hesap yok" sayılmalı, o yüzden burada süzülüyor.
      final accounts = await bankDetailsRepository.getAllItems();
      final covered = accounts
          .where((a) => a.isActive)
          .map((a) => a.erpSourceId)
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet();

      companiesWithoutBankAccount.assignAll(
        sources.where((s) => s.isActive && !covered.contains(s.id)).map((s) => s.displayName),
      );
      bankCoverageKnown.value = true;
    } catch (e) {
      // İkincil bilgi: okunamazsa ekranın geri kalanı çalışsın, uyarı çıkmasın.
      companiesWithoutBankAccount.clear();
      bankCoverageKnown.value = false;
    }
  }

  Future<void> _loadLatestRuns() async {
    try {
      final runs = await erpSourceRepository.getLatestSyncRuns();
      if (runs == null) {
        syncFeatureAvailable.value = false;
        return;
      }

      syncFeatureAvailable.value = true;
      latestRuns.assignAll({for (final run in runs) run.erpSourceId: run});
    } catch (e) {
      // Koşu geçmişi ikincil bilgi; okunamazsa ekranın geri kalanı çalışsın.
      syncFeatureAvailable.value = false;
    }
  }

  /// Açılır listede gösterilecek kategoriler: **görünür** olanlar, artı
  /// seçili olan kategori (görünürlükten çıkarılmış olsa bile) — yoksa
  /// açılır listenin değeri listede bulunmaz ve widget hata verir.
  List<PriceCategoryModel> dropdownCategories(ErpSourceModel source) {
    final all = categoriesBySource[source.id] ?? const <PriceCategoryModel>[];
    final visible = all.where((c) => c.isVisible).toList();

    final selectedId = source.defaultPriceCategoryId;
    if (selectedId != null && !visible.any((c) => c.id == selectedId)) {
      final selected = all.firstWhereOrNull((c) => c.id == selectedId);
      if (selected != null) visible.add(selected);
    }

    visible.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.label.compareTo(b.label);
    });

    return visible;
  }

  /// Şirketin görünen adı — koşu satırlarında ve seçicide kullanılıyor.
  String sourceName(String erpSourceId) =>
      sources.firstWhereOrNull((s) => s.id == erpSourceId)?.displayName ?? erpSourceId;

  // ─── Yazma işlemleri ─────────────────────────────────────────────────────

  /// Şirketin panelden yönetilen alanlarını günceller (kısmi).
  ///
  /// [defaultPriceCategoryId] için **boş dize** "atamayı kaldır" demektir.
  Future<void> updateSource(
    ErpSourceModel source, {
    String? displayName,
    String? defaultPriceCategoryId,
    bool? syncEnabled,
    int? syncHour,
    bool? isActive,
  }) async {
    try {
      busySourceId.value = source.id;

      await erpSourceRepository.updateErpSource(
        source.id,
        ErpSourceUpdateDto(
          displayName: displayName,
          defaultPriceCategoryId: defaultPriceCategoryId,
          syncEnabled: syncEnabled,
          syncHour: syncHour,
          isActive: isActive,
        ),
      );

      // Sunucu doğrulaması (kategori bu şirkete ait mi, varsayılan şirket
      // pasife alınabilir mi) reddedebilir; bu yüzden listeyi tazeleyip
      // ekranda gerçekten yazılan değeri gösteriyoruz.
      await _refreshSources();

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.erpSourceUpdated.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      busySourceId.value = '';
    }
  }

  /// Faz 33 — şirketin **misafir varsayılan fiyat listesi**.
  ///
  /// Dar uç (`PATCH {id}/default-price-category`) `admin`'e de açık: varsayılan
  /// liste ortak kaynak değil, o şirketin kendi ticari kararıdır (K33.1).
  /// Bağlantı ve senkron alanları `superAdmin` kilidinde kalıyor (K33.3).
  ///
  /// 🔴 **İyimser davranılmıyor** — burada yazılan değer misafirin göreceği
  /// fiyattır. Yazma bitince liste tazeleniyor ve ekranda **sunucudan geleni**
  /// gösteriyoruz; sunucu reddederse (kategori bu şirkete ait değil, pasif)
  /// ekranda eski değer kalır.
  ///
  /// [priceCategoryId] boş gönderilmez: uç temizlemeye izin vermiyor (K33.4)
  /// ve çağıran taraf o seçeneği hiç sunmuyor.
  Future<void> setDefaultPriceCategory(
      ErpSourceModel source, String priceCategoryId) async {
    if (priceCategoryId.isEmpty) return;
    if (source.defaultPriceCategoryId == priceCategoryId) return;

    try {
      busySourceId.value = source.id;

      await erpSourceRepository.setDefaultPriceCategory(source.id, priceCategoryId);
      await _refreshSources();

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.defaultPriceCategorySaved.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      busySourceId.value = '';
    }
  }

  // ─── FAZ 46: site stoğu depoları (K46.4) ─────────────────────────────────

  /// Şirketin depoları (`GET /api/warehouses?erpSource={id}`), `IsStockSource`
  /// işaretli. Uç yoksa ya da okunamazsa **null** — bölüm sessizce gizlenir,
  /// kartın geri kalanı çalışmaya devam eder.
  Future<WarehouseList?> loadStockWarehouseOptions(ErpSourceModel source) async {
    try {
      return await warehouseRepository.getWarehouses(erpSource: source.id);
    } catch (e) {
      debugPrint('FAZ 46 depo listesi alınamadı (${source.code}): $e');
      return null;
    }
  }

  /// Önizleme (`dryRun: true`) — hiçbir şey yazılmaz. Hata bildirilir, null döner.
  Future<StockWarehousesResult?> previewStockWarehouses(
      ErpSourceModel source, List<String> warehouseGuids) async {
    try {
      return await erpSourceRepository.setStockWarehouses(
        source.id,
        warehouseGuids,
        dryRun: true,
      );
    } catch (e) {
      _notifyError(e);
      return null;
    }
  }

  /// Ayarı kaydeder. **Boş liste = bütün depolar** (ayar kapalı, bugünkü
  /// davranış). Dar uç `admin`'e de açık: depo seçimi o şirketin kendi
  /// kararı (`guest-prices` / `default-price-category` deseni). Etki bir
  /// sonraki senkronda — kart "Синхронизировать сейчас"ı öneriyor.
  Future<StockWarehousesResult?> saveStockWarehouses(
      ErpSourceModel source, List<String> warehouseGuids) async {
    try {
      busySourceId.value = source.id;

      final result = await erpSourceRepository.setStockWarehouses(
        source.id,
        warehouseGuids,
        dryRun: false,
      );

      // Modelin `stockWarehouses`'ı sunucudan gelsin. Yazma başarılı oldu;
      // liste tazelenemezse bu bir kayıt hatası sayılmaz.
      try {
        await _refreshSources();
      } catch (e) {
        debugPrint('Şirket listesi tazelenemedi: $e');
      }

      _notify(
        NotificationType.success,
        TTexts.stockWarehousesSaved.tr,
        TTexts.stockWarehousesNextSync.tr,
      );
      return result;
    } catch (e) {
      _notifyError(e);
      return null;
    } finally {
      busySourceId.value = '';
    }
  }

  void _notifyError(Object error) => _notify(
        NotificationType.error,
        TTexts.ohSnap.tr,
        error.toString(),
        duration: const Duration(seconds: 8),
      );

  void _notify(
    NotificationType type,
    String title,
    String? subTitle, {
    Duration duration = const Duration(seconds: 4),
  }) {
    final context = Get.context;
    if (context == null || !context.mounted) return;
    TNotificationOverlay.show(
      context: context,
      type: type,
      title: title,
      subTitle: subTitle,
      duration: duration,
      spacing: 10,
    );
  }

  /// Faz 28 — şirketin **misafir fiyat** kararını değiştirir.
  ///
  /// Üç durum var ve üçü de anlamlı:
  ///  * `null`  → şirket karar vermedi, genel ayardaki anahtara uyar
  ///  * `true`  → bu şirketin ürünlerinde misafir fiyat **görmez**
  ///  * `false` → misafir fiyatı **görür** (genel ayar kapalı olsa bile)
  ///
  /// Dar uç `admin`'e de açık; `PUT /api/erp-sources/{id}` (bağlantı ve senkron
  /// alanları) `superAdmin` kilidinde kalıyor.
  Future<void> setGuestPriceVisibility(ErpSourceModel source, bool? value) async {
    try {
      busySourceId.value = source.id;

      await erpSourceRepository.setGuestPriceVisibility(
        source.id,
        hidePricesForGuests: value,
        useGlobal: value == null,
      );

      await _refreshSources();

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.erpSourceUpdated.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      busySourceId.value = '';
    }
  }

  /// "Kategorileri 1C'den tazele" — `Справочник.ВидыЦен` **okunur**,
  /// 1C'ye hiçbir şey yazılmaz. Panelde girilen görünen ad ve görünürlük
  /// senkrondan etkilenmez.
  Future<void> refreshCategoriesFromErp(ErpSourceModel source) async {
    try {
      busySourceId.value = source.id;

      final result = await priceCategoryRepository.syncFromErp(source.id);
      categoriesBySource[source.id] =
          await priceCategoryRepository.getByErpSource(source.id);

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: '${TTexts.priceCategoriesRefreshed.tr}: '
            '${result.fetchedFromErp} → +${result.added} / ${result.activeTotal}',
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      busySourceId.value = '';
    }
  }

  /// "Şimdi senkronize et" — ürünleri 1C'den tazeler (arka planda).
  /// Aynı şirkette bir koşu sürüyorsa API 409 döner ve mesajı gösterilir.
  Future<void> triggerSync(ErpSourceModel source) async {
    try {
      busySourceId.value = source.id;

      final message = await erpSourceRepository.triggerSync(source.id);
      await _loadLatestRuns();

      TLoaders.successSnackBar(title: TTexts.success.tr, message: message);
    } catch (e) {
      TLoaders.warningSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      busySourceId.value = '';
    }
  }

  /// Son koşu özetini tazeler (arka plandaki koşu bitmiş olabilir).
  Future<void> refreshLatestRuns() => _loadLatestRuns();

  /// "Misafire fiyat gösterme" anahtarı. Değişiklik **en geç 60 saniyede**
  /// yürürlüğe girer (API tarafı önbelleği düşürüyor).
  Future<void> toggleHidePricesForGuests(bool value) async {
    final previous = hidePricesForGuests.value;
    hidePricesForGuests.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(hidePricesForGuests: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      hidePricesForGuests.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// FAZ 48 — "herkes stokta olmayan ürünü sipariş edebilir" anahtarı.
  /// Müşteriye tek tek verilen yetkiye (müşteri → şirket ayarları) dokunmaz.
  Future<void> toggleOrderWithoutStockForAll(bool value) async {
    final previous = orderWithoutStockForAll.value;
    orderWithoutStockForAll.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(orderWithoutStockForAll: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      orderWithoutStockForAll.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// "Gecelik senkron zamanlayıcısı" anahtarı — **manuel tetiği etkilemez**.
  Future<void> toggleSyncScheduler(bool value) async {
    final previous = syncSchedulerEnabled.value;
    syncSchedulerEnabled.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(syncSchedulerEnabled: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      syncSchedulerEnabled.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// Faz 29 — perakende (bireysel) kayıt anahtarı. **Yalnız superAdmin**
  /// (K29.6); `admin` çağırırsa API 403 döner. Kapatmak mevcut hesapları
  /// etkilemez, yalnız yeni kaydı durdurur.
  Future<void> toggleRetailRegistration(bool value) async {
    final previous = retailRegistrationEnabled.value;
    retailRegistrationEnabled.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(retailRegistrationEnabled: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      retailRegistrationEnabled.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// Faz 29 — bayi (BIN'li şirket) kayıt anahtarı. **Yalnız superAdmin**.
  /// Kapatmak şirket kaydının aktif her 1C'de kart açmasını da durdurur.
  Future<void> toggleCompanyRegistration(bool value) async {
    final previous = companyRegistrationEnabled.value;
    companyRegistrationEnabled.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(companyRegistrationEnabled: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      companyRegistrationEnabled.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// Faz 29 — genel ödeme modu. **Yalnız superAdmin**.
  ///
  /// Anahtar değil açılır liste: bugün iki değer var ama kolon `TEXT` (K29.1)
  /// ve ileride üçüncü bir değer gelebilir; iki konumlu bir switch o günü
  /// taşıyamaz.
  Future<void> setPaymentMode(String value) async {
    if (paymentMode.value == value) return;
    if (!GlobalSwitchesModel.paymentModes.contains(value)) return;

    final previous = paymentMode.value;
    paymentMode.value = value;

    try {
      await settingsRepository.updateGlobalSwitches(paymentMode: value);
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.globalSettingsSaved.tr,
      );
    } catch (e) {
      paymentMode.value = previous;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  Future<void> _refreshSources() async {
    final list = await erpSourceRepository.getErpSources();
    sources.assignAll(list);
  }
}
