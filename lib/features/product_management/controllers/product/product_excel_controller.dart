import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

import '../../../../data/repositories/products/products_repository.dart';
import '../../../../data/repositories/warehouses/warehouse_repository.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../../utils/helpers/web_file_helper.dart';
import '../../../data_management/controllers/category/category_controller.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import '../../../erp_management/models/warehouse_model.dart';
import '../../models/product_import_result_model.dart';

/// Ürünlerin Excel ile toplu düzenlenmesi.
///
/// Yükleme **iki adımlıdır** ve bu bilerek böyle: önce sunucu dosyayı okuyup
/// "ne olacağını" söyler (`dryRun`), kullanıcı gördükten sonra uygular. Binlerce
/// satırı tek tıkla yazmak, yanlış dosyayı seçmenin bedelini çok ağırlaştırırdı.
class ProductExcelController extends GetxController {
  static ProductExcelController get instance => Get.find();

  final ProductRepository _repository = Get.find<ProductRepository>();
  final WarehouseRepository _warehouseRepository =
      Get.find<WarehouseRepository>();

  // ── Dışa aktarım ────────────────────────────────────────────────────────

  final Rx<ProductExportFilter> filter = ProductExportFilter().obs;
  final RxBool isExporting = false.obs;

  /// Son indirilen dosyanın kaç ürünün kaçını taşıdığı (kısmi indirme uyarısı).
  final Rxn<ProductExportFile> lastExport = Rxn<ProductExportFile>();

  /// FAZ 46 — "Склад" süzgecinin seçenekleri: süzgeçte seçili şirketin
  /// (superAdmin) ya da kapsamdaki şirketlerin depoları. **Boşsa süzgeç
  /// gizli** (uç yok / FAZ 46 SQL'i koşulmadı / depo verisi yok).
  final RxList<WarehouseModel> warehouses = <WarehouseModel>[].obs;
  int _warehouseRequest = 0;

  // ── İçe aktarım ─────────────────────────────────────────────────────────

  final RxBool isImporting = false.obs;
  final RxString pickedFileName = ''.obs;
  final Rxn<ProductImportResult> preview = Rxn<ProductImportResult>();
  final Rxn<ProductImportResult> applied = Rxn<ProductImportResult>();

  Uint8List? _pickedBytes;

  /// Önizleme yapılmış, hata dışındaki satırlar uygulanabilir durumda mı?
  bool get canApply =>
      !isImporting.value &&
      _pickedBytes != null &&
      preview.value != null &&
      preview.value!.hasChanges &&
      applied.value == null;

  void resetImport() {
    _pickedBytes = null;
    pickedFileName.value = '';
    preview.value = null;
    applied.value = null;
  }

  void setPreset({required bool onlyMissingDescription}) {
    filter.value = ProductExportFilter(
      erpSource: filter.value.erpSource,
      // Depo seçimi şirket gibi bir kapsam: hazır kesit onu sıfırlamaz.
      warehouseGuids: filter.value.warehouseGuids,
      status: 'published',
      missingDescription: onlyMissingDescription,
      pageSize: filter.value.pageSize,
    );
  }

  /// superAdmin'in şirket seçimi; depo listesi o şirketinkine iner.
  void setCompany(String? erpSourceId) {
    filter.value = erpSourceId == null
        ? filter.value.copyWith(clearErpSource: true)
        : filter.value.copyWith(erpSource: erpSourceId);
    loadWarehouses();
  }

  void setWarehouses(Set<String> guids) {
    // Depo listesinin sırasıyla (kararlı gövde).
    final ordered =
        warehouses.map((w) => w.guid).where(guids.contains).toList();
    filter.value = filter.value.copyWith(warehouseGuids: ordered);
  }

