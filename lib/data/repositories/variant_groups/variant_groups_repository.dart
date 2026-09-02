import '../../../features/product_management/models/variant_group_model.dart';

/// Repository contract for the Variant Groups admin feature (api/variant-groups).
abstract class VariantGroupsRepository {
  /// Fetches ALL variant groups (loops server pages internally).
  Future<List<VariantGroupModel>> fetchAllGroups();

  /// Fetches the members of a single group.
  Future<List<VariantGroupMemberModel>> fetchGroupMembers(String parentProductId);

  /// Creates a manual group. [productIds] may or may not include the parent.
  Future<void> createGroup({required String parentProductId, required List<String> productIds});

  /// Adds members to an existing group (moves them from other groups if needed).
  Future<void> addMembers({required String parentProductId, required List<String> productIds});

  /// Removes a member from the group and excludes it from auto-grouping.
  Future<void> removeMember({required String parentProductId, required String productId});

  /// Promotes an existing member to be the group parent.
  Future<void> changeParent({required String parentProductId, required String newParentProductId});

  /// Persists new sort orders for the group members.
  Future<void> updateSortOrders({required String parentProductId, required Map<String, int> sortOrders});

  /// Dissolves the whole group; all members become excluded from auto-grouping.
  Future<void> dissolveGroup(String parentProductId);

  /// Products excluded from automatic grouping.
  Future<List<VariantExclusionModel>> fetchExclusions();

  /// Removes the exclusion so the product can be auto-grouped again.
  Future<void> removeExclusion(String productId);

  /// Product search for the member picker dialogs (GET api/products).
  /// Ürün seçicisi (grup kurma / üye ekleme).
  ///
  /// `admin=true` ile **yönetim bağlamında** aranır, yani kapsam sunucuda
  /// uygulanır (Faz 20/23). [erpSource] verilirse arama o şirkete daraltılır:
  /// varyant grubu **tek şirketlidir**, karışık grup API'de 400 döner.
  Future<List<VariantProductPickModel>> searchProducts(String query, {String? erpSource});
}
