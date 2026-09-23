import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/user/customer_registration_repository.dart';
import '../../../routes/routes.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/text_strings.dart';
import '../models/company_model.dart';
import '../models/user_model.dart';
import '../screens/customers/create/widgets/company_dialogs.dart';
import 'customer_controller.dart';

/// Panelden **hızlı müşteri kaydı** — web'deki kayıt akışının admin sürümü.
///
/// Akış web ile birebir (`assets/js/auth/01-register.js`):
///
/// | Adım | Şirket (varsayılan)                       | Bireysel        |
/// |------|-------------------------------------------|-----------------|
/// | 1    | BIN/IIN ile `company/{iin}` sicil sorgusu  | —               |
/// | 2    | Bulunduysa onay penceresi                  | —               |
/// | 2'   | Bulunmadıysa elle giriş (IP) penceresi     | —               |
/// | 3    | `auth/register`                           | `auth/register` |
///
/// 🔴 **OTP yok.** Müşteri kaydı kendi yapmıyor; e-postayı ve parolayı admin
/// giriyor, doğrulanacak bir posta kutusu yok. Kayıt ekranındaki
/// `otp/send-registration-otp` + `otp/verify-registration-otp` çifti bu akışta
/// hiç çağrılmıyor — zaten adminin elinde olmayan bir kutuya kod göndermek
/// kaydı imkânsız kılardı.
///
/// 🔴 **Sicilde bulunmayan BIN `retail` olarak kaydedilir** (web ve mobil de
/// böyle yapıyor): hesap tipi `retail`, `Iin` yine de gönderilir. Şirket tipi,
/// yalnız resmi sicil kaydı onaylandığında verilir.
class CreateCustomerController extends GetxController {
  static CreateCustomerController get instance => Get.find();

  final _repository = Get.find<CustomerRegistrationRepository>();

  final formKey = GlobalKey<FormState>();

  /// `company` ya da `retail`. **Varsayılan şirket**: panelde açılan ilk ekran
  /// şirket kaydıdır (kullanıcı kararı).
  final accountType = 'company'.obs;

  final isLoading = false.obs;
  final hidePassword = true.obs;

  final iin = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final phoneNumber = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();

  bool get isCompany => accountType.value == 'company';

  @override
  void onClose() {
    iin.dispose();
    email.dispose();
    password.dispose();
    phoneNumber.dispose();
    firstName.dispose();
    lastName.dispose();
    super.onClose();
  }

  // ── Doğrulayıcılar ────────────────────────────────────────────────────────

  /// Web'le aynı kural: en az 6 karakter. Panelin `TValidator.validatePassword`
  /// kuralı (büyük harf + rakam + simge) burada KULLANILMIYOR; adminin
  /// koyduğu parola müşterinin sunucudaki kuralına takılmamalı, sunucunun
  /// kuralı neyse mesajı da ondan gelir.
  String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) return TTexts.passwordRequired.tr;
    if (value.trim().length < 6) return TTexts.passwordMinLength.tr;
    return null;
  }

  /// BIN/IIN: 12 hane. Web `iin.length !== 12` ile aynı kontrol.
  String? validateIin(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return TTexts.iinRequired.tr;
    if (text.length != 12 || int.tryParse(text) == null) return TTexts.iinInvalid.tr;
    return null;
  }

  // ── Akış ──────────────────────────────────────────────────────────────────

  Future<void> createCustomer() async {
    try {
      if (!await NetworkManager.instance.isConnected()) return;
      if (!formKey.currentState!.validate()) return;

      if (isCompany) {
        await _companyFlow();
      } else {
        await _register(
          name: firstName.text.trim(),
          surname: lastName.text.trim(),
          accountType: 'retail',
          iin: '',
        );
      }
    } catch (e) {
      isLoading.value = false;
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    }
  }

  /// Sicil sorgusu → onay (ya da elle giriş) → kayıt.
  Future<void> _companyFlow() async {
    final iinText = iin.text.trim();

    isLoading.value = true;
    CompanyModel? company;
    try {
      company = await _repository.getCompanyByIin(iinText, fallbackEmail: email.text.trim());
    } finally {
      isLoading.value = false;
    }

    if (company == null) {
      // Sicilde yok → şirket adını ve müdürü admin girer, hesap `retail` açılır.
      final manual = await showIpCompanyDialog();
      if (manual == null) return;
      await _register(
        name: manual['name']!,
        surname: manual['director']!,
        accountType: 'retail',
        iin: iinText,
      );
      return;
    }

    if (!await showCompanyConfirmDialog(company)) return;

    await _register(
      name: company.nameRu,
      surname: company.director,
      accountType: 'company',
      iin: iinText,
    );
  }

  Future<void> _register({
    required String name,
    required String surname,
    required String accountType,
    required String iin,
  }) async {
    isLoading.value = true;
    final String userId;
    try {
      userId = await _repository.registerCustomer(
        name: name,
        surname: surname,
        email: email.text.trim(),
        password: password.text.trim(),
        phone: phoneNumber.text.trim(),
        accountType: accountType,
        iin: iin,
      );
    } catch (_) {
      isLoading.value = false;
      rethrow;
    }

    _addToCustomerList(userId: userId, name: name, surname: surname);
    resetFields();

    TLoaders.successSnackBar(
      title: TTexts.congratulations.tr,
      message: TTexts.customerCreated.tr,
    );

    // Onay ekranda okunacak kadar kalsın, sonra müşteri listesine dön.
    // `isLoading` bu sırada AÇIK bırakılıyor: form artık boş ve düğme
    // kilitli değilse admin aynı saniyede ikinci bir kayıt deneyebilir.
    await Future.delayed(const Duration(milliseconds: 1200));
    isLoading.value = false;

    // 🔴 `Get.back()` DEĞİL. Forma doğrudan adresle gelinmiş olabilir (geri
    // gidilecek sayfa yok) ve şirket akışında onay penceresi kapanırken
    // gönderilen ikinci `pop` yutulabiliyor — iki durumda da admin formda
    // kalıyordu. `offAllNamed` nereden gelinirse gelinsin listede bitiriyor
    // ve yığında tek `/customers` bırakıyor, tarayıcı "geri"si şaşırmıyor.
    Get.offAllNamed(TRoutes.customers);
  }

  /// Yeni müşteriyi listeye ekler ki admin kaydın düştüğünü görsün.
  ///
  /// Liste açık değilse (doğrudan adresle gelinmişse) atlanır — denetleyiciyi
  /// burada kurmak, hiç açılmamış bir tablonun tüm sayfasını çekmek olurdu.
  void _addToCustomerList({
    required String userId,
    required String name,
    required String surname,
  }) {
    if (!Get.isRegistered<CustomerController>()) return;

    CustomerController.instance.addItemToLists(
      UserModel(
        id: userId,
        email: email.text.trim(),
        firstName: name,
        lastName: surname,
        phoneNumber: phoneNumber.text.trim(),
        role: AppRole.user,
        isEmailVerified: false,
        isProfileActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  void resetFields() {
    iin.clear();
    email.clear();
    password.clear();
    phoneNumber.clear();
    firstName.clear();
    lastName.clear();
    accountType.value = 'company';
    hidePassword.value = true;
  }
}