  /// Depo seçeneklerini yükler. Hata ya da boş liste süzgeci **sessizce**
  /// gizler; listede olmayan depo seçimde kalmaz (gizli bir süzgeç dosyayı
  /// daraltmasın).
  Future<void> loadWarehouses() async {
    final request = ++_warehouseRequest;

    try {
      final result = await _warehouseRepository.getWarehouses(
        erpSource: filter.value.erpSource,
      );
      if (request != _warehouseRequest) return;
      warehouses.assignAll(result.items);
    } catch (_) {
      if (request != _warehouseRequest) return;
      warehouses.clear();
    }

    final known = warehouses.map((w) => w.guid).toSet();
    final selected = filter.value.warehouseGuids;
    final kept = selected.where(known.contains).toList();
    if (kept.length != selected.length) {
      filter.value = filter.value.copyWith(warehouseGuids: kept);
    }
  }

  // ── Eylemler ────────────────────────────────────────────────────────────

  Future<void> exportFile() async {
    if (isExporting.value) return;

    try {
      isExporting.value = true;
      lastExport.value = null;

      final file = await _repository.exportExcel(
        filter.value,
        labels: _excelLabels(),
        sheetName: TTexts.excelSheetName.tr,
      );

      if (file.totalCount == 0) {
        _notifyWarning(TTexts.excelNothingMatched.tr);
        return;
      }

      TWebFile.download(
        Uint8List.fromList(file.bytes),
        file.fileName,
        mimeType: TWebFile.xlsxMime,
      );

      lastExport.value = file;
      _notifySuccess(TTexts.excelDownloaded.tr, file.fileName);
    } catch (e) {
      _notifyError(e);
    } finally {
      isExporting.value = false;
    }
  }

  /// Dosyayı seçtirir ve hemen önizlemesini alır — iki ayrı düğme, kullanıcıyı
  /// "seçtim, şimdi ne olacak?" diye bekletmekten başka işe yaramazdı.
  Future<void> pickAndPreview() async {
    if (isImporting.value) return;

    final picked = await TWebFile.pick(accept: '.xlsx');
    if (picked == null) return;

    _pickedBytes = picked.bytes;
    pickedFileName.value = picked.name;
    preview.value = null;
    applied.value = null;

    try {
      isImporting.value = true;
      preview.value = await _repository.importExcel(
        picked.bytes,
        picked.name,
        dryRun: true,
      );

      if (preview.value!.totalRows == 0) {
        _notifyWarning(TTexts.excelEmpty.tr);
      }
    } catch (e) {
      resetImport();
      _notifyError(e);
    } finally {
      isImporting.value = false;
    }
  }

  Future<void> applyImport() async {
    final bytes = _pickedBytes;
    if (bytes == null || isImporting.value) return;

    try {
      isImporting.value = true;

      final result = await _repository.importExcel(
        bytes,
        pickedFileName.value,
        dryRun: false,
      );

      applied.value = result;
      _notifySuccess(
        TTexts.excelApplied.trParams({'count': '${result.updatedRows}'}),
        null,
      );
    } catch (e) {
      _notifyError(e);
    } finally {
      isImporting.value = false;
    }
  }

