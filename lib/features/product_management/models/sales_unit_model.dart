/// FAZ 37 — satış birimi (ambalaj) ve sipariş kuralları, panel tarafı.
///
/// Alanların sahibi **PANELDİR** (Faz 36): `sales_unit_name`,
/// `sales_unit_size`, `min_order_qty`, `order_step`, `units_per_pallet`.
/// Gece senkronu bunlara dokunmaz; 1C'den gelen `base_unit` ve
/// `stock_base_qty` panelden yazılamaz.
///
/// Yazma **tek uçtan**: `PUT /api/products/sales-units` (dizi, hep ya hiç).
/// Ürün PUT'u bu alanları taşımaz — gönderilirse API 400 döner.
///
/// Addan öneri (K35.1) **yazmaz**: `GET /api/products/sales-unit-suggestions`
/// yalnız listeler, admin seçip onaylarsa yukarıdaki uçla yazılır.
library;

import '../../../utils/constants/currency.dart';

/// `PUT /api/products/sales-units` satırı — ürünün beş panel alanı
/// **birlikte** yazılır. [salesUnitSize] `null` ise beşi de temizlenir
/// (ürün bugünkü hâline döner), diğer alanlar yok sayılır.
class SalesUnitRow {
  SalesUnitRow({
    required this.productId,
    this.salesUnitName,
    this.salesUnitSize,
    this.minOrderQty,
    this.orderStep,
    this.unitsPerPallet,
  });

  /// Satış birimini kaldıran satır.
  factory SalesUnitRow.clear(String productId) =>
      SalesUnitRow(productId: productId);

  final String productId;
  final String? salesUnitName;

  /// 1 satış birimi = kaç taban birim (33). `null` = satış birimi yok.
  final double? salesUnitSize;

  /// `null` = 1 (kural yok).
  final int? minOrderQty;

  /// `null` = 1 (kural yok).
  final int? orderStep;

  /// Yalnız bilgi ("1 palet = 24"); sipariş kuralı değildir.
  final int? unitsPerPallet;

  bool get isClear => salesUnitSize == null;

  /// Anahtarlar API modelinin özellik adları (`SalesUnitUpdateRow`).
  /// `null` alanlar da gönderilir: uç satırı **bütün** yazar, eksik alan
  /// "değiştirme" değil "boşalt" demektir.
  Map<String, dynamic> toJson() => {
        'ProductId': productId,
        'SalesUnitName': salesUnitName,
        'SalesUnitSize': salesUnitSize,
        'MinOrderQty': minOrderQty,
        'OrderStep': orderStep,
        'UnitsPerPallet': unitsPerPallet,
      };

  /// Yanıttaki satır (miktar sadeleşmiş: `33`, `29.7`). API null alanları
  /// hiç yazmıyor (`WhenWritingNull`) — eksik anahtar `null` demektir.
  factory SalesUnitRow.fromJson(Map<String, dynamic> json) => SalesUnitRow(
        productId: (json['ProductId'] ?? '').toString(),
        salesUnitName: json['SalesUnitName']?.toString(),
        salesUnitSize: (json['SalesUnitSize'] as num?)?.toDouble(),
        minOrderQty: (json['MinOrderQty'] as num?)?.toInt(),
        orderStep: (json['OrderStep'] as num?)?.toInt(),
        unitsPerPallet: (json['UnitsPerPallet'] as num?)?.toInt(),
      );

  /// Ürünün kayıtlı değerleriyle aynı mı (gereksiz yazmayı önlemek için).
  bool sameAs(SalesUnitRow other) =>
      productId == other.productId &&
      (salesUnitName ?? '') == (other.salesUnitName ?? '') &&
      salesUnitSize == other.salesUnitSize &&
      minOrderQty == other.minOrderQty &&
      orderStep == other.orderStep &&
      unitsPerPallet == other.unitsPerPallet;
}

/// `400 validation_failed` yanıtındaki satır hatası (`ErrorDetails`).
class SalesUnitIssue {
  SalesUnitIssue({required this.index, this.productId, required this.message});

  /// Gönderilen dizideki sıra (0'dan).
  final int index;
  final String? productId;
  final String message;

  factory SalesUnitIssue.fromJson(Map<String, dynamic> json) => SalesUnitIssue(
        index: (json['Index'] as num?)?.toInt() ?? -1,
        productId: json['ProductId']?.toString(),
        message: (json['Message'] ?? '').toString(),
      );
}

/// Satış birimi yazması reddedildi. **Hiçbir satır yazılmadı** (uç hep ya
/// hiç çalışıyor). [issues] doğrulama hatalarında dolu.
class SalesUnitWriteException implements Exception {
  SalesUnitWriteException(this.message, {this.issues = const []});

  final String message;
  final List<SalesUnitIssue> issues;

  @override
  String toString() => message;
}

/// `GET /api/products/sales-unit-suggestions` satırı — addan çıkarılan öneri.
class SalesUnitSuggestion {
  SalesUnitSuggestion({
    required this.productId,
    required this.name,
    this.erpSource,
    this.baseUnit,
    required this.isActive,
    required this.kind,
    required this.suggestedSize,
    required this.suggestedName,
    required this.matchedText,
  });

  final String productId;
  final String name;
  final String? erpSource;
  final String? baseUnit;
  final bool isActive;

  /// `set` (A+B bileşenli, "(30A+3B)") ya da `weight` (adda ağırlık, "25 кг").
  final String kind;
  final double suggestedSize;
  final String suggestedName;

  /// Addaki eşleşen parça: `(30A+3B)`, `25 кг`.
  final String matchedText;

