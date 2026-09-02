import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../data/repositories/admin_users/admin_user_repository.dart';
import '../../../utils/constants/text_strings.dart';
import '../../erp_management/controllers/app_scope_controller.dart';
import '../../erp_management/models/erp_source_model.dart';
import '../models/admin_user_model.dart';

/// **Yönetici ↔ şirket ataması** ekranının denetleyicisi (Faz 23).
///
/// Bu ekran olmadan hiçbir `admin` hiçbir şey göremez: karar K4'e göre
/// atamasız admin **boş panel** görür ve bu sessizce "hepsi" anlamına GELMEZ.
/// Bu yüzden Faz 23'ün ilk parçası budur.
///
/// Uçların tamamı `superAdmin`'e kilitli (Faz 18); ekran da yalnız ona
/// gösteriliyor. Panelde gizlemek güvenlik değil — sunucudaki kilit güvenlik.
class AdminErpSourceController extends GetxController {
  static AdminErpSourceController get instance => Get.find();

  final AdminUserRepository _repository = Get.find<AdminUserRepository>();
  final AppScopeController _scope = AppScopeController.instance;

  final RxList<AdminUserModel> admins = <AdminUserModel>[].obs;
  final RxBool loading = false.obs;
  final RxString loadError = ''.obs;

  /// Kaydetme sürerken o satırın kutuları kilitlenir.
  final RxnString savingUserId = RxnString();

  /// Seçilebilecek şirketler — superAdmin'in gördüğü tüm aktif şirketler.
  /// Pasif şirket seçilebilir ama API uyarı döndürür (kayıtları kapsama
  /// girmez), o yüzden listede gösterilip işaretleniyor.
  List<ErpSourceModel> get sources => _scope.sources;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (loading.value) return;

    try {
      loading.value = true;
      loadError.value = '';

      // Şirket listesi henüz gelmediyse (doğrudan bu adrese girildiyse)
      // önce onu bekle; kutular şirketsiz çizilemez.
      if (!_scope.loaded.value || _scope.sources.isEmpty) {
        await _scope.load();
      }

      admins.assignAll(await _repository.getAdminUsers());
    } catch (e) {
      loadError.value = e.toString();
      admins.clear();
    } finally {
      loading.value = false;
    }
  }

  /// Bir yöneticinin atamalarını **topluca** kaydeder.
  ///
  /// Gövde tam listedir: [erpSourceIds] içinde olmayan atama silinir.
  /// Boş liste geçerli bir istektir ve "bu yönetici hiçbir şey göremeyecek"
  /// demektir — API bunu uyarı mesajıyla söylüyor, mesajı olduğu gibi
  /// gösteriyoruz.
  Future<void> save(AdminUserModel admin, List<String> erpSourceIds) async {
    // superAdmin muaf: uç zaten yazmıyor, boşuna istek atmayalım.
    if (admin.isExempt) return;
    if (savingUserId.value != null) return;

    try {
      savingUserId.value = admin.userId;

      final message = await _repository.setErpSources(admin.userId, erpSourceIds);

      // Yerel satırı da güncelle: listeyi baştan çekmeden rozetler değişsin.
      final index = admins.indexWhere((a) => a.userId == admin.userId);
      if (index != -1) {
        final selected = sources
            .where((s) => erpSourceIds.contains(s.id))
            .map((s) => AdminErpSourceRef(
                  id: s.id,
                  code: s.code,
                  displayName: s.displayName,
                  isActive: s.isActive,
                ))
            .toList();
        admins[index] = admins[index].copyWith(erpSources: selected);
      }

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: message.isNotEmpty ? message : TTexts.adminScopeSaved.tr,
      );
    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
      // Kaydedilemediyse sunucudaki gerçeğe dön.
      await load();
    } finally {
      savingUserId.value = null;
    }
  }
}
