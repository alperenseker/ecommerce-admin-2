import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

import '../../../../data/repositories/products/products_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import '../../models/sales_unit_model.dart';
import 'sales_unit_service.dart';

/// Öneri satırının ekrandaki, **düzenlenebilir** hâli. Önerilen ad ve
/// miktar alanlara yazılı gelir; admin düzeltebilir. Minimum / adım / palet
/// üstteki "seçilenlere uygula" alanlarından gelir.
class SalesUnitSuggestionRow {
  SalesUnitSuggestionRow(this.suggestion)
      : name = TextEditingController(text: suggestion.suggestedName),
        size = TextEditingController(
            text: SalesUnitRules.editText(suggestion.suggestedSize));

  final SalesUnitSuggestion suggestion;
  final TextEditingController name;
  final TextEditingController size;

  /// K35.1 — hiçbir satır önceden İŞARETLİ GELMEZ; admin seçer.
  final RxBool selected = false.obs;
  final RxnInt minOrderQty = RxnInt();
  final RxnInt orderStep = RxnInt();
  final RxnInt unitsPerPallet = RxnInt();

  /// Son doğrulama hatası (istemci ya da sunucu); temizse `null`.
  final RxnString error = RxnString();

  String get productId => suggestion.productId;

  /// Satırın alanları geçerli mi; değilse hata metni.
  String? validate() {
    final n = name.text.trim();
    if (n.isEmpty) return TTexts.salesUnitNameRequired.tr;
    final nameError = SalesUnitService.nameError(n);
    if (nameError != null) return nameError;
    if (size.text.trim().isEmpty) return TTexts.salesUnitSizeInvalid.tr;
    return SalesUnitService.sizeError(size.text);
  }

  /// Gönderilecek satır — [validate]'ten sonra çağrılır.
  SalesUnitRow toRow() => SalesUnitRow(
        productId: productId,
        salesUnitName: name.text.trim(),
        salesUnitSize: SalesUnitRules.parseSize(size.text),
        minOrderQty: minOrderQty.value,
        orderStep: orderStep.value,
        unitsPerPallet: unitsPerPallet.value,
      );

  void dispose() {
    name.dispose();
    size.dispose();
  }
}

/// FAZ 37 — **addan satış birimi önerileri** (K35.1).
///
/// Sunucu satış birimi OLMAYAN ürünlerin adından öneri çıkarır
/// (`(30A+3B)` → "Комплект 33 кг", `25 кг` → "Упаковка 25 кг") ve hiçbir
/// şey yazmaz. Burada admin satırları işaretler, değerleri düzeltir,
/// seçilenlere minimum / adım / palet verir ve **onaylarsa** yazılır.
/// Yazılan ürünün artık satış birimi olduğu için sunucu onu bir daha
/// önermez; listeden de hemen düşer.
class SalesUnitSuggestionsController extends GetxController {
  static SalesUnitSuggestionsController get instance => Get.find();

  final ProductRepository _repository = Get.find<ProductRepository>();

  final RxList<SalesUnitSuggestionRow> rows = <SalesUnitSuggestionRow>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;

  /// Sunucunun özeti ("65 öneri. Önerilmeyen: …").
  final RxString serverMessage = ''.obs;
  final RxString loadError = ''.obs;

  // ── Süzgeçler ───────────────────────────────────────────────────────────
  final searchController = TextEditingController();
  final RxString query = ''.obs;

  /// `set` | `weight` | `null` (hepsi).
  final RxnString kindFilter = RxnString();
  final RxnDouble sizeFilter = RxnDouble();

  // ── "Seçilenlere uygula" alanları ───────────────────────────────────────
  final ruleMin = TextEditingController();
  final ruleStep = TextEditingController();
  final rulePallet = TextEditingController();

  /// Tabloda aynı anda çizilen satır: her satırda iki metin alanı var,
  /// yüzlerce öneride sayfa ağırlaşmasın.
  static const int pageStep = 50;
  final RxInt displayedCount = pageStep.obs;

  Worker? _scopeWorker;

  @override
  void onInit() {
    super.onInit();
    load();

    // superAdmin şirket değiştirince öneriler o şirketinkiler olmalı.
    _scopeWorker = ever<String?>(
      AppScopeController.instance.selectedSourceId,
      (_) => load(),
    );
  }

  @override
  void onClose() {
    _scopeWorker?.dispose();
    for (final row in rows) {
      row.dispose();
    }
    for (final c in [searchController, ruleMin, ruleStep, rulePallet]) {
      c.dispose();
    }
    super.onClose();
  }

  Future<void> load() async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;
      loadError.value = '';

      final result = await _repository.fetchSalesUnitSuggestions(
        erpSource: AppScopeController.instance.filterSourceId,
      );

      _disposeLater(rows.toList());
      rows.assignAll(result.items.map(SalesUnitSuggestionRow.new));
      serverMessage.value = result.message;
      displayedCount.value = pageStep;

