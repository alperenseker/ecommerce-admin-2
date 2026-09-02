import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:t_utils/t_utils.dart';
import 'package:web/web.dart' as web;

import '../../../data/repositories/authentication/authentication_repository.dart';
import '../../../routes/routes.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/image_strings.dart';
import '../../../utils/constants/text_strings.dart';
import '../../erp_management/controllers/app_scope_controller.dart';
import '../../personalization/controllers/user_controller.dart';
import '../../personalization/models/user_model.dart';
import '../models/saved_account_model.dart';
import 'login_controller.dart';

/// **Hesaplar arası hızlı geçiş** (Faz 32).
///
/// Her yönetici hesabı farklı şirketleri görüyor (Faz 22/23). Şirket
/// değiştirmek için çıkış yapıp yeniden giriş yapmak yerine, bir kez giriş
/// yapılan hesaplar bu cihazda saklanıyor ve kenar menüsünden tek tıkla
/// aralarında geçiş yapılıyor.
///
/// ### Geçiş nasıl oluyor
/// Panelin tamamı tek bir jetonu (`auth_token`, SharedPreferences) kullanıyor;
/// DioClient her istekte oradan okuyor. Geçiş, saklı kimlik bilgisiyle
/// **sessiz bir giriş** yapıp o jetonu değiştirmek, ardından paneli
/// **baştan yüklemektir**. Yeniden yükleme şart: onlarca GetX denetleyicisi
/// (ürünler, siparişler, sohbet, şirket kapsamı...) önceki hesabın verisini
/// bellekte tutuyor; tek tek temizlemek yerine temiz açılış hem daha güvenli
/// hem de girişin normal akışıyla birebir aynı.
///
/// Kayıt **yalnız bu tarayıcıda** durur; sunucuya gönderilmez. Çıkış yapmak
/// aktif hesabı listeden düşürür (ortak bilgisayar için).
class AccountSwitchController extends GetxController {
  static AccountSwitchController get instance => Get.find();

  /// **Ayaktaki** örnek; yoksa `null`.
  ///
  /// Giriş ekranı ve çıkış yolu bunu kullanıyor: orada `Get.find` çağırmak
  /// denetleyiciyi *kurar*, kurulum da profil/kapsam denetleyicilerini
  /// zincirleme ayağa kaldırır. Oturum yokken bu, boş kimlikle profil
  /// çekmeye çalışan gereksiz bir istek (ve ekranda hata) demek.
  static AccountSwitchController? _live;

  static AccountSwitchController? get liveInstance => _live;

  static const String _storageKey = 'SWITCH_ACCOUNTS';

  final GetStorage _storage = GetStorage();

  /// Bu cihazda saklı hesaplar - en son kullanılan en üstte.
  final RxList<SavedAccountModel> accounts = <SavedAccountModel>[].obs;

  /// Kenar menüsündeki listenin açık/kapalı durumu.
  final RxBool expanded = false.obs;

  /// Geçiş sürüyor - düğmeler kilitlenir, çift tık geçişi bozmasın.
  final RxBool switching = false.obs;

  /// Giriş ekranı "hesap ekle" kipinde mi. Bu kipte mevcut oturum **açık
  /// kalır**: kullanıcı vazgeçerse panele geri döner.
  final RxBool addAccountMode = false.obs;

  /// "Hesap ekle" ekranına taşınan e-posta (parolası düşmüş hesaba geri
  /// dönerken alan hazır dolu gelsin).
  final RxnString pendingEmail = RxnString();

  Worker? _userWorker;
  Worker? _scopeWorker;
  bool _watching = false;

  @override
  void onInit() {
    super.onInit();
    _live = this;
    // Burada **yalnız depo** okunuyor. Profil/kapsam denetleyicilerine
    // dokunmak yok: bu denetleyici giriş ekranından da kurulabiliyor ve
    // orada henüz oturum yok. İzleme [ensureWatchers] ile panelde başlıyor.
    _read();
  }

