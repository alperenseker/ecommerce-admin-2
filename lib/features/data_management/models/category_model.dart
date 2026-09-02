
import 'package:t_utils/t_utils.dart';
import 'brand_model.dart';

class CategoryModel {
  String id;
  String name;
  String imageURL;
  String parentId;
  bool isActive;
  bool isFeatured;
  int priority;
  DateTime? createdAt;
  DateTime? updatedAt;
  int numberOfProducts;
  int viewCount;
  String createdBy;
  String updatedBy;
  List<BrandModel>? brands;

  // From API fields
  String slug;
  String description;
  String parentName;
  int displayOrder;
  // List<CategoryModel> subCategories;

  /// **Kategorinin şirketi** (Faz 20-EK). Kök = şirketin düğümü; alt kategori
  /// şirketini üstünden devralır. Boş = şirkete bağlı olmayan **ortak**
  /// kategori (bugün böyle satır yok) — onu yalnız superAdmin yazar.
  ///
  /// Panel bunu iki yerde kullanıyor: ağaçta şirket rozeti ve ürün formundaki
  /// kategori seçicisinin daraltılması. Yazma kararı **sunucuda**.
  String erpSourceId;
  String erpSourceCode;

  CategoryModel({
    required this.id,
    required this.name,
    this.imageURL = '',
    required this.isActive,
    this.isFeatured = false,
    this.parentId = '',
    this.priority = 1,
    this.createdAt,
    this.updatedAt,
    this.numberOfProducts = 0,
    this.viewCount = 0,
    this.brands,
    this.createdBy = '',
    this.updatedBy = '',

    // From API fields
    this.slug = '',
    this.description = '',
    this.parentName = '',
    this.displayOrder = 0,
    this.erpSourceId = '',
    this.erpSourceCode = '',
    // this.subCategories = const [],
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'Name': name,
      'Slug': slug,
      'Description': description,
      'DisplayOrder': displayOrder,
      'IsActive': isActive,
    };

    // Only include ParentId if it's not null or empty
    if (parentId.isNotEmpty) {
      data['ParentId'] = int.tryParse(parentId);
    }

    return data;
  }

  /// **Kök kategori** = şirketin düğümü. `admin` bunu ne düzenleyebilir ne
  /// silebilir (Faz 20-EK; API 403 döner), yeni kök yalnız superAdmin açar.
  bool get isRoot => parentId.isEmpty;

  String get formattedDate => TFormatter.formatDateAndTime(createdAt);

  String get formattedUpdatedAtDate => TFormatter.formatDateAndTime(updatedAt);

  factory CategoryModel.fromJson(Map<String, dynamic> data) {
    // Helpers for capitalization-safe parsing
    String getString(String lower, String upper) {
      if (data.containsKey(lower)) return data[lower]?.toString() ?? '';
      if (data.containsKey(upper)) return data[upper]?.toString() ?? '';
      return '';
    }

    bool getBool(String lower, String upper, {bool defaultValue = false}) {
      if (data.containsKey(lower)) return data[lower] ?? defaultValue;
      if (data.containsKey(upper)) return data[upper] ?? defaultValue;
      return defaultValue;
    }

    int getInt(String lower, String upper, {int defaultValue = 0}) {
      if (data.containsKey(lower)) return data[lower] ?? defaultValue;
      if (data.containsKey(upper)) return data[upper] ?? defaultValue;
      return defaultValue;
    }

    // Recursive parsing of subcategories
    // List<CategoryModel> parseSubCategories(Map<String, dynamic> data) {
    //   final List<dynamic>? list =
    //       data['subCategories'] ?? data['SubCategories'] as List<dynamic>?;
    //   if (list == null) return [];
    //   return list
    //       .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
    //       .toList();
    // }

    return CategoryModel(
      id: getString('id', 'Id'),
      name: getString('name', 'Name'),
      imageURL: getString('imageURL', 'ImageURL'),
      parentId: getString('parentId', 'ParentId'),
      isFeatured: getBool('isFeatured', 'IsFeatured'),
      isActive: getBool('isActive', 'IsActive', defaultValue: true),
      priority: getInt('priority', 'Priority', defaultValue: 2),
      createdAt: data.containsKey('createdAt') && data['createdAt'] != null
          ? (data['createdAt']).toDate()
          : null,
      updatedAt: data.containsKey('updatedAt') && data['updatedAt'] != null
          ? (data['updatedAt']).toDate()
          : null,
      numberOfProducts: getInt('numberOfProducts', 'NumberOfProducts'),
      viewCount: getInt('viewCount', 'ViewCount'),
      brands: (data['brands'] ?? data['Brands']) != null
          ? ((data['brands'] ?? data['Brands']) as List)
              .map((item) => BrandModel.fromJson(item['id'], item))
              .toList()
          : [],
      createdBy: getString('createdBy', 'CreatedBy'),
      updatedBy: getString('updatedBy', 'UpdatedBy'),
      slug: getString('slug', 'Slug'),
      description: getString('description', 'Description'),
      parentName: getString('parentName', 'ParentName'),
      displayOrder: getInt('displayOrder', 'DisplayOrder'),
      // Faz 20-EK: alanlar null olduğunda JSON'da hiç görünmüyor — o yüzden
      // getString'in boş dize varsayılanı doğru davranış.
      erpSourceId: getString('erpSourceId', 'ErpSourceId'),
      erpSourceCode: getString('erpSourceCode', 'ErpSourceCode'),
      // subCategories: parseSubCategories(data),
    );
  }

  /// Helper function to return an empty CategoryModel
  static CategoryModel empty() => CategoryModel(
      id: '',
      imageURL: '',
      name: '',
      isFeatured: false,
      isActive: false,
      createdBy: '',
      updatedBy: '');

  CategoryModel copyWith({
    String? id,
    String? name,
    String? imageURL,
    String? parentId,
    bool? isActive,
    bool? isFeatured,
    int? priority,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? numberOfProducts,
    int? viewCount,
    List<BrandModel>? brands,
    String? createdBy,
    String? updatedBy,
    String? slug,
    String? description,
    String? parentName,
    int? displayOrder,
    String? erpSourceId,
    String? erpSourceCode,
    // List<CategoryModel>? subCategories,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      imageURL: imageURL ?? this.imageURL,
      parentId: parentId ?? this.parentId,
      isActive: isActive ?? this.isActive,
      isFeatured: isFeatured ?? this.isFeatured,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      numberOfProducts: numberOfProducts ?? this.numberOfProducts,
      viewCount: viewCount ?? this.viewCount,
      brands: brands ?? this.brands,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      parentName: parentName ?? this.parentName,
      displayOrder: displayOrder ?? this.displayOrder,
      // Şirket copyWith'te de korunmalı: liste satırı güncellenince rozet
      // ekrandan kaybolmasın (Faz 22'de sipariş modelinde yaşanan hata).
      erpSourceId: erpSourceId ?? this.erpSourceId,
      erpSourceCode: erpSourceCode ?? this.erpSourceCode,
      // subCategories: subCategories ?? this.subCategories,
    );
  }

  @override
  String toString() {
    return 'CategoryModel('
        'id: $id, '
        'name: $name, '
        'slug: $slug, '
        'parentId: $parentId, '
        'isActive: $isActive, '
        'isFeatured: $isFeatured, '
        'displayOrder: $displayOrder, '
        // 'subCategories: $subCategories,'
        'priority: $priority, '
        'products: $numberOfProducts'
        ')';
  }
}
