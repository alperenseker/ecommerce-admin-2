import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/models/address_model.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

import 'address_repository.dart';

class ApiAddressRepository extends TApiRepositoryController<AddressModel>
    implements AddressRepository {

  static ApiAddressRepository get instance => Get.find();

  ApiAddressRepository()
      : super(
          fromJson: (json) => AddressModel.fromJson(json),
          toJson: (address) => address.toJson(),
          getId: (address) => address.id,
        );

  @override
  String getEndpoint() => 'address';

  /// Kullanıcıya ait tüm adresleri getir
  @override
  Future<List<AddressModel>> fetchUserAddresses(String userId) async {
    try {
      print('🌐 [AddressRepository] Fetching addresses for userId: $userId');
      final response = await dio.get('${getEndpoint()}/user/$userId');

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;
        print('📍 [AddressRepository] Fetched ${dataList.length} addresses');
        return dataList
            .map((json) => AddressModel.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch addresses';
      }
    } on DioException catch (e) {
      print('❌ [AddressRepository] DioException: $e');
      throw handleException(e);
    } catch (e) {
      print('❌ [AddressRepository] Exception: $e');
      throw handleException(e);
    }
  }

  /// Tek bir adresi getir
  @override
  Future<AddressModel> fetchSingleAddress(String addressId) async {
    try {
      final response = await dio.get('${getEndpoint()}/$addressId');

      if (response.data['Success'] == true) {
        return AddressModel.fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        throw response.data['Message'] ?? 'Failed to fetch address';
      }
    } on DioException catch (e) {
      throw handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Yeni adres oluştur
  @override
  Future<AddressModel> createAddress(AddressModel address) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: address.toJson(),
      );

      if (response.data['Success'] == true) {
        print('✅ [AddressRepository] Address created successfully');
        return AddressModel.fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        throw response.data['Message'] ?? 'Failed to create address';
      }
    } on DioException catch (e) {
      throw handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Mevcut adresi güncelle
  @override
  Future<AddressModel> updateAddress(AddressModel address) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/${address.id}',
        data: address.toJson(),
      );

      if (response.data['Success'] == true) {
        print('✅ [AddressRepository] Address updated successfully');
        return AddressModel.fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        throw response.data['Message'] ?? 'Failed to update address';
      }
    } on DioException catch (e) {
      throw handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Adresi sil (soft delete)
  @override
  Future<bool> deleteAddress(String addressId) async {
    try {
      final response = await dio.delete('${getEndpoint()}/$addressId');

      if (response.data['Success'] == true) {
        print('✅ [AddressRepository] Address deleted successfully');
        return response.data['Data'] ?? true;
      } else {
        throw response.data['Message'] ?? 'Failed to delete address';
      }
    } on DioException catch (e) {
      throw handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Varsayılan adresi ayarla
  @override
  Future<AddressModel> setDefaultAddress(String addressId) async {
    try {
      final response = await dio.put('${getEndpoint()}/$addressId/set-default');

      if (response.data['Success'] == true) {
        print('✅ [AddressRepository] Default address set successfully');
        return AddressModel.fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        throw response.data['Message'] ?? 'Failed to set default address';
      }
    } on DioException catch (e) {
      throw handleException(e);
    } catch (e) {
      throw handleException(e);
    }
  }
}