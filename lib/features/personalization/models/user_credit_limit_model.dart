/// Faz 28 — müşterinin **tek bir şirketteki** kredi durumu.
///
/// Birleşik `CustomerCompanySettings` kartının kredi bölümünü besler; kapsam
/// dışı şirket API'den **hiç gelmez** (limit ticari bilgidir, sızmaz).
///
/// 🔴 **Satır yoksa (`hasRow == false`) o şirkette kredi YOKTUR.** Eski
/// paneldeki "limit 0 = sınırsız" kuralı kalktı; sınırsızın kendi bayrağı var
/// (`isUnlimited`).
class UserCreditLimit {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  /// Bu şirkette kredi tanımlı mı. False ise aşağıdaki sayılar anlamsızdır.
  final bool hasRow;

  final bool canBypassPayment;
  final double creditLimit;
  final double usedCredit;
  final bool isUnlimited;

  /// Kalan kredi. Satır yoksa ya da sınırsızsa null.
  final double? availableCredit;

  /// Limitin para birimi = müşterinin bu şirketteki fiyat listesinin birimi.
  /// Dönüşüm yoktur; Stark'ın USD listesindeki müşterinin limiti USD'dir.
  final String? currency;

  /// Para biriminin okunduğu fiyat listesinin kodu (bilgi amaçlı).
  final String? priceCategoryCode;

  final String? updatedBy;
  final DateTime? updatedAt;

  UserCreditLimit({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.hasRow = false,
    this.canBypassPayment = false,
    this.creditLimit = 0,
    this.usedCredit = 0,
    this.isUnlimited = false,
    this.availableCredit,
    this.currency,
    this.priceCategoryCode,
    this.updatedBy,
    this.updatedAt,
  });

  /// Bu şirkette kredili alışveriş gerçekten açık mı: satır var **ve** bypass
  /// açık. İkisi ayrılmaz — bypass kapalıyken limit hiç devreye girmez.
  bool get creditActive => hasRow && canBypassPayment;

  String get displayName => erpSourceName.isNotEmpty ? erpSourceName : erpSourceCode;

  factory UserCreditLimit.fromJson(Map<String, dynamic> json) {
    T? pick<T>(String pascal, String camel) => (json[pascal] ?? json[camel]) as T?;

    double toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    double? toDoubleOrNull(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    String? text(String pascal, String camel) {
      final value = json[pascal] ?? json[camel];
      if (value == null) return null;
      final result = value.toString();
      return result.isEmpty ? null : result;
    }

    return UserCreditLimit(
      erpSourceId: (json['ErpSourceId'] ?? json['erpSourceId'] ?? '').toString(),
      erpSourceCode: (json['ErpSourceCode'] ?? json['erpSourceCode'] ?? '').toString(),
      erpSourceName: (json['ErpSourceName'] ?? json['erpSourceName'] ?? '').toString(),
      hasRow: pick<bool>('HasRow', 'hasRow') ?? false,
      canBypassPayment: pick<bool>('CanBypassPayment', 'canBypassPayment') ?? false,
      creditLimit: toDouble(json['CreditLimit'] ?? json['creditLimit']),
      usedCredit: toDouble(json['UsedCredit'] ?? json['usedCredit']),
      isUnlimited: pick<bool>('IsUnlimited', 'isUnlimited') ?? false,
      availableCredit: toDoubleOrNull(json['AvailableCredit'] ?? json['availableCredit']),
      currency: text('Currency', 'currency'),
      priceCategoryCode: text('PriceCategoryCode', 'priceCategoryCode'),
      updatedBy: text('UpdatedBy', 'updatedBy'),
      updatedAt: DateTime.tryParse((json['UpdatedAt'] ?? json['updatedAt'] ?? '').toString()),
    );
  }
}

/// `PUT /api/users/{userId}/credit-limits` gövdesindeki tek satır.
///
/// `remove: true` gönderilirse o şirketin satırı **silinir** → müşterinin o
/// şirkette kredisi kalmaz (kullanılan kredi sayacı da sıfırlanır).
class UserCreditLimitItem {
  final String erpSourceId;
  final bool remove;
  final bool canBypassPayment;
  final double creditLimit;
  final bool isUnlimited;

  /// Yalnız **elle düzeltme** için gönderilir. Boş bırakılırsa mevcut sayaç
  /// korunur — sipariş akışı onu kendisi yönetiyor.
  final double? usedCredit;

  UserCreditLimitItem({
    required this.erpSourceId,
    this.remove = false,
    this.canBypassPayment = false,
    this.creditLimit = 0,
    this.isUnlimited = false,
    this.usedCredit,
  });

  Map<String, dynamic> toJson() => {
        'erpSourceId': erpSourceId,
        'remove': remove,
        'canBypassPayment': canBypassPayment,
        'creditLimit': creditLimit,
        'isUnlimited': isUnlimited,
        if (usedCredit != null) 'usedCredit': usedCredit,
      };
}
