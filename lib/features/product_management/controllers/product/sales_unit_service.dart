import 'package:get/get.dart';

import '../../../../data/repositories/products/products_repository.dart';
import '../../../../utils/constants/enums.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../personalization/controllers/user_controller.dart';
import '../../../role_management/controllers/role/role_controller.dart';
import '../../models/sales_unit_model.dart';
import 'product_controller.dart';

/// FAZ 37 — satış birimi yazmanın paneldeki **tek yolu**.
///
/// Ürün formu, ürün listesindeki toplu düzenleme ve öneriler ekranı aynı
/// yoldan yazar: `PUT /api/products/sales-units` → başarılıysa açık ürün
/// listesindeki satırlar güncellenir (liste yeniden yüklenmeden).
class SalesUnitService {
  SalesUnitService._();

  /// Satış birimi yazılabilir mi — **K33.2 kilidi** buna bakar.
  ///
  /// Uç `admin`/`superAdmin` rolüne açık; panelde ürün yazma işlemleri
  /// ayrıca `updateProducts` iznine bağlı. İkisinden biri yoksa kontroller
  /// kilitlenir ve sebebi yazılır, **gizlenmez**. Kilit arayüz kolaylığıdır:
  /// gerçek kapı ucun rol niteliği ve sunucudaki kapsam (Faz 20).
  static bool get canWrite {
    final role = UserController.instance.user.value.role;
    if (role != AppRole.admin && role != AppRole.superAdmin) return false;
    return RoleController.instance.checkUserPermission(Permission.updateProducts);
  }

  /// Satırları yazar. Hata olursa [SalesUnitWriteException] — **hiçbir
  /// satır yazılmamıştır** (uç hep ya hiç).
  static Future<List<SalesUnitRow>> save(List<SalesUnitRow> rows) async {
    final written = await Get.find<ProductRepository>().updateSalesUnits(rows);
    _patchProductList(written);
    return written;
  }

  /// Reddedilen yazmanın kullanıcıya gösterilecek metni. Doğrulama
  /// hatalarında satır mesajları (sunucunun kendi cümleleri) eklenir.
  static String describeError(SalesUnitWriteException e) {
    if (e.issues.isEmpty) return e.message;
    final lines = e.issues.take(5).map((i) => '• ${i.message}');
    final more = e.issues.length > 5 ? '\n… +${e.issues.length - 5}' : '';
    return '${TTexts.salesUnitNothingWritten.tr}\n${lines.join('\n')}$more';
  }

  // ── Alan doğrulama (form, toplu düzenleme ve öneriler aynı metni kullanır).
  // Sınırlar sunucudakiyle aynı (SalesUnitRules); sunucu yine de doğrular.

  /// Ad sınırı. Boşluk kontrolü çağıranın (formda zorunluluk bağlama göre).
  static String? nameError(String name) =>
      name.trim().length > SalesUnitRules.maxNameLength
          ? TTexts.salesUnitNameTooLong
              .trParams({'max': '${SalesUnitRules.maxNameLength}'})
          : null;

  /// Miktar metni geçerli mi (boş metin geçerli sayılır).
  static String? sizeError(String text) {
    switch (SalesUnitRules.checkSize(text)) {
      case null:
        return null;
      case 'positive':
        return TTexts.salesUnitSizePositive.tr;
      case 'max':
        return TTexts.salesUnitSizeMax.tr;
      case 'decimals':
        return TTexts.salesUnitSizeDecimals
            .trParams({'max': '${SalesUnitRules.maxSizeDecimals}'});
      default:
        return TTexts.salesUnitSizeInvalid.tr;
    }
  }

  /// Minimum / adım / palet: boş ya da 1 ve üstü tam sayı.
  static String? countError(String text) =>
      SalesUnitRules.parseCount(text) == -1
          ? TTexts.salesUnitCountInvalid.tr
          : null;

  /// Kısa kural özeti: "мин. 24 · шаг 24 · паллета 24" (boş olanlar yazılmaz).
  static String rulesSummary({int? minOrderQty, int? orderStep, int? unitsPerPallet}) {
    return [
      if (minOrderQty != null) TTexts.salesUnitRuleMin.trParams({'n': '$minOrderQty'}),
      if (orderStep != null) TTexts.salesUnitRuleStep.trParams({'n': '$orderStep'}),
      if (unitsPerPallet != null)
        TTexts.salesUnitRulePallet.trParams({'n': '$unitsPerPallet'}),
    ].join(' · ');
  }

  /// Önizleme satırları. İlki faz metnindeki biçim:
  /// `1 Комплект 33 кг = 33 кг · 27 093 ₸ (821 ₸/кг) · паллета 24 = 792 кг`;
  /// sonra geçerli adetler ve (biliniyorsa) stok. Hesap sunucudakinin
  /// aynısı (fiyat yuvarlanmaz, stok aşağı) — yalnız gösterim içindir.
  static List<String> previewLines({
    required String name,
    required double size,
    required String unit,
    double? basePrice,
    int? minOrderQty,
    int? orderStep,
    int? unitsPerPallet,
    double? stockBaseQty,
  }) {
    final qty = SalesUnitRules.formatQty;
    final label = name.trim().isEmpty ? '…' : name.trim();

    final first = <String>['1 $label = ${qty(size)} $unit'];
    if (basePrice != null && basePrice > 0) {
      first.add('${SalesUnitRules.formatMoney(basePrice * size)} '
          '(${SalesUnitRules.formatMoney(basePrice)}/$unit)');
    } else {
      first.add(TTexts.salesUnitPreviewNoPrice.tr);
    }
    if (unitsPerPallet != null && unitsPerPallet > 0) {
      first.add(TTexts.salesUnitPreviewPallet.trParams({
        'count': '$unitsPerPallet',
        'qty': qty(unitsPerPallet * size),
        'unit': unit,
      }));
    }

    final valid = SalesUnitRules.validQuantities(minOrderQty, orderStep);
    final lines = <String>[
      first.join(' · '),
      TTexts.salesUnitPreviewQuantities.trParams({
        'list': valid.join(', '),
        'kg': valid.map((v) => qty(v * size)).join(', '),
        'unit': unit,
      }),
    ];

    if (stockBaseQty != null) {
      lines.add(TTexts.salesUnitPreviewStock.trParams({
        'qty': qty(stockBaseQty),
        'unit': unit,
        'count': '${SalesUnitRules.unitsInStock(stockBaseQty, size)}',
      }));
    }

    return lines;
  }

  /// Açık ürün listesindeki satırları sunucunun yazdığı değerlerle günceller.
  /// Liste ve süzgeç aynı nesneleri tutuyor; tek bir `refresh` yeter.
  static void _patchProductList(List<SalesUnitRow> rows) {
    if (rows.isEmpty || !Get.isRegistered<ProductController>()) return;

    final controller = ProductController.instance;
    final byId = {for (final p in controller.allItems) p.id: p};

    for (final row in rows) {
      byId[row.productId]?.applySalesUnit(row);
    }

    controller.allItems.refresh();
    controller.filteredItems.refresh();
  }
}
