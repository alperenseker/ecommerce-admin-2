import '../../../utils/constants/enums.dart';
import '../../erp_management/controllers/app_scope_controller.dart';
import '../../role_management/controllers/role/role_controller.dart';
import 'user_controller.dart';

/// FAZ 43 — müşteri kartında **şirket başına** yazma yetkisi (K33.2 deseni).
///
/// İki koşul birden: rol `admin`/`superAdmin` (uçların rol niteliği) **ve**
/// panelde müşteri düzenleme izni `updateUsers` (müşteri listesindeki
/// "düzenle" düğmesiyle aynı izin). Yoksa kontroller **kilitlenir ve sebebi
/// bir kez yazılır, gizlenmez**. Ölçüm (2026-10-28, canlı roller): `admin`
/// ve `superAdmin` rollerinde `updateUsers` var → bugünkü adminler kilitlenmez.
///
/// Kilit arayüz kolaylığıdır: gerçek kapı ucun rol niteliği ve sunucudaki
/// kapsam (kapsam dışı şirket/ürün 404).
class CustomerCardAccess {
  CustomerCardAccess._();

  static bool get canWrite {
    final role = UserController.instance.user.value.role;
    if (role != AppRole.admin && role != AppRole.superAdmin) return false;
    return RoleController.instance.checkUserPermission(Permission.updateUsers);
  }

  /// Şirket bu adminin kapsamında mı (kimlik ya da kod). superAdmin hepsi.
  /// Uçlar kapsam dışı satırı zaten döndürmüyor; bu, gövdeye sızmasın diye
  /// duran savunma.
  static bool inScope(String? erpSourceIdOrCode) {
    final scope = AppScopeController.instance;
    if (scope.isSuperAdmin) return true;
    return scope.sourceOf(erpSourceIdOrCode) != null;
  }

  /// Bu şirketin satırı bu oturumda yazılabilir mi.
  static bool canEdit(String? erpSourceIdOrCode) => canWrite && inScope(erpSourceIdOrCode);
}