  @override
  void onClose() {
    if (identical(_live, this)) _live = null;
    _userWorker?.dispose();
    _scopeWorker?.dispose();
    super.onClose();
  }

  /// Aktif hesabın adı/rolü/şirketleri asenkron geliyor; geldikçe listedeki
  /// anlık görüntüsü tazelensin diye izlenir.
  ///
  /// Kenar menüsü çizilirken çağrılıyor — yani oturum açık ve profil/kapsam
  /// denetleyicileri zaten ayakta. Birden çok çağrı zararsız.
  void ensureWatchers() {
    if (_watching) return;
    _watching = true;

    _userWorker = ever<dynamic>(UserController.instance.user, (_) => _syncActive());
    _scopeWorker = ever<dynamic>(AppScopeController.instance.sources, (_) => _syncActive());

    // İlk eşitleme çizim bittikten sonra: [_syncActive] listeyi değiştiriyor,
    // listeyi de bizi çağıran Obx dinliyor.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncActive());
  }

  // -- Aktif hesap ----------------------------------------------------------

  /// Şu an oturumu açık olan hesabın kimliği.
  ///
  /// Önce **oturum** (`authUser`), sonra profil sorulur. Sıra önemli:
  /// `UserController` profili gecikmeli çekiyor, dolayısıyla giriş yapıldıktan
  /// hemen sonra hâlâ **önceki hesabı** gösterebiliyor. Bir hesabın bilgilerini
  /// diğerinin satırına yazmamak için kimlik oturumdan alınmalı.
  String get activeUserId {
    final fromSession = Get.find<AuthenticationRepository>().authUser?.id ?? '';
    if (fromSession.isNotEmpty) return fromSession;
    return UserController.instance.user.value.id;
  }

  bool isActive(SavedAccountModel account) =>
      account.userId.isNotEmpty && account.userId == activeUserId;

  /// Listede aktif olmayanlar - kenar menüsünde geçiş satırları bunlar.
  List<SavedAccountModel> get otherAccounts =>
      accounts.where((a) => !isActive(a)).toList();

  // -- Depo -----------------------------------------------------------------

  void _read() {
    try {
      final raw = _storage.read(_storageKey);
      if (raw is! List) return;
      final parsed = raw
          .whereType<Map>()
          .map((e) => SavedAccountModel.fromJson(Map<String, dynamic>.from(e)))
          .where((a) => a.userId.isNotEmpty && a.email.isNotEmpty)
          .toList();
      parsed.sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
      accounts.assignAll(parsed);
    } catch (_) {
      // Bozuk kayıt paneli açılışta düşürmesin: liste boş başlar.
      accounts.clear();
    }
  }

  void _write() {
    _storage.write(_storageKey, accounts.map((a) => a.toJson()).toList());
  }

  int _indexOf(String userId) => accounts.indexWhere((a) => a.userId == userId);

  // -- Kayıt / güncelleme ---------------------------------------------------

  /// Girişten hemen sonra çağrılır: hesabı listeye yazar ya da parolasını
  /// tazeler. Ad/rol/şirket bilgisi profil yüklendiğinde [_syncActive] ile
  /// tamamlanır.
  ///
  /// [userId] **girişin döndürdüğü oturumdan** gelmeli, ayaktaki
  /// denetleyicilerden değil: hesap eklerken profil hâlâ önceki hesabınki
  /// oluyor ve kimlik oradan okunursa kayıt yanlış satıra yazılıyor.
  void rememberAccount({
    required String userId,
    required String email,
    required String password,
  }) {
    if (userId.isEmpty || email.isEmpty) return;

    final index = _indexOf(userId);
    if (index >= 0) {
      accounts[index] = accounts[index].copyWith(
        email: email,
        password: password,
        lastUsedAt: DateTime.now(),
      );
    } else {
      accounts.add(SavedAccountModel(
        userId: userId,
        email: email,
        password: password,
        lastUsedAt: DateTime.now(),
      ));
    }
    _sortAndSave();
  }

