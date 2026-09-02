import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import '../../../features/personalization/models/user_model.dart';
import '../../../features/product_management/models/order_model.dart';

abstract class UserRepository implements TBaseRepositoryController<UserModel> {
  Future<List<OrderModel>> fetchUserOrders(String userId);
  Future<void> registerAdmin(UserModel user);
  Future<void> updateUserPoints(String userId, int pointsToAdd);
  Future<List<UserModel>> fetchFilteredPaginatedItems({
    required int limit,
    Map<String, dynamic>? isEqualTo,
    Map<String, dynamic>? isNotEqualTo,
    Map<String, Iterable<Object?>?>? arrayContainsAny,
    Map<String, Iterable<Object?>?>? whereIn,
    Map<String, bool>? isNull,
  });
}
