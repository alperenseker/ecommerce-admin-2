import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:get/get.dart';

import '../../../features/personalization/models/bank_details_model.dart';
import 'bank_details_repository.dart';

class ApiBankDetailsRepository extends TApiRepositoryController<BankDetailsModel>
    implements BankDetailsRepository {
  static ApiBankDetailsRepository get instance => Get.find();

  ApiBankDetailsRepository()
      : super(
          fromJson: (json) => BankDetailsModel.fromJson(json),
          toJson: (item) => item.toJson(),
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'bank-details';

  /// Admin needs inactive records too. This endpoint responds with
  /// lowercase `success`/`data` keys, unlike the PascalCase base handlers.
  @override
  Future<List<BankDetailsModel>> fetchAllItems() async {
    try {
      final response = await dio.get(getEndpoint(), queryParameters: {'includeInactive': true});

      if (response.data['success'] == true) {
        final List<dynamic> dataList = response.data['data'] as List<dynamic>;
        return dataList.map((json) => fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw response.data['message'] ?? 'Failed to fetch bank details';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<String> addItem(BankDetailsModel item) async {
    try {
      final response = await dio.post(getEndpoint(), data: toJson(item));

      if (response.data['success'] == true) {
        final data = response.data['data'];
        return data is Map<String, dynamic> ? (data['bankDetailId'] ?? data['BankDetailId'] ?? '').toString() : '';
      } else {
        throw response.data['message'] ?? 'Failed to add bank details';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Faz 31-EK — hesabı **kalıcı olarak** siler.
  ///
  /// Taban sınıfın `deleteItem`'i PascalCase `Success` bekliyor; bu uç
  /// lowercase `success` döndürüyor (listeleme/ekleme gibi) — o yüzden
  /// eziliyor.
  ///
  /// ⚠️ Uç iki durumda **409** dönebilir ve mesajı kullanıcıya gösterilmeli:
  /// ödeme modu havaleyken bir şirketin **son aktif** hesabı silinemiyor.
  /// Kapsam dışı satırda **404** gelir (Fores admini Foral'ınkini silemez).
  @override
  Future<void> deleteItem(BankDetailsModel item) async {
    try {
      final response = await dio.delete('${getEndpoint()}/${getId(item)}');

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to delete bank details';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// There is no PATCH for this endpoint; PUT expects the full body incl. IsActive.
  @override
  Future<void> updateItem(BankDetailsModel item) async {
    try {
      final response = await dio.put('${getEndpoint()}/${getId(item)}', data: toJson(item));

      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to update bank details';
      }
    } catch (e) {
      throw handleException(e);
    }
  }
}