  /// Aktif hesabın görünen bilgilerini (ad, görsel, rol, şirketler) tazeler.
  /// Listede yoksa **parolasız** olarak ekler: bu özellikten önce açılmış
  /// oturum da listede görünsün, geçmek istendiğinde giriş ekranı açılsın.
  void _syncActive() {
    final user = UserController.instance.user.value;
    if (user.id.isEmpty) return;

    final scope = AppScopeController.instance;
    final companies =
        scope.loaded.value ? scope.sources.map((s) => s.displayName).toList() : null;

    final index = _indexOf(user.id);
    if (index >= 0) {
      final current = accounts[index];
      final updated = current.copyWith(
        email: user.email.isNotEmpty ? user.email : current.email,
        fullName: user.fullName.trim(),
        profileImage: user.profilePicture,
        role: user.role.name,
        companies: companies ?? current.companies,
      );
      if (_isSameSnapshot(current, updated)) return;
      accounts[index] = updated;
    } else {
      if (user.email.isEmpty) return;
      accounts.add(SavedAccountModel(
        userId: user.id,
        email: user.email,
        fullName: user.fullName.trim(),
        profileImage: user.profilePicture,
        role: user.role.name,
        companies: companies ?? const <String>[],
        lastUsedAt: DateTime.now(),
      ));
    }
    _sortAndSave();
  }

  /// Gereksiz yazma/yeniden çizimi önler - [_syncActive] her profil
  /// güncellemesinde tetikleniyor.
  bool _isSameSnapshot(SavedAccountModel a, SavedAccountModel b) =>
      a.email == b.email &&
      a.fullName == b.fullName &&
      a.profileImage == b.profileImage &&
      a.role == b.role &&
      a.companies.join('|') == b.companies.join('|');

  void _sortAndSave() {
    accounts.sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
    accounts.refresh();
    _write();
  }

  /// Geçişten sonra listeyi girişin **gerçek** sonucuyla hizalar.
  ///
  /// Normalde [rowUserId] ile [actualUserId] aynıdır ve tek yapılan
  /// "son kullanım" damgasını tazelemektir. Farklıysa satır yanlış hesaba
  /// işaret ediyordu: o satır düşürülür, kimlik bilgisi gerçek hesabın
  /// satırına yazılır. Böylece bozuk bir kayıt bir sonraki geçişte kendini
  /// onarır.
  void _reconcileAfterLogin({
    required String rowUserId,
    required String actualUserId,
    required String actualEmail,
    required String password,
  }) {
    if (actualUserId.isEmpty) return;

    if (actualUserId != rowUserId) {
      accounts.removeWhere((a) => a.userId == rowUserId);
    }

    final index = _indexOf(actualUserId);
    if (index >= 0) {
      accounts[index] = accounts[index].copyWith(
        email: actualEmail.isNotEmpty ? actualEmail : accounts[index].email,
        password: password,
        lastUsedAt: DateTime.now(),
      );
    } else {
      accounts.add(SavedAccountModel(
        userId: actualUserId,
        email: actualEmail,
        password: password,
        lastUsedAt: DateTime.now(),
      ));
    }
    _sortAndSave();
  }

  /// Hesabı listeden çıkarır (hesabın kendisine dokunmaz).
  void forget(String userId) {
    if (userId.isEmpty) return;
    accounts.removeWhere((a) => a.userId == userId);
    _write();
  }

  /// Çıkışta çağrılır: çıkılan hesabın kimlik bilgisi cihazda kalmasın.
  void forgetOnLogout(String? userId) =>
      forget(userId == null || userId.isEmpty ? activeUserId : userId);

  // -- Geçiş ----------------------------------------------------------------

