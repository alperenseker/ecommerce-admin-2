import 'package:get/get.dart';

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/bank_details/bank_details_repository.dart';
import '../../../erp_management/controllers/app_scope_controller.dart';
import '../../models/bank_details_model.dart';

class BankDetailsController extends TBaseTableController<BankDetailsModel> {
  static BankDetailsController get instance => Get.find();

  // Inject the repository
  final BankDetailsRepository bankDetailsRepository = Get.find<BankDetailsRepository>();

  @override
  Future<List<BankDetailsModel>> fetchItems() async {
    // To make sure add more items button is not visible (allFetchedItems < limit)
    limit.value = 10000000;
    final items = await bankDetailsRepository.getAllItems();
    // Faz 31 — önce ŞİRKETE göre: K29.4-b her satırı her şirkete kopyaladığı
    // için superAdmin aynı IBAN'ı üç kez görüyor; şirkete göre gruplanmazsa
    // liste okunmaz oluyor. Şirketsiz satırlar (yalnız superAdmin görür) sona.
    items.sort((a, b) {
      final byCompany = _companyKey(a).compareTo(_companyKey(b));
      return byCompany != 0 ? byCompany : a.sortOrder.compareTo(b.sortOrder);
    });
    return items;
  }

  /// Sıralama anahtarı: şirketin adı. Şirketsiz satır **sona** düşsün diye
  /// ondan büyük bir dizgi ('~') kullanılıyor.
  ///
  /// Yeni eklenen satırda `erpSourceName` henüz yok (POST yanıtı yalnız
  /// kimliği döndürüyor); o durumda ad kapsam listesinden çözülüyor, yoksa
  /// satır listeyi tazeleyene kadar yanlış yere düşerdi.
  String _companyKey(BankDetailsModel item) {
    var name = item.erpSourceName ?? item.erpSourceCode ?? '';
    if (name.isEmpty) name = AppScopeController.instance.sourceName(item.erpSourceId);
    return name.isEmpty ? '~' : name.toLowerCase();
  }

  @override
  bool containsSearchQuery(BankDetailsModel item, String query) {
    final lowerQuery = query.toLowerCase();
    return item.bankName.toLowerCase().contains(lowerQuery) ||
        item.iban.toLowerCase().contains(lowerQuery) ||
        item.beneficiaryName.toLowerCase().contains(lowerQuery) ||
        // Şirket adı/kodu da aranabilsin: üç şirketin kopya satırları
        // arasında doğru olanı bulmanın en hızlı yolu bu.
        (item.erpSourceName ?? '').toLowerCase().contains(lowerQuery) ||
        (item.erpSourceCode ?? '').toLowerCase().contains(lowerQuery);
  }

  /// Sorting related code
  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending, (BankDetailsModel item) => item.bankName.toLowerCase());
  }

  @override
  Future<BankDetailsModel?> updateStatusToggleSwitch(bool toggle, BankDetailsModel item) async {
    if (item.isActive == toggle) return null;

    item.isActive = toggle;
    // No PATCH on this endpoint; PUT requires the full record body.
    await bankDetailsRepository.updateItemRecord(item);
    return item;
  }

  @override
  Future<BankDetailsModel?> updateFeaturedToggleSwitch(bool toggle, BankDetailsModel item) async {
    return null;
  }

  /// Faz 31-EK — hesabı **kalıcı olarak** siler (`DELETE /api/bank-details/{id}`).
  ///
  /// ⚠️ Gündelik iş için doğru yol **pasifleştirmedir** (satırdaki aktiflik
  /// anahtarı): kayıt saklanır, müşteri görmez, gerekirse geri açılır. Silme
  /// **geri alınamaz** ve satırın hiç olmaması gereken durumlar içindir.
  /// Onay penceresi `confirmAndDeleteItem` ile taban sınıftan geliyor.
  @override
  Future<void> deleteItem(BankDetailsModel item) async {
    await bankDetailsRepository.deleteItemRecord(item);
  }
}