  // Bildirimler bir BuildContext istiyor; panel kapanmış olabilir diye
  // context'in hâlâ var olduğu doğrulanıyor.
  void _notifySuccess(String title, String? subTitle) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.success(
        context: context, title: title, subTitle: subTitle);
  }

  void _notifyWarning(String title) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.warning(context: context, title: title);
  }

  void _notifyError(Object error) {
    final context = Get.context;
    if (context == null) return;
    TNotificationOverlay.error(
      context: context,
      title: TTexts.ohSnap.tr,
      subTitle: error.toString(),
      duration: const Duration(seconds: 8),
    );
  }

  // ── Yardımcılar ─────────────────────────────────────────────────────────

  /// Excel'in içindeki başlıklar ve açılır liste değerleri. Sunucu ayrı bir
  /// çeviri tablosu tutmuyor: panel hangi dildeyse başlıklar o dilde gider.
  /// Dosyanın okunması bunlara bağlı değil — sütunlar gizli teknik anahtar
  /// satırından bulunuyor, yani dil sonradan değişse de eski dosya çalışır.
  Map<String, String> _excelLabels() => {
        'productid': TTexts.excelColProductId.tr,
        'erpsource': TTexts.excelColCompany.tr,
        'sku': TTexts.sku.tr,
        'name': TTexts.name.tr,
        'stockamount': TTexts.stock.tr,
        'price': TTexts.price.tr,
        'imagecount': TTexts.excelColImages.tr,
        'categoryid': TTexts.excelFieldCategory.tr,
        'description': TTexts.excelFieldDescription.tr,
        'shortdescription': TTexts.excelFieldShortDescription.tr,
        'status': TTexts.excelFieldStatus.tr,
        'isactive': TTexts.excelColOnSale.tr,
        'isfeatured': TTexts.excelFieldIsFeatured.tr,
        'isnewarrival': TTexts.excelFieldIsNewArrival.tr,
        'unitsperbox': TTexts.excelFieldUnitsPerBox.tr,
        'weight': TTexts.excelFieldWeight.tr,
        'weightnet': TTexts.excelFieldWeightNet.tr,
        'weightgross': TTexts.excelFieldWeightGross.tr,
        'volume': TTexts.excelFieldVolume.tr,
        // FAZ 36/37 — satış birimi. Anahtarlar API'deki KOLON ADLARIDIR
        // (alt çizgili); `base_unit` 1C'den, kilitli sütun.
        'base_unit': TTexts.excelFieldBaseUnit.tr,
        'sales_unit_name': TTexts.excelFieldSalesUnitName.tr,
        'sales_unit_size': TTexts.excelFieldSalesUnitSize.tr,
        'min_order_qty': TTexts.excelFieldMinOrderQty.tr,
        'order_step': TTexts.excelFieldOrderStep.tr,
        'units_per_pallet': TTexts.excelFieldUnitsPerPallet.tr,
        'updatedat': TTexts.excelColUpdatedAt.tr,
        'label.published': TTexts.published.tr,
        'label.draft': TTexts.draft.tr,
        'label.yes': TTexts.excelValueYes.tr,
        'label.no': TTexts.excelValueNo.tr,
      };

  /// Rapor tablosundaki alan anahtarını okunur ada çevirir.
  String fieldLabel(String key) {
    switch (key) {
      case 'categoryid':
        return TTexts.excelFieldCategory.tr;
      case 'description':
        return TTexts.excelFieldDescription.tr;
      case 'shortdescription':
        return TTexts.excelFieldShortDescription.tr;
      case 'status':
        return TTexts.excelFieldStatus.tr;
      case 'isactive':
        return TTexts.excelFieldIsActive.tr;
      case 'isfeatured':
        return TTexts.excelFieldIsFeatured.tr;
      case 'isnewarrival':
        return TTexts.excelFieldIsNewArrival.tr;
      case 'unitsperbox':
        return TTexts.excelFieldUnitsPerBox.tr;
      case 'weight':
        return TTexts.excelFieldWeight.tr;
      case 'weightnet':
        return TTexts.excelFieldWeightNet.tr;
      case 'weightgross':
        return TTexts.excelFieldWeightGross.tr;
      case 'volume':
        return TTexts.excelFieldVolume.tr;
      case 'sales_unit_name':
        return TTexts.excelFieldSalesUnitName.tr;
      case 'sales_unit_size':
        return TTexts.excelFieldSalesUnitSize.tr;
      case 'min_order_qty':
        return TTexts.excelFieldMinOrderQty.tr;
      case 'order_step':
        return TTexts.excelFieldOrderStep.tr;
      case 'units_per_pallet':
        return TTexts.excelFieldUnitsPerPallet.tr;
      default:
        return key;
    }
  }

  /// Süzgeç açılır listesi için kapsamdaki kategoriler.
  List<dynamic> get categories {
    if (!Get.isRegistered<CategoryController>()) return const [];
    return CategoryController.instance.allItems;
  }

  /// superAdmin şirket seçebilir; tek şirketli admin için kapsam zaten sunucuda.
  bool get canPickCompany =>
      Get.isRegistered<AppScopeController>() &&
      AppScopeController.instance.isSuperAdmin;
}
