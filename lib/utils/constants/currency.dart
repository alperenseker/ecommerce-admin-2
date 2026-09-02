/// Merkezi para birimi yapılandırması.
///
/// Para birimini değiştirmek için sadece bu dosyadaki [symbol] ve
/// [locale] alanlarını güncellemek yeterlidir — projenin geri kalanı
/// otomatik olarak yeni sembolü ve formatı kullanır.
///
/// Örnekler:
///   Tenge  : symbol = '₸', locale = 'ru'
///   Dolar  : symbol = '\$', locale = 'en_US'
///   Euro   : symbol = '€', locale = 'de'
///   Ruble  : symbol = '₽', locale = 'ru'
class AppCurrency {
  AppCurrency._(); // instantiate edilemez

  /// Gösterilecek para birimi sembolü.
  static const String symbol = '₸';

  /// intl NumberFormat için locale (binlik ayraç ve ondalık noktası).
  static const String locale = 'ru';

  /// Sayısal bir tutarı sembol ile birlikte formatlar.
  ///
  /// Örnek: `AppCurrency.format(1234567.5)` → `"1 234 567,50 ₸"`
  static String format(double amount, {int decimalDigits = 2}) {
    // Binlik ayraç ve ondalık Rusça locale ile (1 234 567,50)
    final buffer = StringBuffer();
    final absAmount = amount.abs();
    final intPart = absAmount.truncate();
    final fracPart = ((absAmount - intPart) * 100).round();

    // Binlik ayraçlı tam sayı kısmı
    final intStr = intPart.toString();
    final remainder = intStr.length % 3;
    for (int i = 0; i < intStr.length; i++) {
      if (i != 0 && (i - remainder) % 3 == 0) buffer.write('\u00A0'); // non-breaking space
      buffer.write(intStr[i]);
    }

    if (decimalDigits > 0) {
      buffer.write(',');
      buffer.write(fracPart.toString().padLeft(decimalDigits, '0'));
    }

    buffer.write('\u00A0$symbol'); // space + ₸

    return amount < 0 ? '-${buffer.toString()}' : buffer.toString();
  }

  /// Formatlar ama ondalık göstermez (tam sayı tutarlar için).
  static String formatInt(num amount) => format(amount.toDouble(), decimalDigits: 0);
}
