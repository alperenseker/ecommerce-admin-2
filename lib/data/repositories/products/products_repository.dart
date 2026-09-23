import 'dart:typed_data';

import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';

import '../../../features/product_management/models/product_import_result_model.dart';
import '../../../features/product_management/models/product_model.dart';

abstract class ProductRepository
    implements TBaseRepositoryController<ProductModel> {
  /// Panelin ürün listesi — **yönetim bağlamında** (`admin=true`) okunur,
  /// yani kapsam sunucuda uygulanır (Faz 20/23). [erpSource] yalnız
  /// superAdmin'in üst çubuk süzgeci; kapsamın yerine geçmez.
  @override
  Future<List<ProductModel>> fetchAllItems({String? erpSource});

  Future<List<ProductModel>> getAllRetailerProducts(String retailerId);
  Future<List<ProductModel>> searchProducts(String query);

  /// **Tek şirketin** ürünleri arasında arama (Faz 22).
  ///
  /// Sipariş düzenleme ekranındaki ürün seçicisi bunu kullanıyor: bir siparişe
  /// yalnız o siparişin şirketinin ürünü eklenebilir (API zaten reddediyor —
  /// Faz 17; panel de göstermiyor). [erpSource] kod ya da kimlik olabilir.
  /// Kapsam dışı şirket istenirse API **404** döner.
  /// [userId] verilirse fiyat **o müşteriye** göre çözülür (sipariş düzenlerken
  /// admin kendi fiyat listesini değil müşterininkini görmeli).
  Future<List<ProductModel>> searchProductsByErpSource(
    String query,
    String erpSource, {
    String? userId,
    int limit = 20,
  });
  Future<List<ProductModel>> fetchPaginatedItemsWithPageAndLimit(
      int page, int limit);

  /// **Toplu düzenleme için Excel indirir.**
  ///
  /// Dosyayı sunucu üretiyor: açılır liste, kilitli sütun ve gizli sayfalar
  /// panelde yapılamıyor, üstelik kapsam ile kategori listesi zaten orada.
  /// [labels] panelin kendi çevirileridir — sunucuda ikinci bir çeviri tablosu
  /// tutmamak için başlıklar buradan gidiyor.
  Future<ProductExportFile> exportExcel(
    ProductExportFilter filter, {
    required Map<String, String> labels,
    required String sheetName,
  });

  /// **Düzenlenmiş Excel'i yükler.**
  ///
  /// [dryRun] açıkken sunucu hiçbir şey yazmaz, yalnız ne olacağını raporlar.
  /// Panel önce bunu çağırıp kullanıcıya gösteriyor, onay gelirse `false` ile
  /// tekrar çağırıyor.
  Future<ProductImportResult> importExcel(
    Uint8List bytes,
    String fileName, {
    required bool dryRun,
  });
}
