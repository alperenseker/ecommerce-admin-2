import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/user/user_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/user_model.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/models/order_model.dart';
import 'package:cwt_ecommerce_admin_panel/utils/constants/enums.dart';
import 'package:get/get.dart';

class ApiUserRepository extends TApiRepositoryController<UserModel>
    implements UserRepository {
  
  static ApiUserRepository get instance => Get.find();
  
  ApiUserRepository() : super(
    fromJson: (json) => UserModel.fromJson(json['userId'] ?? json['id'] ?? '', json),
    toJson: (user) => user.toJson(),
    getId: (user) => user.id,
  );

  @override
  String getEndpoint() => 'users';

  // Pagination state (Firebase benzeri davranış için)
  int _currentOffset = 0;
  Map<String, dynamic>? _lastFilterParams;

  /// Yeni kullanıcı ekle (Admin registration)
  @override
  Future<String> addItem(UserModel item) async {
    try {
      final response = await dio.post(
        'auth/register',
        data: {
          'name': item.firstName,
          'surname': item.lastName,
          'email': item.email,
          'phone': item.phoneNumber,
          'profileImage': item.profilePicture,
          'password': 'TempPass123!', // Default password
        },
      );

      if (response.data['success'] == true) {
        final userId = response.data['userId'];
        print('✅ [UserRepository] User created: $userId');
        return userId;
      } else {
        print('❌ [UserRepository] API returned success=false');
        print('💬 Message: ${response.data['message']}');
        throw response.data['message'] ?? 'Failed to create user';
      }
    } catch (e) {
      print('💥 [UserRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Tüm kullanıcıları getir
  @override
  Future<List<UserModel>> fetchAllItems() async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'limit': 1000,
          'role': AppRole.user.name, 
        },
      );

      if (response.data['success'] == true) {
        final List<dynamic> usersJson = response.data['data'] ?? [];
        print('✅ [UserRepository] Users fetched: ${usersJson.length} items');
        return usersJson
            .map((json) => UserModel.fromJson(json['userId'], json))
            .toList();
      } else {
        print('❌ [UserRepository] API returned success=false');
        throw response.data['message'] ?? 'Failed to fetch users';
      }
    } catch (e) {
      print('💥 [UserRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Tek kullanıcı getir
  @override
  Future<UserModel> fetchSingleItem(String id) async {
    try {
      final response = await dio.get('${getEndpoint()}/$id');
      
      if (response.data['success'] == true) {
        print('✅ [UserRepository] User fetched: $id');
        return UserModel.fromJson(id, response.data['data']);
      } else {
        throw response.data['message'] ?? 'Failed to fetch user';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kullanıcı güncelle
  @override
  Future<void> updateItem(UserModel item) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/${item.id}',
        data: {
          'name': item.firstName,
          'surname': item.lastName,
          'userName': item.userName,
          'phone': item.phoneNumber,
          'profileImage': item.profilePicture,
          'role': item.role.name,
          'isActive': item.isProfileActive,
          'isEmailVerified': item.isEmailVerified,
          'points': item.points,
          'orderCount': item.orderCount,
          'deviceToken': item.deviceToken,
          'verificationStatus': item.verificationStatus.name,
        },
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update user';
      }
      
      print('✅ [UserRepository] User updated: ${item.id}');
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Belirli alanları güncelle
  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$id/fields',
        data: {'fields': json},
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update fields';
      }
      
      print('✅ [UserRepository] Fields updated for user: $id');
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kullanıcı sil
  @override
  Future<void> deleteItem(UserModel item) async {
    try {
      final response = await dio.delete('${getEndpoint()}/${item.id}');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to delete user';
      }
      
      print('✅ [UserRepository] User deleted: ${item.id}');
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kullanıcının siparişlerini getir
  @override
  Future<List<OrderModel>> fetchUserOrders(String userId) async {
    try {
      final response = await dio.get('order/user/$userId');
      
      if (response.data['Success'] == true || response.data['success'] == true) {
        final List<dynamic> ordersJson = response.data['Data'] ?? response.data['data'] ?? [];
        //print('🎉 [UserRepository] User orders fetched: ${ordersJson.length} items for user: $userId');
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? response.data['message'] ?? 'Failed to fetch user orders';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Admin kaydı
  @override
  Future<void> registerAdmin(UserModel user) async {
    try {
      final response = await dio.post(
        'auth/register',
        data: {
          'name': user.firstName,
          'surname': user.lastName,
          'email': user.email,
          'phone': user.phoneNumber,
          'profileImage': user.profilePicture,
          'password': 'AdminPass123!', // Admin için özel default password
        },
      );

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to register admin';
      }

      // Role'ü admin olarak güncelle
      final userId = response.data['userId'];
      await updateSingleField(userId, {'role': 'admin'});
      
      print('✅ [UserRepository] Admin registered: $userId');
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kullanıcı puanlarını güncelle
  @override
  Future<void> updateUserPoints(String userId, int pointsToAdd) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$userId/points',
        data: {'pointsToAdd': pointsToAdd},
      );

      if (response.data['success'] == true) {
        final newPoints = response.data['newPoints'];
        print('✅ [UserRepository] Points updated for user: $userId (new: $newPoints)');
      } else {
        throw response.data['message'] ?? 'Failed to update points';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Filtrelenmiş ve sayfalanmış kullanıcıları getir
  /// Firebase-style filters -> SQL query parameters'a dönüştürülür
  @override
  Future<List<UserModel>> fetchFilteredPaginatedItems({
    required int limit,
    Map<String, dynamic>? isEqualTo,
    Map<String, dynamic>? isNotEqualTo,
    Map<String, Iterable<Object?>?>? arrayContainsAny,
    Map<String, Iterable<Object?>?>? whereIn,
    Map<String, bool>? isNull,
  }) async {
    try {
      // Yeni filtreleme başlıyorsa offset'i sıfırla
      final currentFilterParams = {
        'isEqualTo': isEqualTo,
        'isNotEqualTo': isNotEqualTo,
        'arrayContainsAny': arrayContainsAny,
        'whereIn': whereIn,
        'isNull': isNull,
      };
      
      if (_lastFilterParams.toString() != currentFilterParams.toString()) {
        _currentOffset = 0;
        _lastFilterParams = currentFilterParams;
      }

      final queryParams = <String, dynamic>{
        'limit': limit,
        'offset': _currentOffset,
      };

      // isEqualTo -> SQL WHERE field = value
      isEqualTo?.forEach((field, value) {
        queryParams[field] = value;
      });

      // isNotEqualTo -> Backend'de WHERE field != value olarak handle edilmeli
      if (isNotEqualTo != null && isNotEqualTo.isNotEmpty) {
        queryParams['notEqual'] = isNotEqualTo.entries
            .map((e) => '${e.key}:${e.value}')
            .join(',');
      }

      // arrayContainsAny -> reviewedProducts gibi array field'lar için
      // Backend'de WHERE field @> ARRAY['value1', 'value2'] şeklinde
      if (arrayContainsAny != null && arrayContainsAny.isNotEmpty) {
        arrayContainsAny.forEach((field, values) {
          if (values != null) {
            queryParams['arrayContains_$field'] = values.join(',');
          }
        });
      }

      // whereIn -> SQL WHERE field IN (value1, value2, ...)
      if (whereIn != null && whereIn.isNotEmpty) {
        whereIn.forEach((field, values) {
          if (values != null) {
            queryParams['in_$field'] = values.join(',');
          }
        });
      }

      // isNull -> SQL WHERE field IS NULL / IS NOT NULL
      if (isNull != null && isNull.isNotEmpty) {
        isNull.forEach((field, value) {
          queryParams['null_$field'] = value;
        });
      }

      print('🔍 [UserRepository] Fetching filtered users with params: $queryParams');

      final response = await dio.get(
        '${getEndpoint()}/filtered',
        queryParameters: queryParams,
      );

      if (response.data['success'] == true) {
        final List<dynamic> usersJson = response.data['data'] ?? [];
        
        // Offset'i güncelle (pagination için)
        if (usersJson.isNotEmpty) {
          _currentOffset += usersJson.length;
        }
        
        print('🎉 [UserRepository] Filtered users fetched: ${usersJson.length} items');
        print('📍 [UserRepository] Current offset: $_currentOffset');
        
        return usersJson
            .map((json) => UserModel.fromJson(json['userId'], json))
            .toList();
      } else {
        throw response.data['message'] ?? 'Failed to fetch filtered users';
      }
    } catch (e) {
      print('💥 [UserRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Pagination'ı sıfırla (yeni arama yapılacaksa)
  void resetPagination() {
    _currentOffset = 0;
    _lastFilterParams = null;
    print('🔄 [UserRepository] Pagination reset');
  }

  /// Email ile kullanıcı ara
  Future<List<UserModel>> searchByEmail(String email) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/search/by-email',
        queryParameters: {'email': email},
      );

      if (response.data['success'] == true) {
        final List<dynamic> usersJson = response.data['data'] ?? [];
        print('🔍 [UserRepository] Users found by email: ${usersJson.length}');
        return usersJson
            .map((json) => UserModel.fromJson(json['userId'], json))
            .toList();
      } else {
        throw response.data['message'] ?? 'Failed to search users by email';
      }
    } catch (e) {
      throw handleException(e);
    }
  }
}