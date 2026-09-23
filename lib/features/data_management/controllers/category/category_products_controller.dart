import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../utils/constants/enums.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../../product_management/controllers/product/product_controller.dart';
import '../../../product_management/models/product_model.dart';
import '../../../role_management/controllers/role/role_controller.dart';
import '../../models/category_model.dart';
import 'category_controller.dart';

/// Kategori seçip içindeki ürünleri görme, kategoriye hızlı ürün ekleme ve
/// kategoriden çıkarma ekranının controller'ı.
///
/// Ürünün **tek** kategorisi var (`categoryId`): eklemek ürünü bu kategoriye
/// taşımak, çıkarmak kategorisini boşaltmak demek. Kategori ve ürün listeleri
/// mevcut controller'lardan okunuyor, ayrı istek atılmıyor.
class CategoryProductsController extends GetxController {
  static CategoryProductsController get instance => Get.find();

  final categoryController = Get.put(CategoryController());
  final productController = Get.put(ProductController());

  final selectedCategoryId = ''.obs;
  final includeSubcategories = false.obs;
  final categoryQuery = ''.obs;
  final productQuery = ''.obs;
  final expandedIds = <String>{}.obs;

  /// Kategorisi güncellenmekte olan ürünler (satır yükleyicisi, çift tık).
  final busyProductIds = <String>{}.obs;
  final isAdding = false.obs;

  /// Aynı anda gönderilen güncelleme sayısı. Her güncelleme ürünü önce
  /// çekip sonra PUT atıyor; sunucuyu boğmamak için küçük tutuldu.
  static const _batchSize = 4;

  @override
  void onInit() {
    super.onInit();
    selectedCategoryId.value = Get.parameters['id'] ?? '';

    // Kategoriler tablosundan bir kategoriyle gelindiyse ağaçta görünsün.
    if (selectedCategoryId.value.isNotEmpty) {
      if (categoryController.allItems.isNotEmpty) {
        _expandAncestors(selectedCategoryId.value);
      } else {
        once(categoryController.allItems, (_) => _expandAncestors(selectedCategoryId.value));
      }
    }
  }

  bool get canEditProducts => RoleController.instance.checkUserPermission(Permission.updateProducts);

  bool get isLoading => categoryController.isLoading.value || productController.isLoading.value;

  CategoryModel? get selectedCategory => categoryById(selectedCategoryId.value);

  CategoryModel? categoryById(String? id) {
    if (id == null || id.isEmpty) return null;
    return categoryController.allItems.firstWhereOrNull((c) => c.id == id);
  }

  List<CategoryModel> childrenOf(String parentId) =>
      categoryController.allItems.where((c) => c.parentId == parentId).toList();

  void selectCategory(String id) {
    selectedCategoryId.value = id;
    productQuery.value = '';
  }

  void toggleExpanded(String id) {
    if (!expandedIds.remove(id)) expandedIds.add(id);
  }

  void _expandAncestors(String id) {
    var current = categoryById(id);
    // Döngüsel veriye karşı derinlik sınırı.
    for (var depth = 0; current != null && current.parentId.isNotEmpty && depth < 20; depth++) {
      expandedIds.add(current.parentId);
      current = categoryById(current.parentId);
    }
  }