  bool get isSet => kind == 'set';

  factory SalesUnitSuggestion.fromJson(Map<String, dynamic> json) =>
      SalesUnitSuggestion(
        productId: (json['ProductId'] ?? '').toString(),
        name: (json['Name'] ?? '').toString(),
        erpSource: json['ErpSource']?.toString(),
        baseUnit: json['BaseUnit']?.toString(),
        isActive: json['IsActive'] == true,
        kind: (json['Kind'] ?? '').toString(),
        suggestedSize: (json['SuggestedSize'] as num?)?.toDouble() ?? 0,
        suggestedName: (json['SuggestedName'] ?? '').toString(),
        matchedText: (json['MatchedText'] ?? '').toString(),
      );
}

/// Öneri listesi + sunucunun özeti ("65 öneri. Önerilmeyen: 12 üründe 1C
/// birimi henüz bilinmiyor …").
class SalesUnitSuggestionResult {
  SalesUnitSuggestionResult({required this.items, required this.message});

  final List<SalesUnitSuggestion> items;
  final String message;
}

/// Satış birimi kurallarının panel tarafındaki **aynası** — yalnız form
/// doğrulaması, önizleme ve listede görüntü içindir.
///
/// Asıl kural sunucuda (`ecommerce-api/Services/SalesUnitRules.cs`): sunucu
/// her yazmayı yeniden doğrular ve tek satır bile hatalıysa hiçbirini
/// yazmaz. Buradaki sınırlar oradakiyle aynı tutulmalı.
class SalesUnitRules {
  SalesUnitRules._();

  static const int maxNameLength = 100;
  static const double maxSize = 1000000;

  /// Miktar en fazla 3 ondalık: 1C'ye giden `adet × miktar` 3 ondalıkta
  /// tutuluyor (Faz 36).
  static const int maxSizeDecimals = 3;

  /// Tek istekte yazılabilecek en fazla satır (API sınırı).
  static const int maxRowsPerRequest = 5000;

  static final RegExp _sizePattern = RegExp(r'^\d+(\.\d+)?$');

  /// "33", "29,7", "4.95" → sayı; boş → `null`; geçersiz → `NaN`.
  static double? parseSize(String text) {
    final normalized = text.trim().replaceAll(' ', '').replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    if (!_sizePattern.hasMatch(normalized)) return double.nan;
    return double.tryParse(normalized) ?? double.nan;
  }

  /// Ondalık basamak sayısı (sondaki sıfırlar atılmış hâliyle).
  static int _decimals(String text) {
    final normalized = text.trim().replaceAll(' ', '').replaceAll(',', '.');
    final dot = normalized.indexOf('.');
    if (dot < 0) return 0;
    return normalized.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '').length;
  }

  /// Miktar alanı geçerli mi? Geçerliyse `null`, değilse hata türü
  /// (`invalid`, `positive`, `max`, `decimals`). Boş metin `null` döner —
  /// "zorunlu mu" sorusu çağıranın.
  static String? checkSize(String text) {
    final value = parseSize(text);
    if (value == null) return null;
    if (value.isNaN) return 'invalid';
    if (value <= 0) return 'positive';
    if (value > maxSize) return 'max';
    if (_decimals(text) > maxSizeDecimals) return 'decimals';
    return null;
  }

  /// "24" → 24; boş → `null`; geçersiz ya da 1'den küçük → `-1`.
  static int? parseCount(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final value = int.tryParse(trimmed);
    if (value == null || value < 1) return -1;
    return value;
  }

  /// Taban stoğun kaç TAM ambalaja yettiği (`floor(stok / miktar + 1e-9)`).
  static int unitsInStock(double baseStock, double size) {
    if (size <= 0 || baseStock <= 0) return 0;
    return (baseStock / size + 1e-9).floor();
  }

  /// Geçerli adetler: `min, min+adım, min+2·adım`.
  static List<int> validQuantities(int? min, int? step, {int count = 3}) {
    final m = (min ?? 0) > 0 ? min! : 1;
    final s = (step ?? 0) > 0 ? step! : 1;
    return List.generate(count, (i) => m + i * s);
  }

  /// Miktar yazımı: en fazla 3 ondalık, sondaki sıfırlar yok, Rusça ayraçlar
  /// (`712,8`, `1 188`, `33`). Para için [AppCurrency] kullanılır.
  static String formatQty(double value) {
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(maxSizeDecimals);
    var parts = fixed.split('.');
    var intPart = parts[0];
    var fracPart = parts.length > 1 ? parts[1].replaceFirst(RegExp(r'0+$'), '') : '';

    final buffer = StringBuffer();
    final remainder = intPart.length % 3;
    for (var i = 0; i < intPart.length; i++) {
      if (i != 0 && (i - remainder) % 3 == 0) buffer.write(' ');
      buffer.write(intPart[i]);
    }
    if (fracPart.isNotEmpty) buffer.write(',$fracPart');
    return negative ? '-$buffer' : buffer.toString();
  }

  /// Düzenleme alanına yazılacak hâl: binlik ayraçsız, virgüllü (`29,7`).
  static String editText(double value) =>
      formatQty(value).replaceAll(' ', '');

  /// Para — tam sayıysa kuruşsuz (`27 093 ₸`), değilse iki ondalık.
  static String formatMoney(double value) {
    final rounded = (value * 100).round() / 100;
    return rounded == rounded.truncateToDouble()
        ? AppCurrency.formatInt(rounded)
        : AppCurrency.format(rounded);
  }
}
