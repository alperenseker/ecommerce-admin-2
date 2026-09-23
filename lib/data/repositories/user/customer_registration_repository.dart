import '../../../features/personalization/models/company_model.dart';

/// Panelden **hızlı müşteri kaydı**.
///
/// Web (`assets/js/auth/01-register.js`) ve mobildeki (`SignupController`)
/// kayıt akışının aynısı: şirket için `company/{iin}` sicil sorgusu → onay →
/// `auth/register`. Tek fark **OTP adımının olmaması**: e-postayı ve parolayı
/// müşteri değil admin giriyor, doğrulanacak bir posta kutusu yok. Bu yüzden
/// `otp/send-registration-otp` hiç çağrılmıyor.
///
/// 🔴 Uç sözleşmesi kayıt ekranınınkiyle birebir aynı; sunucudaki kayıt
/// kapıları (Faz 29 — `registration_disabled*`) burada da geçerli. Kapalı bir
/// kayıt tipinde sunucu 403 döner ve mesajı olduğu gibi admine gösterilir.
abstract class CustomerRegistrationRepository {
  /// `GET /api/company/{iin}` — BIN/IIN ile resmi şirket kaydı.
  ///
  /// Sicilde yoksa (404 ya da boş gövde) `null` döner; çağıran o zaman elle
  /// giriş (IP) akışına geçer. Ağ hatası `null` DEĞİL, istisna olarak gelir —
  /// "sicilde yok" ile "sorgulayamadım" karıştırılmamalı.
  ///
  /// [fallbackEmail] verilirse ve uç adminin jetonunu kabul etmezse (401/403)
  /// web'in yolu denenir: `auth/pre-register` ile geçici jeton alınıp sorgu
  /// tekrarlanır. Ön kayıt bir yan etkidir, o yüzden ancak gerektiğinde.
  Future<CompanyModel?> getCompanyByIin(String iin, {String? fallbackEmail});

  /// `POST /api/auth/register` — hesabı oluşturur, `userId` döner.
  Future<String> registerCustomer({
    required String name,
    required String surname,
    required String email,
    required String password,
    required String phone,
    required String accountType,
    String iin = '',
  });
}
