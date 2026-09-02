import 'package:t_utils/utils/formatters/formatter.dart';

/// Bank requisites shown on checkout to corporate users paying by bank transfer.
class BankDetailsModel {
  String id;
  String bankName; // Full name incl. currency suffix, e.g. "JSC Halyk Bank (USD)"
  String iban;
  String beneficiaryName;
  String bin;
  String bik;
  String kbe;
  bool isActive;
  int sortOrder;
  DateTime? createdAt;
  DateTime? updatedAt;

  /// Faz 30/31 — hesabın sahibi şirket (`erp_sources.id`).
  ///
  /// Üç anlamlı durum var, üçü de [toJson] üzerinden API'ye farklı şey söyler:
  ///  * `null`  → alan gövdeye **hiç konmaz**; `PUT`'ta "şirket değişmesin"
  ///    (API'nin kısmi güncelleme deseni).
  ///  * dolu    → satır o şirkete ait / o şirkete taşınır.
  ///  * `''`    → **şirketsiz** (NULL). `POST`/`PUT`'ta yalnız `superAdmin`
  ///    için geçerli; `admin` gönderirse API 400/404 döner.
  String? erpSourceId;

  /// Şirketin kodu / görünen adı — yalnız **gösterim** için, gövdeye girmez.
  /// `LEFT JOIN erp_sources` ile geldiği için şirketsiz satırda ikisi de null.
  final String? erpSourceCode;
  final String? erpSourceName;

  /// ℹ️ **"Faz 30 SQL'i koşmuş mu" panelden ANLAŞILAMIYOR.** API o durumda
  /// eski biçimde dönüp alanı yanıta hiç koymuyor, ama sunucunun JSON ayarı
  /// `WhenWritingNull` olduğu için **şirketsiz satır da** alanı hiç koymuyor
  /// (`Program.cs:94`). İki durum tel üzerinde birebir aynı görünüyor.
  /// Panel bu yüzden ayrım denemiyor: alanı olmayan satır **şirketsiz**
  /// sayılıyor — göç yapılmamışken de doğru cevap bu (hiçbir şirkete hesap
  /// atanmamış durumda).

  BankDetailsModel({
    required this.id,
    required this.bankName,
    required this.iban,
    required this.beneficiaryName,
    required this.bin,
    required this.bik,
    required this.kbe,
    this.isActive = true,
    this.sortOrder = 0,
    this.createdAt,
    this.updatedAt,
    this.erpSourceId,
    this.erpSourceCode,
    this.erpSourceName,
  });

  /// Currency tabs supported by the web checkout.
  static const List<String> supportedCurrencies = ['KZT', 'USD', 'EUR', 'RUB'];

  // The web checkout parses the trailing "(KZT)" of bankName to group requisites by currency.
  static final RegExp _currencySuffix = RegExp(r'\(([A-Za-z]{3})\)\s*$');

  /// Helper function to return an empty BankDetailsModel
  static BankDetailsModel empty() =>
      BankDetailsModel(id: '', bankName: '', iban: '', beneficiaryName: '', bin: '', bik: '', kbe: '');

  /// e.g. "JSC Halyk Bank (USD)" -> "USD". Empty string when the suffix is missing.
  String get currencyCode => _currencySuffix.firstMatch(bankName.trim())?.group(1)?.toUpperCase() ?? '';

  /// e.g. "JSC Halyk Bank (USD)" -> "JSC Halyk Bank"
  String get bankNameWithoutCurrency => bankName.trim().replaceAll(_currencySuffix, '').trim();

  /// The web checkout requires the currency code appended in parentheses.
  static String composeBankName(String name, String currencyCode) =>
      '${name.trim()} (${currencyCode.trim().toUpperCase()})';

  String get formattedDate => TFormatter.formatDateAndTime(createdAt);

  String get formattedUpdatedAtDate => TFormatter.formatDateAndTime(updatedAt);

  // Method to convert the model to a JSON object (PascalCase as expected by the API)
  Map<String, dynamic> toJson() {
    return {
      'BankName': bankName,
      'Iban': iban,
      'BeneficiaryName': beneficiaryName,
      'Bin': bin,
      'Bik': bik,
      'Kbe': kbe,
      'SortOrder': sortOrder,
      'IsActive': isActive,
      // Şirket alanı yalnız **bilinçli bir değer** varken gövdeye giriyor.
      // null iken göndermemek kasıtlı: `PUT` için "şirket değişmesin" demek,
      // ve listedeki aktiflik anahtarı (`updateStatusToggleSwitch`) tam
      // gövde yolladığı için sessizce şirket taşımasın.
      if (erpSourceId != null) 'ErpSourceId': erpSourceId,
    };
  }

  // Factory constructor to create an instance of BankDetails from a JSON object
  factory BankDetailsModel.fromJson(Map<String, dynamic> json) {
    return BankDetailsModel(
      id: (json['bankDetailId'] ?? json['BankDetailId'] ?? '').toString(),
      bankName: json['bankName'] ?? json['BankName'] ?? '',
      iban: json['iban'] ?? json['Iban'] ?? '',
      beneficiaryName: json['beneficiaryName'] ?? json['BeneficiaryName'] ?? '',
      bin: json['bin'] ?? json['Bin'] ?? '',
      bik: json['bik'] ?? json['Bik'] ?? '',
      kbe: json['kbe'] ?? json['Kbe'] ?? '',
      isActive: json['isActive'] ?? json['IsActive'] ?? true,
      sortOrder: ((json['sortOrder'] ?? json['SortOrder'] ?? 0) as num).toInt(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? json['CreatedAt'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? json['UpdatedAt'] ?? '').toString()),
      // Savunmacı: alan yoksa null kalır, ekran kırılmaz.
      erpSourceId: (json['erpSourceId'] ?? json['ErpSourceId'])?.toString(),
      erpSourceCode: (json['erpSourceCode'] ?? json['ErpSourceCode'])?.toString(),
      erpSourceName: (json['erpSourceName'] ?? json['ErpSourceName'])?.toString(),
    );
  }
}