  /// Kategorinin ve tüm alt kategorilerinin id'leri.
  Set<String> _withDescendants(String rootId) {
    final ids = <String>{rootId};
    final queue = [rootId];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      for (final child in categoryController.allItems.where((c) => c.parentId == id)) {
        if (ids.add(child.id)) queue.add(child.id);
      }
    }
    return ids;
  }

  /// Ekran yalnız **sitede yayında olan** ürünleri yönetir: listede, ağaçtaki
  /// sayılarda ve ekleme penceresinde hep bu liste kullanılıyor. Kural
  /// ürünler sayfasının "Published" sekmesiyle aynı.
  List<ProductModel> get _publishedProducts =>
      productController.allItems.where(ProductController.isPublished).toList();

  /// Her kategoriye doğrudan bağlı ürün sayısı (ağaçtaki rozetler).
  Map<String, int> get directProductCounts {
    final counts = <String, int>{};
    for (final product in _publishedProducts) {
      final id = product.categoryId;
      if (id != null && id.isNotEmpty) counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  /// Ağaç araması: adı eşleşen kategoriler, düz liste.
  List<CategoryModel> get categorySearchResults {
    final query = categoryQuery.value.trim().toLowerCase();
    return categoryController.allItems.where((c) => c.name.toLowerCase().contains(query)).toList();
  }

  /// "Üst › Alt" biçiminde kategori yolu (arama sonuçları ve ürün satırları).
  String categoryPath(CategoryModel category) {
    final names = <String>[category.name];
    var current = category;
    for (var depth = 0; current.parentId.isNotEmpty && depth < 20; depth++) {
      final parent = categoryById(current.parentId);
      if (parent == null) break;
      names.insert(0, parent.name);
      current = parent;
    }
    return names.join(' › ');
  }

  List<ProductModel> get productsInCategory {
    final id = selectedCategoryId.value;
    if (id.isEmpty) return [];

    final ids = includeSubcategories.value ? _withDescendants(id) : {id};
    final query = productQuery.value.trim().toLowerCase();
    return _publishedProducts
        .where((p) => ids.contains(p.categoryId) && (query.isEmpty || _matches(p, query)))
        .toList();
  }

  /// Kategorinin şirketi. Alt kategoride boşsa üst zincirden devralınır;
  /// kökte de boşsa **ortak** kategoridir.
  String _companyCodeOf(CategoryModel category) {
    CategoryModel? current = category;
    for (var depth = 0; current != null && depth < 20; depth++) {
      if (current.erpSourceCode.isNotEmpty) return current.erpSourceCode.toLowerCase();
      current = categoryById(current.parentId);
    }
    return '';
  }

  /// Hızlı ekleme adayları: bu kategoride olmayan ve kategoriyle aynı
  /// şirketten ürünler. Ürün formundaki seçiciyle aynı kural
  /// (`CategoryController.rootCategoriesFor`): başka şirketin dalına atama
  /// API'de 400 döner. Şirketi boş ürün her dala atanabilir.
  List<ProductModel> addCandidates({required String query, required bool onlyUncategorized}) {
    final category = selectedCategory;
    if (category == null) return [];

    final company = _companyCodeOf(category);
    final lowerQuery = query.trim().toLowerCase();

    return _publishedProducts.where((p) {
      if (p.categoryId == category.id) return false;
      if (onlyUncategorized && (p.categoryId ?? '').isNotEmpty) return false;
      final productCompany = (p.erpSource ?? '').toLowerCase();
      if (company.isNotEmpty && productCompany.isNotEmpty && productCompany != company) return false;
      return lowerQuery.isEmpty || _matches(p, lowerQuery);
    }).toList();
  }

  bool _matches(ProductModel product, String lowerQuery) =>
      product.title.toLowerCase().contains(lowerQuery) ||
      (product.sku ?? '').toLowerCase().contains(lowerQuery) ||
      (product.erpProductId ?? '').toLowerCase().contains(lowerQuery) ||
      (product.barcode ?? '').toLowerCase().contains(lowerQuery);

  Future<void> addProducts(List<ProductModel> products) async {
    final category = selectedCategory;
    if (category == null || products.isEmpty || isAdding.value) return;

    try {
      isAdding.value = true;
      final errors = <String>[];
      for (var i = 0; i < products.length; i += _batchSize) {
        final batch = products.skip(i).take(_batchSize);
        final results = await Future.wait(batch.map((p) => _setCategory(p, category.id)));
        errors.addAll(results.whereType<String>());
      }

      final added = products.length - errors.length;
      if (added > 0) {
        TLoaders.successSnackBar(
          title: TTexts.success.tr,
          message: TTexts.categoryProductsAdded.trParams({'count': '$added'}),
        );
      }
      if (errors.isNotEmpty) _showFailure(errors);
    } finally {
      isAdding.value = false;
    }
  }

  Future<void> removeProduct(ProductModel product) async {
    final error = await _setCategory(product, '');
    if (error == null) {
      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: TTexts.categoryProductsRemoved.trParams({'product': product.title}),
      );
    } else {
      _showFailure([error]);
    }
  }

  /// Ürünün kategorisini değiştirir; başarıda null, hatada mesaj döner.
  ///
  /// `updateSingleItemRecord` yalnız bu tek alanı gönderiyor (kısmi PUT).
  /// Liste modelini olduğu gibi göndermek yanlış olurdu: listede eksik gelen
  /// alanlar (açıklama gibi) PUT'ta boş gidip silinirdi.
  Future<String?> _setCategory(ProductModel product, String categoryId) async {
    if (busyProductIds.contains(product.id)) return null;

    busyProductIds.add(product.id);
    try {
      await productController.productRepository.updateSingleItemRecord(product.id, {'CategoryId': categoryId});
      product.categoryId = categoryId;
      productController.updateItemFromLists(product);
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      busyProductIds.remove(product.id);
    }
  }

  void _showFailure(List<String> errors) {
    TLoaders.errorSnackBar(
      title: TTexts.ohSnap.tr,
      message: TTexts.categoryProductsFailed.trParams({'count': '${errors.length}', 'error': errors.first}),
    );
  }

  Future<void> refreshData() async {
    await Future.wait([categoryController.refreshData(), productController.refreshData()]);
  }
}
