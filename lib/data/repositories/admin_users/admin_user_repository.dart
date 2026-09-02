import '../../../features/admin_managment/models/admin_user_model.dart';

/// Yönetici ↔ şirket ataması uçları (`/api/admin-users`) — **tamamı
/// `superAdmin`** (Faz 18).
///
/// Bu uçlar `admin` rolünde **403** döner; ekranı da yalnız superAdmin'e
/// gösteriyoruz. Panelde gizlemek güvenlik değil, sunucudaki kilit güvenliktir.
abstract class AdminUserRepository {
  /// `GET /api/admin-users` — `admin` + `superAdmin` hesapları ve atamaları.
  Future<List<AdminUserModel>> getAdminUsers();

  /// `PUT /api/admin-users/{userId}/erp-sources` — gövde **tam listedir**:
  /// gönderilmeyen atama silinir, boş dizi "hiçbir şirket" demektir.
  /// API'nin uyarı/bilgi mesajı (pasif şirket, boş atama, superAdmin muafiyeti)
  /// olduğu gibi döndürülür.
  Future<String> setErpSources(String userId, List<String> erpSourceIds);
}
