/// Müşterinin **tek bir şirketteki** ayarları.
///
/// `UserCreditLimit`'in kardeşi: her satır bir şirket, kapsam dışı şirket
/// API'den **hiç gelmez** (başka şirketin müşteriye tanıdığı hak ticari
/// bilgidir, sızmaz).
///
/// 🔴 **Satır yoksa (`hasRow == false`) o şirkette yetki YOKTUR:** stoksuz
/// sipariş kapalı, indirim 0, minimum tutar yok. "0 = sınırsız" gibi ters
/// anlamlar yok, ek bayrak yok.
class UserCompanySetting {
  final String erpSourceId;
  final String erpSourceCode;
  final String erpSourceName;

  /// Bu şirkette ayar satırı var mı.
  final bool hasRow;

  /// Müşteri bu şirketin stoğu yetmeyen ürününü sipariş edebilir mi.
  final bool canOrderWithoutStock;

  /// Müşteriye özel ek indirim (%).
  ///
  /// ⚠️ **Panelde alanı YOK** (kullanıcı kararı): hiçbir fiyat hesabına
  /// girmiyor. Model alanı taşıyor ki kaydederken var olan değer korunsun —
  /// aksi hâlde her kayıt onu sessizce 0'a çekerdi.
  final double customDiscountRate;

  /// Bu şirketteki çocuk siparişin en az tutması gereken **alt toplam**
  /// (kargo/indirim hariç). `null` = minimum yok.
  final double? minimumOrderAmount;

  final String? updatedBy;
  final DateTime? updatedAt;

  UserCompanySetting({
    required this.erpSourceId,
    this.erpSourceCode = '',
    this.erpSourceName = '',
    this.hasRow = false,
    this.canOrderWithoutStock = false,
    this.customDiscountRate = 0,
    this.minimumOrderAmount,
    this.updatedBy,
    this.updatedAt,
  });

  String get displayName => erpSourceName.isNotEmpty ? erpSourceName : erpSourceCode;

  /// Bu şirkette gerçekten özel bir ayar var mı — kart "tanımsız" ile
  /// "tanımlı ama kapalı"yı ayırt edebilsin diye.
  bool get hasAnyRule =>
      hasRow && (canOrderWithoutStock || minimumOrderAmount != null);

  factory UserCompanySetting.fromJson(Map<String, dynamic> json) {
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

    return UserCompanySetting(
      erpSourceId: (json['ErpSourceId'] ?? json['erpSourceId'] ?? '').toString(),
      erpSourceCode: (json['ErpSourceCode'] ?? json['erpSourceCode'] ?? '').toString(),
      erpSourceName: (json['ErpSourceName'] ?? json['erpSourceName'] ?? '').toString(),
      hasRow: pick<bool>('HasRow', 'hasRow') ?? false,
      canOrderWithoutStock: pick<bool>('CanOrderWithoutStock', 'canOrderWithoutStock') ?? false,
      customDiscountRate: toDouble(json['CustomDiscountRate'] ?? json['customDiscountRate']),
      minimumOrderAmount:
          toDoubleOrNull(json['MinimumOrderAmount'] ?? json['minimumOrderAmount']),
      updatedBy: text('UpdatedBy', 'updatedBy'),
      updatedAt: DateTime.tryParse((json['UpdatedAt'] ?? json['updatedAt'] ?? '').toString()),
    );
  }
}

/// `PUT /api/users/{userId}/company-settings` gövdesindeki tek satır.
///
/// `remove: true` gönderilirse o şirketin satırı **silinir** → müşterinin o
/// şirkette hiçbir özel ayarı kalmaz.
class UserCompanySettingItem {
  final String erpSourceId;
  final bool remove;
  final bool canOrderWithoutStock;

  /// Panelde alanı yok; var olan değer **olduğu gibi geri gönderilir** ki
  /// kaydetmek onu sıfırlamasın.
  final double customDiscountRate;

  /// `null` gönderilirse o şirkette minimum tutar **kalkar** — "yok" durumunun
  /// ifadesi budur, ayrı bir kapalı bayrağı yok.
  final double? minimumOrderAmount;

  UserCompanySettingItem({
    required this.erpSourceId,
    this.remove = false,
    this.canOrderWithoutStock = false,
    this.customDiscountRate = 0,
    this.minimumOrderAmount,
  });

  Map<String, dynamic> toJson() => {
        'erpSourceId': erpSourceId,
        'remove': remove,
        'canOrderWithoutStock': canOrderWithoutStock,
        'customDiscountRate': customDiscountRate,
        // null AÇIKÇA gönderiliyor: "minimum yok" bir DEĞER, eksiklik değil.
        'minimumOrderAmount': minimumOrderAmount,
      };
}