      // Önceki listenin süzgeci yeni listede anlamsız olabilir.
      if (sizeFilter.value != null &&
          !rows.any((r) => r.suggestion.suggestedSize == sizeFilter.value)) {
        sizeFilter.value = null;
      }
    } catch (e) {
      loadError.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  // ── Süzme ve seçim ──────────────────────────────────────────────────────

  bool _matches(SalesUnitSuggestionRow row) {
    final s = row.suggestion;
    final q = query.value.trim().toLowerCase();
    if (q.isNotEmpty &&
        !s.name.toLowerCase().contains(q) &&
        !s.matchedText.toLowerCase().contains(q)) {
      return false;
    }
    if (kindFilter.value != null && s.kind != kindFilter.value) return false;
    if (sizeFilter.value != null && s.suggestedSize != sizeFilter.value) {
      return false;
    }
    return true;
  }

  List<SalesUnitSuggestionRow> get filteredRows => rows.where(_matches).toList();

  List<SalesUnitSuggestionRow> get selectedRows =>
      rows.where((r) => r.selected.value).toList();

  /// Miktar süzgeci: önerilen miktarlar ve kaç üründe (küçükten büyüğe).
  List<MapEntry<double, int>> get sizeCounts {
    final counts = <double, int>{};
    for (final row in rows) {
      final size = row.suggestion.suggestedSize;
      counts[size] = (counts[size] ?? 0) + 1;
    }
    return counts.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  }

  void setQuery(String value) {
    query.value = value;
    displayedCount.value = pageStep;
  }

  void setKind(String? kind) {
    kindFilter.value = kind;
    displayedCount.value = pageStep;
  }

  void setSize(double? size) {
    sizeFilter.value = size;
    displayedCount.value = pageStep;
  }

  void loadMore() => displayedCount.value += pageStep;

  /// Süzgeçten geçen satırların hepsini işaretler / kaldırır — yalnız
  /// çizilenleri değil (ör. "33 kg'lıkların hepsi").
  void selectFiltered(bool value) {
    for (final row in filteredRows) {
      row.selected.value = value;
    }
  }

  void clearSelection() {
    for (final row in rows) {
      row.selected.value = false;
    }
  }

  /// Üstteki minimum / adım / palet değerlerini **seçili** satırlara yazar.
  /// Yalnız doldurulan alanlar uygulanır. Henüz HİÇBİR ŞEY kaydedilmez —
  /// kayıt "Seçilenleri uygula"da, onayla.
  /// Sorun varsa kullanıcıya gösterilecek metni döner.
  String? applyRulesToSelected() {
    final min = SalesUnitRules.parseCount(ruleMin.text);
    final step = SalesUnitRules.parseCount(ruleStep.text);
    final pallet = SalesUnitRules.parseCount(rulePallet.text);

    if ([min, step, pallet].contains(-1)) return TTexts.salesUnitCountInvalid.tr;
    if (min == null && step == null && pallet == null) {
      return TTexts.salesUnitBulkNothing.tr;
    }

    final selected = selectedRows;
    if (selected.isEmpty) return TTexts.salesUnitSuggestionsSelectFirst.tr;

    for (final row in selected) {
      if (min != null) row.minOrderQty.value = min;
      if (step != null) row.orderStep.value = step;
      if (pallet != null) row.unitsPerPallet.value = pallet;
    }
    return null;
  }

  void clearRowRules(SalesUnitSuggestionRow row) {
    row.minOrderQty.value = null;
    row.orderStep.value = null;
    row.unitsPerPallet.value = null;
  }

  /// Seçili satırları yazar. **Onay ekranda sorulur** (K35.1); bu metot
  /// yalnız onaydan sonra çağrılır.
  Future<void> applySelected() async {
    final selected = selectedRows;
    if (selected.isEmpty || isSaving.value || !SalesUnitService.canWrite) return;

    // İstemci doğrulaması — sunucu yine doğrular, ama hatalı satırı
    // göndermeden önce göstermek daha anlaşılır.
    var invalid = 0;
    for (final row in selected) {
      row.error.value = row.validate();
      if (row.error.value != null) invalid++;
    }
    if (invalid > 0) {
      _notifyError(TTexts.salesUnitSuggestionsInvalidRows
          .trParams({'count': '$invalid'}));
      return;
    }

    final payload = selected.map((r) => r.toRow()).toList();

    try {
      isSaving.value = true;

      final written = await SalesUnitService.save(payload);
      final ids = written.map((w) => w.productId).toSet();

      // Uygulananlar listeden düşer (sunucu da artık önermez).
      final applied = rows.where((r) => ids.contains(r.productId)).toList();
      rows.removeWhere((r) => ids.contains(r.productId));
      _disposeLater(applied);

      _notifySuccess(TTexts.salesUnitSaved.trParams({'count': '${written.length}'}));
    } on SalesUnitWriteException catch (e) {
      // Satır hatalarını satırlara iliştir (sunucu sıra ve kimlik veriyor).
      for (final issue in e.issues) {
        final row = selected.firstWhereOrNull((r) => r.productId == issue.productId) ??
            (issue.index >= 0 && issue.index < selected.length
                ? selected[issue.index]
                : null);
        row?.error.value = issue.message;
      }
      _notifyError(SalesUnitService.describeError(e));
    } finally {
      isSaving.value = false;
    }
  }

  /// Satırın metin alanları o karede hâlâ çizili olabilir; denetleyicileri
  /// kare bittikten sonra bırak.
  void _disposeLater(List<SalesUnitSuggestionRow> list) {
    if (list.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in list) {
        row.dispose();
      }
    });
  }

  void _notifySuccess(String title) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.success(context: context, title: title);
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
