import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

import '../../../data/repositories/products/products_repository.dart';
import '../../../data/repositories/user/customer_product_rules_repository.dart';
import '../../../data/repositories/user/user_repository.dart';
import '../../../utils/constants/text_strings.dart';
import '../../../utils/helpers/web_file_helper.dart';
import '../../product_management/models/product_model.dart';
import '../models/customer_product_rule_model.dart';
import '../models/user_model.dart';
import 'customer_card_access.dart';
import 'customer_rule_row_state.dart';

export 'customer_rule_row_state.dart';

/// FAZ 43 — müşterinin "özel ürünleri" (müşteri × ürün kuralları) sayfası.
///
/// Şirket başına: tablo (ürün, SKU, satış birimi, müşterinin liste fiyatı,
/// özel fiyat, görünürlük, kaynak, not), ürün arama + ekleme, toplu seçim +
/// toplu görünürlük, Excel. Değişiklikler satırlarda birikir, **"Kaydet"**
/// yalnız değişen satırları tek istekte yazar (uç hep ya hiç).
///
/// K35.15: şirketin sipariş kanalı `script` değilse özel fiyat sütunu
/// kilitli, sebep bir kez yazılı; görünürlük açık. K33.2: yetki yoksa
/// kontroller kilitli, hiçbir şey gizlenmez.
class CustomerProductRulesController extends GetxController {
  static CustomerProductRulesController get instance => Get.find();

  final CustomerProductRulesRepository _repository = Get.find<CustomerProductRulesRepository>();
  final ProductRepository _productRepository = Get.find<ProductRepository>();
  final UserRepository _userRepository = Get.find<UserRepository>();

  final userId = ''.obs;
  final customerName = ''.obs;

  /// Kapsamdaki şirket blokları (sunucunun döndürdüğü sıra).
  final RxList<CustomerProductRuleCompany> companies = <CustomerProductRuleCompany>[].obs;

  /// Seçili şirketin KODU.
  final selectedCode = ''.obs;

  /// Seçili şirketin satırları.
  final RxList<RuleRowState> rows = <RuleRowState>[].obs;

  final isLoading = false.obs;
  final isSaving = false.obs;
  final loadError = ''.obs;

  // ── süzgeçler ──
  final searchController = TextEditingController();
  final query = ''.obs;

  /// `null` = hepsi; aksi hâlde görünürlük değeri.
  final RxnString visibilityFilter = RxnString();
  final onlySpecialPrice = false.obs;
  final onlyChanged = false.obs;

  /// Tablo büyük olabilir (Excel ile 5.000 kural): satırlar dilim dilim çizilir.
  static const int pageSize = 100;
  final displayedCount = pageSize.obs;

  // ── Excel ──
  final isExporting = false.obs;
  final isImporting = false.obs;
  final pickedFileName = ''.obs;
  final Rxn<CustomerRuleImportResult> importPreview = Rxn<CustomerRuleImportResult>();
  final Rxn<CustomerRuleImportResult> importApplied = Rxn<CustomerRuleImportResult>();
  final importError = ''.obs;

