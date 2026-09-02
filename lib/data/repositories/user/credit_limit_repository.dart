import '../../../features/personalization/models/user_credit_limit_model.dart';

/// Faz 28 — müşterinin **şirket başına** kredisi.
///
/// `PriceCategoryRepository`'nin müşteri atama uçlarının kardeşi. İki uç da
/// `admin,superAdmin` istiyor ve **kapsamlı**: `admin` yalnız kendi şirketinin
/// satırını görür ve yazar; kapsam dışı şirket gövdeye konursa API isteğin
/// **tamamını** 404 ile reddeder.
abstract class CreditLimitRepository {
  /// `GET /api/users/{userId}/credit-limits`
  ///
  /// Yalnız kapsamdaki şirketler döner. Kredisi olmayan şirket de listede
  /// gelir (`hasRow == false`).
  Future<List<UserCreditLimit>> getUserLimits(String userId);

  /// `PUT /api/users/{userId}/credit-limits` — topluca kaydeder.
  /// Listede olmayan şirkete dokunulmaz; `remove: true` gönderilen şirketin
  /// satırı **silinir**.
  Future<List<UserCreditLimit>> saveUserLimits(
    String userId,
    List<UserCreditLimitItem> limits,
  );
}
