import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../features/product_management/models/variant_group_model.dart';
import '../../abstract/dio_client.dart';
import 'variant_groups_repository.dart';

/// REST implementation of [VariantGroupsRepository].
///
/// Unlike the PascalCase base handlers, api/variant-groups responds with
/// lowercase `success`/`data`/`message` keys (same as bank-details).
class ApiVariantGroupsRepository implements VariantGroupsRepository {
  static ApiVariantGroupsRepository get instance => Get.find();

  final Dio dio = DioClient.instance;

  String get _endpoint => 'variant-groups';

  @override
  Future<List<VariantGroupModel>> fetchAllGroups() async {
    try {
      const pageSize = 200;
      var page = 1;
      final groups = <VariantGroupModel>[];

      // Loop server pages until every group is collected (hard cap as a guard).
      while (page <= 50) {
        final response = await dio.get(
          _endpoint,
          queryParameters: {'page': page, 'pageSize': pageSize},
        );

        if (response.data['success'] != true) {
          throw response.data['message'] ?? 'Failed to fetch variant groups';
        }

        final List<dynamic> dataList = response.data['data'] as List<dynamic>;
        groups.addAll(
            dataList.map((json) => VariantGroupModel.fromJson(json as Map<String, dynamic>)));

        final totalCount = response.data['totalCount'] ?? 0;
        if (dataList.isEmpty || groups.length >= totalCount) break;
        page++;
      }

      return groups;
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<List<VariantGroupMemberModel>> fetchGroupMembers(String parentProductId) async {
    try {
      final response = await dio.get('$_endpoint/$parentProductId');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to fetch group members';
      }

      final data = response.data['data'] as Map<String, dynamic>;
      final List<dynamic> members = data['members'] as List<dynamic>;
      final groupSource = data['erpSource'] as String?;

      // Grubun şirketi yanıtın kökünde geliyor (Faz 23); üye satırlarına da
      // yazıyoruz ki parent bulunamasa bile seçici şirketi bilebilsin.
      return members
          .map((json) => VariantGroupMemberModel.fromJson({
                ...json as Map<String, dynamic>,
                if (json['erpSource'] == null && groupSource != null)
                  'erpSource': groupSource,
              }))
          .toList();
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> createGroup(
      {required String parentProductId, required List<String> productIds}) async {
    try {
      final response = await dio.post(_endpoint, data: {
        'parentProductId': parentProductId,
        'productIds': productIds,
      });

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to create variant group';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> addMembers(
      {required String parentProductId, required List<String> productIds}) async {
    try {
      final response = await dio.post('$_endpoint/$parentProductId/products', data: {
        'productIds': productIds,
      });

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to add members';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> removeMember(
      {required String parentProductId, required String productId}) async {
    try {
      final response = await dio.delete('$_endpoint/$parentProductId/products/$productId');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to remove member';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> changeParent(
      {required String parentProductId, required String newParentProductId}) async {
    try {
      final response = await dio.put('$_endpoint/$parentProductId', data: {
        'newParentProductId': newParentProductId,
      });

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to change parent';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> updateSortOrders(
      {required String parentProductId, required Map<String, int> sortOrders}) async {
    try {
      final response = await dio.put('$_endpoint/$parentProductId', data: {
        'members': sortOrders.entries
            .map((entry) => {'productId': entry.key, 'sortOrder': entry.value})
            .toList(),
      });

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update sort order';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> dissolveGroup(String parentProductId) async {
    try {
      final response = await dio.delete('$_endpoint/$parentProductId');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to dissolve group';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<List<VariantExclusionModel>> fetchExclusions() async {
    try {
      final response = await dio.get('$_endpoint/exclusions');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to fetch exclusions';
      }

      final List<dynamic> dataList = response.data['data'] as List<dynamic>;
      return dataList
          .map((json) => VariantExclusionModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<void> removeExclusion(String productId) async {
    try {
      final response = await dio.delete('$_endpoint/exclusions/$productId');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to remove exclusion';
      }
    } catch (e) {
      throw _handleException(e);
    }
  }

  /// Product search for the picker dialogs.
  /// GET api/products responds with PascalCase keys, unlike variant-groups.
  @override
  Future<List<VariantProductPickModel>> searchProducts(String query,
      {String? erpSource}) async {
    try {
      // No isActive filter on purpose: 1C-synced products are mostly drafts
      // (isactive=false) and variants must be groupable regardless of publish
      // state. Filtering to active-only would hide almost every sibling.
      //
      // Faz 23 — `admin=true`: kapsam sunucuda uygulanıyor (Faz 20), yoksa
      // seçici kapsam dışı ürünleri de listelerdi. `erpSource` ise grubun
      // şirketi: varyant grubu tek şirketli, karışık grup API'de 400 döner.
      final response = await dio.get(
        'products',
        queryParameters: {
          'search': query,
          'pageSize': 50,
          'admin': true,
          if (erpSource != null && erpSource.isNotEmpty) 'erpSource': erpSource,
        },
      );

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to search products';
      }

      final List<dynamic> dataList = response.data['Data'] ?? [];
      return dataList
          .map((json) => VariantProductPickModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw _handleException(e);
    }
  }

  String _handleException(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        // Both lowercase (variant-groups) and PascalCase (products) envelopes
        final message = data['message'] ?? data['Message'];
        if (message != null) return message.toString();
      }
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timeout. Please check your internet connection.';
        case DioExceptionType.connectionError:
          return 'No internet connection. Please check your network.';
        default:
          return 'Request failed with status code: ${e.response?.statusCode}';
      }
    } else if (e is String) {
      return e;
    }
    return 'Something went wrong. Please try again';
  }
}