  /// Önizleme uyarısı (ör. dosya aynı müşterinin BAŞKA şirketine ait).
  final importWarning = ''.obs;
  Uint8List? _pickedBytes;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments is UserModel) {
      final user = Get.arguments as UserModel;
      userId.value = user.id;
      customerName.value = _nameOf(user);
    }
    final idParam = Get.parameters['id'] ?? '';
    if (idParam.isNotEmpty) userId.value = idParam;
    selectedCode.value = Get.parameters['erpSource'] ?? '';
    load();
  }

  @override
  void onClose() {
    // Sayfa kapanırken de alanlar bir kare daha ağaçta olabilir (geçiş).
    _disposeLater(rows.toList());
    final search = searchController;
    WidgetsBinding.instance.addPostFrameCallback((_) => search.dispose());
    super.onClose();
  }

  /// Satırın metin denetleyicileri, onları kullanan `TextField`'lar ağaçtan
  /// çıktıktan SONRA atılır (aynı karede atmak "disposed controller" hatası).
  static void _disposeLater(List<RuleRowState> old) {
    if (old.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
  }

  // ── seçili şirket ─────────────────────────────────────────────────────

  CustomerProductRuleCompany? get company =>
      companies.firstWhereOrNull((c) => c.erpSourceCode == selectedCode.value);

  /// Bu şirkette yazabilir miyiz (K33.2 + kapsam).
  bool get canWrite => CustomerCardAccess.canEdit(company?.erpSourceId);

  /// K35.15 — özel fiyat sütunu kilitli mi.
  bool get priceLocked => !(company?.specialPriceAllowed ?? false);

  bool get selectedOnly => company?.isSelectedOnly ?? false;

  String? get currency => company?.priceCurrency;

  // ── türetilmiş listeler ───────────────────────────────────────────────

  List<RuleRowState> get dirtyRows => rows.where((r) => r.isDirty).toList();

  bool get hasChanges => rows.any((r) => r.isDirty);

  List<RuleRowState> get selectedRows => rows.where((r) => r.selected.value).toList();

  List<RuleRowState> get filteredRows {
    final q = query.value.trim().toLowerCase();
    final vis = visibilityFilter.value;
    return rows.where((r) {
      if (q.isNotEmpty) {
        final hay = '${r.original.productName} ${r.original.sku ?? ''} ${r.note.text}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      if (vis != null && r.visibility.value != vis) return false;
      if (onlySpecialPrice.value && r.priceValue == null) return false;
      if (onlyChanged.value && !r.isDirty) return false;
      return true;
    }).toList();
  }

  /// Şu anki (kaydedilmemiş dahil) satırlarla "her zaman göster" sayısı —
  /// `selected_only` modunda müşterinin göreceği ürün sayısı buna bağlı.
  int get pendingVisibleCount => rows
      .where((r) =>
          !r.becomesEmpty &&
          r.visibility.value == CatalogVisibility.visible &&
          !r.original.cannotForceVisible)
      .length;

  // ── yükleme ───────────────────────────────────────────────────────────

  Future<void> load() async {
    if (userId.value.isEmpty) {
      loadError.value = TTexts.customerRulesNoCustomer.tr;
      return;
    }

    try {
      isLoading.value = true;
      loadError.value = '';

      if (customerName.value.isEmpty) {
        try {
          final user = await _userRepository.getSingleItem(userId.value);
          customerName.value = _nameOf(user);
        } catch (_) {
          // Ad yalnız başlık için; okunamazsa kimlikle devam.
          customerName.value = userId.value;
        }
      }

      final blocks = await _repository.getRules(userId.value);
      companies.assignAll(blocks);

      if (company == null) {
        selectedCode.value = blocks.isNotEmpty ? blocks.first.erpSourceCode : '';
      }
      _buildRows();
    } catch (e) {
      loadError.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void _buildRows() {
    _disposeLater(rows.toList());
    final block = company;
    rows.assignAll(block == null ? const [] : block.rules.map(RuleRowState.new));
    displayedCount.value = pageSize;
  }

  /// Şirket değiştirme. Kaydedilmemiş değişiklik varsa çağıran önce sorar.
  void selectCompany(String code) {
    if (code == selectedCode.value) return;
    selectedCode.value = code;
    clearFilters();
    _buildRows();
  }

  void clearFilters() {
    searchController.clear();
    query.value = '';
    visibilityFilter.value = null;
    onlySpecialPrice.value = false;
    onlyChanged.value = false;
  }

  void setQuery(String value) {
    query.value = value;
    displayedCount.value = pageSize;
  }

  void loadMore() => displayedCount.value += pageSize;

  // ── satır işlemleri ───────────────────────────────────────────────────

  void selectAllFiltered(bool value) {
    for (final r in filteredRows) {
      r.selected.value = value;
    }
  }

  void clearSelection() {
    for (final r in rows) {
      r.selected.value = false;
    }
  }

  /// Seçilenlere görünürlük — kaydetmez, satırlara yazar.
  void setVisibilityForSelected(String visibility) {
    for (final r in selectedRows) {
      r.removed.value = false;
      r.visibility.value = visibility;
      r.touch();
    }
    rows.refresh();
  }

  /// Seçilenlerin kuralını kaldır (kayıtta silinir). Taslak satır hemen düşer.
  void removeSelected() {
    for (final r in selectedRows) {
      removeRow(r, refresh: false);
    }
    rows.refresh();
  }

  void removeRow(RuleRowState row, {bool refresh = true}) {
    if (row.isDraft) {
      rows.remove(row);
      _disposeLater([row]);
    } else {
      row.removed.value = true;
      row.selected.value = false;
      row.touch();
    }
    if (refresh) rows.refresh();
  }

  void restoreRow(RuleRowState row) {
    row.removed.value = false;
    row.touch();
    rows.refresh();
  }

  /// Bütün kaydedilmemiş değişiklikleri geri al.
  void discardChanges() {
    final drafts = rows.where((r) => r.isDraft).toList();
    rows.removeWhere((r) => r.isDraft);
    _disposeLater(drafts);
    for (final r in rows) {
      r.discard();
    }
    rows.refresh();
  }

  // ── ürün arama ve ekleme ───────────────────────────────────────────────

  /// Şirketin ürünlerinde arama — **taslaklar dahil** ("her zaman göster" için
  /// gerekli). Fiyat müşteri adına çözülür (`userId`), yani liste fiyatı
  /// müşterinin göreceği fiyattır.
  Future<List<ProductModel>> searchProducts(String text) async {
    final block = company;
    if (block == null) return const [];
    return _productRepository.searchProductsByErpSource(
      text.trim(),
      block.erpSourceCode,
      userId: userId.value,
      limit: 50,
    );
  }

  bool hasRowFor(String productId) => rows.any((r) => r.productId == productId);

  /// Arama sonuçlarından taslak satırlar ekler (zaten listede olanlar atlanır).
  /// Hiçbir şey yazılmaz; "Kaydet" bekler.
  int addProducts(List<ProductModel> products, String visibility) {
    final block = company;
    if (block == null) return 0;

    final added = <RuleRowState>[];
    for (final p in products) {
      if (hasRowFor(p.id)) continue;
      final base = (p.basePrice ?? 0) > 0 ? p.basePrice : null;
      added.add(RuleRowState(CustomerProductRule.draft(
        productId: p.id,
        productName: p.title,
        sku: p.sku,
        erpSource: p.erpSource ?? block.erpSourceCode,
        isActive: p.isActive ?? false,
        status: p.status,
        syncStatus: p.syncStatus,
        baseUnit: p.baseUnit,
        salesUnitName: p.salesUnitName,
        salesUnitSize: p.salesUnitSize,
        listPrice: base,
        currency: block.priceCurrency,
        visibility: visibility,
      )));
    }

    // Yeni satırlar üstte: admin eklediğini hemen görsün.
    rows.insertAll(0, added);
    if (added.isNotEmpty) {
      clearFilters();
      displayedCount.value = pageSize;
    }
    return added.length;
  }

  // ── kayıt ─────────────────────────────────────────────────────────────

  /// İstemci doğrulaması — sunucuyla aynı sınırlar; hatalı satırları işaretler.
  bool _validate(List<RuleRowState> dirty) {
    var ok = true;
    for (final r in dirty) {
      r.error.value = null;
      if (r.removed.value) continue;

      if (!priceLocked) {
        final err = CustomerRuleLogic.checkPrice(r.price.text);
        if (err != null) {
          r.error.value = priceErrorText(err);
          ok = false;
          continue;
        }
      }

      if ((r.noteValue?.length ?? 0) > CustomerRuleLogic.maxNoteLength) {
        r.error.value = TTexts.customerRulesNoteTooLong
            .trParams({'max': '${CustomerRuleLogic.maxNoteLength}'});
        ok = false;
      }
    }
    return ok;
  }

  static String priceErrorText(String code) {
    switch (code) {
      case 'positive':
        return TTexts.customerRulesPricePositive.tr;
      case 'decimals':
        return TTexts.customerRulesPriceDecimals.tr;
      case 'max':
        return TTexts.customerRulesPriceMax.tr;
      default:
        return TTexts.customerRulesPriceInvalid.tr;
    }
  }

  /// Değişen satırları tek istekte yazar. Başarısızsa **hiçbir satır
  /// yazılmamıştır**; hatalı satırlar işaretlenir, değişiklikler kaybolmaz.
  Future<bool> save() async {
    if (isSaving.value || !canWrite) return false;

    final dirty = dirtyRows;
    if (dirty.isEmpty) {
      _notifyWarning(TTexts.customerRulesNoChanges.tr);
      return false;
    }
    if (!_validate(dirty)) {
      rows.refresh();
      _notifyError(TTexts.customerRulesFixRows.tr);
      return false;
    }
    if (dirty.length > CustomerRuleLogic.maxRowsPerRequest) {
      _notifyError(TTexts.customerRulesTooManyRows
          .trParams({'max': '${CustomerRuleLogic.maxRowsPerRequest}'}));
      return false;
    }

    final locked = priceLocked;
    final inputs = dirty.map((r) => r.toInput(priceLocked: locked)).toList();

    try {
      isSaving.value = true;
      final result = await _repository.saveRules(userId.value, inputs);

      final byId = {for (final rule in result.rules) rule.productId: rule};
      final gone = <RuleRowState>[];
      for (final r in dirty) {
        final fresh = byId[r.productId];
        if (fresh != null) {
          r.reset(fresh);
        } else {
          // Sunucuda kural kalmadı (silindi ya da boş taslaktı).
          rows.remove(r);
          gone.add(r);
        }
      }
      _disposeLater(gone);
      _syncCompanyBlock();
      rows.refresh();

      _notifySuccess(
        TTexts.customerRulesSaved.tr,
        TTexts.customerRulesSavedDetail.trParams({
          'inserted': '${result.inserted}',
          'updated': '${result.updated}',
          'deleted': '${result.deleted}',
        }),
      );
      return true;
    } on CustomerProductRuleWriteException catch (e) {
      _markRejected(e, dirty);
      rows.refresh();
      _notifyError(_describeWriteError(e));
      // Kanal az önce değişmiş olabilir: blok yeniden okununca sütun kilitlenir.
      if (e.isChannelConflict) await _refreshCompanyContext();
      return false;
    } catch (e) {
      _notifyError(e.toString());
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  void _markRejected(CustomerProductRuleWriteException e, List<RuleRowState> sent) {
    if (e.isValidation) {
      e.rowErrors.forEach((index, message) {
        if (index >= 0 && index < sent.length) sent[index].error.value = message;
      });
    } else if (e.isChannelConflict) {
      final blocked = e.blockedProductIds.toSet();
      for (final r in sent) {
        if (blocked.contains(r.productId)) {
          r.error.value = TTexts.customerRulesSpecialPriceLocked.tr;
        }
      }
    }
  }

  String _describeWriteError(CustomerProductRuleWriteException e) {
    if (e.isChannelConflict) {
      return '${TTexts.customerRulesNothingSaved.tr}\n${TTexts.customerRulesSpecialPriceLocked.tr}';
    }
    return '${TTexts.customerRulesNothingSaved.tr}\n${e.message}';
  }

  /// Sunucudaki bloğu (kanal, mod, liste) tazeler; satırlara dokunmaz.
  Future<void> _refreshCompanyContext() async {
    try {
      final blocks = await _repository.getRules(userId.value, erpSource: selectedCode.value);
      final fresh = blocks.firstWhereOrNull((b) => b.erpSourceCode == selectedCode.value);
      if (fresh == null) return;
      final i = companies.indexWhere((c) => c.erpSourceCode == fresh.erpSourceCode);
      if (i >= 0) {
        companies[i] = _withRules(fresh, rows.where((r) => !r.isDraft).map((r) => r.original).toList());
      }
    } catch (_) {
      // Bağlam tazelenemezse kayıt hatası zaten gösterildi.
    }
  }

  /// Seçili şirketin bloğunu satırların kayıtlı hâliyle eşitler (sayılar,
  /// "yalnız seçilenler" uyarısı ve kartın özeti bunu okur).
  void _syncCompanyBlock() {
    final i = companies.indexWhere((c) => c.erpSourceCode == selectedCode.value);
    if (i < 0) return;
    companies[i] = _withRules(
        companies[i], rows.where((r) => !r.isDraft).map((r) => r.original).toList());
  }

  static CustomerProductRuleCompany _withRules(
          CustomerProductRuleCompany c, List<CustomerProductRule> rules) =>
      CustomerProductRuleCompany(
        erpSourceId: c.erpSourceId,
        erpSourceCode: c.erpSourceCode,
        erpSourceName: c.erpSourceName,
        orderChannel: c.orderChannel,
        specialPriceAllowed: c.specialPriceAllowed,
        specialPriceBlockedReason: c.specialPriceBlockedReason,
        catalogMode: c.catalogMode,
        priceCategoryId: c.priceCategoryId,
        priceCategoryCode: c.priceCategoryCode,
        priceCategoryName: c.priceCategoryName,
        priceCurrency: c.priceCurrency,
        priceOrigin: c.priceOrigin,
        ruleCount: rules.length,
        rules: rules,
      );

  // ── Excel ─────────────────────────────────────────────────────────────

  void resetImport() {
    _pickedBytes = null;
    pickedFileName.value = '';
    importPreview.value = null;
    importApplied.value = null;
    importError.value = '';
    importWarning.value = '';
  }

  /// Uygulama tabloyu sunucudan yeniden okur: kaydedilmemiş tablo değişikliği
  /// varken kapalı (kaybolmasın).
  bool get canApplyImport =>
      canWrite &&
      !hasChanges &&
      !isImporting.value &&
      _pickedBytes != null &&
      importPreview.value != null &&
      !importPreview.value!.hasErrors &&
      importPreview.value!.hasChanges &&
      importApplied.value == null;

  Future<void> exportExcel({required bool allProducts}) async {
    final block = company;
    if (block == null || isExporting.value) return;

    try {
      isExporting.value = true;
      final file = await _repository.exportExcel(
        userId.value,
        erpSource: block.erpSourceCode,
        allProducts: allProducts,
        labels: excelLabels(),
      );
      TWebFile.download(Uint8List.fromList(file.bytes), file.fileName, mimeType: TWebFile.xlsxMime);
      _notifySuccess(TTexts.excelDownloaded.tr, file.fileName);
    } catch (e) {
      _notifyError(e.toString());
    } finally {
      isExporting.value = false;
    }
  }

  /// Dosyayı seçtirir ve hemen önizlemesini alır (`dryRun`; hiçbir şey yazılmaz).
  Future<void> pickAndPreview() async {
    if (isImporting.value) return;

    final picked = await TWebFile.pick(accept: '.xlsx');
    if (picked == null) return;

    resetImport();
    _pickedBytes = picked.bytes;
    pickedFileName.value = picked.name;

    try {
      isImporting.value = true;
      final result = await _repository.importExcel(userId.value, picked.bytes, picked.name, dryRun: true);
      importPreview.value = result;
      if (result.erpSource != null &&
          result.erpSource!.toLowerCase() != selectedCode.value.toLowerCase()) {
        // Dosya aynı müşterinin başka bir şirketine ait: uygulanırsa o şirkete yazar.
        importWarning.value = TTexts.customerRulesExcelOtherCompany
            .trParams({'company': result.erpSource!});
      }
    } catch (e) {
      _pickedBytes = null;
      importError.value = e.toString();
    } finally {
      isImporting.value = false;
    }
  }

  /// Önizlenen dosyayı uygular; sonra liste sunucudan yeniden okunur.
  Future<void> applyImport() async {
    final bytes = _pickedBytes;
    if (bytes == null || !canApplyImport) return;

    try {
      isImporting.value = true;
      final result = await _repository.importExcel(userId.value, bytes, pickedFileName.value, dryRun: false);
      if (result.applied) {
        importApplied.value = result;
        _notifySuccess(
          TTexts.customerRulesSaved.tr,
          TTexts.customerRulesSavedDetail.trParams({
            'inserted': '${result.inserted}',
            'updated': '${result.updated}',
            'deleted': '${result.deleted}',
          }),
        );
        await load();
      } else {
        // Önizlemeden sonra bir şey değişmiş (ör. kanal): yeni sonucu göster.
        importPreview.value = result;
      }
    } catch (e) {
      importError.value = e.toString();
    } finally {
      isImporting.value = false;
    }
  }

  /// Excel başlıkları ve görünürlük etiketleri panelin dilinde. Dosyanın
  /// okunması bunlara bağlı değil (gizli anahtar satırı + `_meta`), dil
  /// sonradan değişse de eski dosya çalışır.
  Map<String, String> excelLabels() => {
        'sheet': TTexts.customerRulesExcelSheet.tr,
        'productid': TTexts.excelColProductId.tr,
        'erpsource': TTexts.excelColCompany.tr,
        'sku': TTexts.sku.tr,
        'name': TTexts.name.tr,
        'status': TTexts.excelFieldStatus.tr,
        'base_unit': TTexts.excelFieldBaseUnit.tr,
        'sales_unit_name': TTexts.excelFieldSalesUnitName.tr,
        'list_price': TTexts.customerRulesListPricePerUnit.tr,
        'currency': TTexts.customerRulesCurrency.tr,
        'special_price': TTexts.customerRulesSpecialPricePerUnit.tr,
        'visibility': TTexts.customerRulesVisibility.tr,
        'note': TTexts.customerRulesNote.tr,
        'rule_updated_at': TTexts.excelColUpdatedAt.tr,
        'label.default': TTexts.customerRulesVisibilityDefault.tr,
        'label.hidden': TTexts.customerRulesVisibilityHidden.tr,
        'label.visible': TTexts.customerRulesVisibilityVisible.tr,
      };

  // ── yardımcılar ───────────────────────────────────────────────────────

  static String visibilityLabel(String visibility) {
    switch (visibility) {
      case CatalogVisibility.hidden:
        return TTexts.customerRulesVisibilityHidden.tr;
      case CatalogVisibility.visible:
        return TTexts.customerRulesVisibilityVisible.tr;
      default:
        return TTexts.customerRulesVisibilityDefault.tr;
    }
  }

  static String _nameOf(UserModel user) {
    final name = user.fullName.trim();
    if (name.isNotEmpty) return name;
    return user.email.isNotEmpty ? user.email : user.id;
  }

  void _notifySuccess(String title, String? subTitle) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.success(context: context, title: title, subTitle: subTitle);
  }

  void _notifyWarning(String title) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.warning(context: context, title: title);
  }

  void _notifyError(String message) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.error(
      context: context,
      title: TTexts.ohSnap.tr,
      subTitle: message,
      duration: const Duration(seconds: 8),
    );
  }
}