  /// **Tek tıkla hesap değiştirme.** Saklı kimlik bilgisiyle sessizce giriş
  /// yapar, jetonu değiştirir ve paneli baştan yükler.
  ///
  /// Giriş başarısız olursa mevcut oturuma dokunulmaz (jeton yalnız başarılı
  /// girişte yazılıyor); parola artık geçerli değilse listeden düşürülür ve
  /// kullanıcı giriş ekranına alınır.
  Future<void> switchTo(SavedAccountModel account) async {
    if (switching.value) return;
    if (isActive(account)) {
      expanded.value = false;
      return;
    }

    if (!account.hasCredentials) {
      startAddAccount(email: account.email);
      return;
    }

    switching.value = true;
    expanded.value = false;
    TFullScreenLoader.openLoadingDialog(
        TTexts.accountSwitching.tr, TImages.ridingIllustration);

    try {
      final session = await Get.find<AuthenticationRepository>()
          .loginWithEmailAndPassword(account.email, account.password);

      // Girişin döndürdüğü kimlik esas. Satırın işaret ettiği hesaptan
      // farklıysa kayıt bozulmuş demektir (eski bir sürümden kalma olabilir):
      // yanlış satır düşürülür, kimlik bilgisi doğru hesaba yazılır.
      _reconcileAfterLogin(
        rowUserId: account.userId,
        actualUserId: session.user.id,
        actualEmail: session.user.email,
        password: account.password,
      );

      openPanelFresh();
    } catch (e) {
      switching.value = false;
      TFullScreenLoader.stopLoading();

      // Parola değişmiş/hesap kapanmış olabilir: saklı kimlik bilgisi artık
      // işe yaramıyor, kullanıcı bir kez elle girsin.
      final index = _indexOf(account.userId);
      if (index >= 0) {
        accounts[index] = accounts[index].copyWith(password: '');
        _write();
      }

      TLoaders.errorSnackBar(
        title: TTexts.accountSwitchFailed.tr,
        message: e.toString(),
      );
    }
  }

  // -- Hesap ekleme ---------------------------------------------------------

  /// Giriş ekranını "hesap ekle" kipinde açar. Mevcut oturum kapatılmaz:
  /// giriş yapılmazsa panele dönülür ve hiçbir şey değişmez.
  void startAddAccount({String? email}) {
    addAccountMode.value = true;
    pendingEmail.value = email;
    expanded.value = false;

    // Giriş denetleyicisi ayakta kalmış olabilir (alanlar "beni hatırla" ile
    // dolu gelir); hesap ekleme kipinde boş/hazır başlaması gerekiyor.
    if (Get.isRegistered<LoginController>()) {
      final login = LoginController.instance;
      login.email.text = email ?? '';
      login.password.text = '';
    }

    Get.toNamed(TRoutes.login);
  }

  /// "Hesap ekle"den vazgeçildi - oturum zaten açıktı, panele dönülür.
  void cancelAddAccount() {
    addAccountMode.value = false;
    pendingEmail.value = null;
    Get.offAllNamed(TRoutes.dashboard);
  }

  /// Hesap ekleme kipinde giriş başarılı olduğunda çağrılır.
  ///
  /// Rol denetimi girişin normal akışıyla (`screenRedirect`) aynı olmalı:
  /// panele giremeyen bir hesap listeye de yazılmamalı.
  Future<void> finishAddAccount() async {
    addAccountMode.value = false;
    pendingEmail.value = null;

    final userController = UserController.instance;
    userController.user.value = UserModel.empty();
    await userController.fetchUserDetails();

    final role = userController.user.value.role;
    if (role != AppRole.demo && role != AppRole.admin && role != AppRole.superAdmin) {
      forget(userController.user.value.id);
      TFullScreenLoader.stopLoading();
      await Get.find<AuthenticationRepository>().logout();
      return;
    }

    openPanelFresh();
  }

  // -- Temiz açılış ---------------------------------------------------------

  /// Paneli **baştan yükler**. Jeton zaten yeni hesabınki; tarayıcı sayfayı
  /// yeniden açtığında hiçbir denetleyicide önceki hesabın verisi kalmaz.
  ///
  /// `replace` kullanılıyor: geri düğmesi geçişten önceki sayfaya (eski
  /// hesabın ekranına) dönmesin.
  void openPanelFresh() {
    final target = Uri.parse(web.document.baseURI).resolve('dashboard').toString();
    web.window.location.replace(target);
  }
}
