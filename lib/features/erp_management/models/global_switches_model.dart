/// `GET /api/settings` yanıtındaki **genel anahtarlar**.
///
/// Bilerek ayrı bir model: `SettingsModel` (vergi/kargo/puan ekranı) bu
/// alanları **taşımıyor**. `PUT /api/settings` kısmi çalıştığı için o ekran bu
/// anahtarları ezmiyor; tek sahibi Şirketler ekranındaki "Genel ayarlar" kartı.
class GlobalSwitchesModel {
  /// Giriş **yapmamış** ziyaretçiye hiçbir fiyat gösterme (site + mobil).
  /// Ürün gizlenmez, yalnız fiyatı gizlenir; giriş yapmış müşteri etkilenmez.
  final bool hidePricesForGuests;

  /// Gecelik senkron zamanlayıcısının **panel** anahtarı. Koşunun çalışması
  /// için sunucudaki `appsettings` bayrağı ve şirketin `syncEnabled`'ı da açık
  /// olmalı — üç kapı birden.
  final bool syncSchedulerEnabled;

  /// Faz 29 — perakende (bireysel) müşteri hesap açabilir mi.
  /// Kapatmak **mevcut hesapları etkilemez**, yalnız yeni kaydı durdurur.
  final bool retailRegistrationEnabled;

  /// Faz 29 — bayi (BIN'li şirket) hesabı açılabilir mi. Bu anahtar aynı
  /// zamanda şirket kaydının 1C'ye kart açmasını da durduruyor.
  final bool companyRegistrationEnabled;

  /// Faz 29 — genel ödeme modu: [paymentModeGateway] (Halyk ePay kart ekranı)
  /// ya da [paymentModeTransferOnly] (herkes havale rekvizitlerini görür).
  ///
  /// Kolon `TEXT` (K29.1): bugün iki değer var, ileride üçüncüsü eklenebilsin
  /// diye panelde de anahtar değil **açılır liste** kullanılıyor.
  final String paymentMode;

  /// FAZ 48 — açıkken **her müşteri** stoğu yetmeyen ürünü sipariş edebilir.
  /// Kapalıyken yalnız kendisine şirket bazında yetki verilmiş müşteriler.
  /// Fiyatı olmayan ürün iki durumda da satılmaz.
  final bool orderWithoutStockForAll;

  /// Bugünkü akış: Halyk ePay kart ekranı.
  static const String paymentModeGateway = 'gateway';

  /// Ödeme kapalı: müşteri banka rekvizitlerini görüp ödemeden sipariş verir.
  static const String paymentModeTransferOnly = 'transfer_only';

  /// Panelin bildiği değerler. Sunucu tanımadığı değeri `gateway`'e düşürüyor;
  /// panel de aynı şeyi yapıyor ki açılır liste hiç boş değere düşmesin.
  static const List<String> paymentModes = [paymentModeGateway, paymentModeTransferOnly];

  bool get isTransferOnly => paymentMode == paymentModeTransferOnly;

  GlobalSwitchesModel({
    this.hidePricesForGuests = false,
    this.syncSchedulerEnabled = true,
    this.retailRegistrationEnabled = true,
    this.companyRegistrationEnabled = true,
    this.paymentMode = paymentModeGateway,
    this.orderWithoutStockForAll = false,
  });

  factory GlobalSwitchesModel.fromJson(Map<String, dynamic> json) {
    // Sunucu tanımadığı modu zaten `gateway`'e düşürüyor; burada aynı kapı
    // ikinci kez kuruluyor ki API'den beklenmedik bir değer gelse bile
    // açılır listenin seçili değeri listede **kesinlikle** bulunsun.
    final mode = (json['paymentMode'] ?? json['PaymentMode'] ?? paymentModeGateway).toString();

    return GlobalSwitchesModel(
      hidePricesForGuests: json['hidePricesForGuests'] ?? json['HidePricesForGuests'] ?? false,
      syncSchedulerEnabled: json['syncSchedulerEnabled'] ?? json['SyncSchedulerEnabled'] ?? true,
      // Faz 29 alanları: kolonlar yoksa API bugünkü davranışı döndürüyor,
      // alan hiç gelmezse de varsayılan "açık" — panel siteyi kayıt kapalı
      // sanıp yanlış bilgi göstermesin.
      retailRegistrationEnabled:
          json['retailRegistrationEnabled'] ?? json['RetailRegistrationEnabled'] ?? true,
      companyRegistrationEnabled:
          json['companyRegistrationEnabled'] ?? json['CompanyRegistrationEnabled'] ?? true,
      paymentMode: paymentModes.contains(mode) ? mode : paymentModeGateway,
      orderWithoutStockForAll:
          json['orderWithoutStockForAll'] ?? json['OrderWithoutStockForAll'] ?? false,
    );
  }
}
