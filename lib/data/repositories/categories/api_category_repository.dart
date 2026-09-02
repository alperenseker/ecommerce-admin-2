import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/categories/category_repository.dart';
import 'package:get/get.dart';
import '../../../features/data_management/models/category_model.dart';

class ApiCategoryRepository extends TApiRepositoryController<CategoryModel>
    implements CategoryRepository {
  // Singleton instance
  static ApiCategoryRepository get instance => Get.find();

  ApiCategoryRepository()
      : super(
          fromJson: (json) => CategoryModel.fromJson(json),
          toJson: (item) => item.toJson(),
          getId: (item) => item.id,
        );

  @override
  String getEndpoint() => 'categories';

  bool isAdmin = true; // This can be set based on the logged-in user's role

  @override
  Future<List<CategoryModel>> fetchAllItems() async {
    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'isAdmin': isAdmin,
        },
      );

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;

        final List<CategoryModel> flatList = [];

        void flatten(Map<String, dynamic> json, {String parentId = ''}) {
          final category = CategoryModel.fromJson(json).copyWith(
            parentId: parentId,
          );

          flatList.add(category);

          final subCategories = json['SubCategories'] as List<dynamic>?;

          if (subCategories != null && subCategories.isNotEmpty) {
            for (var sub in subCategories) {
              flatten(
                sub as Map<String, dynamic>,
                parentId: category.id,
              );
            }
          }
        }

        for (var item in dataList) {
          flatten(item as Map<String, dynamic>);
        }

        // Sort after flattening
        flatList.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        return flatList;
      } else {
        throw response.data['Message'] ?? 'Failed to fetch categories';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<CategoryModel> fetchSingleItem(String id) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/$id',
        queryParameters: {
          'isAdmin': isAdmin,
        },
      );

      if (response.data['Success'] == true) {
        return fromJson(response.data['Data'] as Map<String, dynamic>);
      } else {
        // Return empty category if not found
        throw handleException(
            "${response.data['Message'] ?? 'Failed to fetch category'}");
      }
    } catch (e) {
      // Return empty category on error
      throw handleException(e);
    }
  }

  @override
  Future<String> addItem(CategoryModel item) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: item.toJson(),
      );

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to add category';
      } else {
        return response.data['Data']['Id'].toString();
      }
    } catch (e) {
      print(e);
      throw handleException(e);
    }
  }

  /// Sends a category and all its subcategories recursively to the API,
  /// fetching the parent category after creation to get its ID
  // @override
  // Future<void> addCategoryWithSubCategories(CategoryModel category) async {
  //   try {
  //     // 1. Send the main category
  //     final parentId = await addItem(category);

  //     // 3. Send each subcategory with parentId = fetched parent ID
  //     for (var subCat in category.subCategories) {
  //       // Set parentId
  //       subCat = subCat.copyWith(parentId: parentId);

  //       // Recursively send subcategories
  //       await addCategoryWithSubCategories(subCat);
  //     }
  //   } catch (e) {
  //     print('Error adding category ${category.name}: $e');
  //     rethrow;
  //   }
  // }

  @override
  Future<String> addCategory(CategoryModel category) async {
    try {
      final id = await addItem(category);
      return id;
    } catch (e) {
      print('Error adding category ${category.name}: $e');
      rethrow;
    }
  }

  @override
  Future<void> updateItem(CategoryModel item) async {
    try {
      final id = getId(item);

      print(item);

      final response = await dio.put(
        '${getEndpoint()}/$id',
        data: item.toJson(),
      );

      if (response.data['Success'] != true) {
        print(response.data['Message'] ?? 'Failed to update item');

        throw response.data['Message'] ?? 'Failed to update item';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> updateSingleField(String id, Map<String, dynamic> json) async {
    try {
      print(id);
      final category = await fetchSingleItem(id);

      final updatedMap = {
        ...category.toJson(),
        ...json, // this automatically overrides keys
      };

      final updatedCategory = CategoryModel.fromJson(updatedMap);

      final response = await dio.put(
        '${getEndpoint()}/$id',
        data: updatedCategory.toJson(),
      );

      if (response.data['Success'] != true) {
        print(response.data['Message'] ?? 'Failed to update item');
        throw response.data['Message'] ?? 'Failed to update item';
      }
    } catch (e) {
      print(e);
      throw handleException(e);
    }
  }

  // @override
  // Future<void> updateCategoryWithChildren(CategoryModel category) async {
  //   await updateItemRecord(category);

  //   if (category.subCategories.isNotEmpty) {
  //     for (final sub in category.subCategories) {
  //       sub.parentId = category.id;
  //       await updateCategoryWithChildren(sub);
  //     }
  //   }
  // }

  @override
  Future<void> updateCategory(CategoryModel category) async {
    await updateItemRecord(category);
  }

  // @override
  // Future<void> saveCategoryTree(CategoryModel category) async {
  //   try {
  //     String? currentId = category.id;

  //     // 🔵 If new category → ADD
  //     if (currentId.isEmpty) {
  //       currentId = await addItem(category);
  //     }
  //     // 🟢 If existing → UPDATE
  //     else {
  //       await updateItem(category);
  //     }

  //     category.subCategories = {
  //       for (var sub in category.subCategories)
  //         '${sub.name}_${sub.parentId}': sub
  //     }.values.toList();

  //     // 🔁 Process children
  //     if (category.subCategories.isNotEmpty) {
  //       for (final sub in category.subCategories) {
  //         final updatedSub = sub.copyWith(parentId: currentId);
  //         await saveCategoryTree(updatedSub);
  //       }
  //     }
  //   } catch (e) {
  //     print("Error saving category ${category.name}: $e");
  //     rethrow;
  //   }
  // }

  @override
  Future<void> saveCategoryTree(CategoryModel category) async {
    try {
      // 🔵 If new category → ADD
      if (category.id.isEmpty) {
        final newId = await addItem(category);
        category.id = newId; // optional if your model is mutable
      }
      // 🟢 If existing → UPDATE
      else {
        await updateItem(category);
      }

      // ✅ No recursion! Children are saved independently
      // If you want to save children, you fetch them from your UI/controller
      // and call saveCategory(child) separately
    } catch (e) {
      print("Error saving category ${category.name}: $e");
      rethrow;
    }
  }

  @override
  Future<List<CategoryModel>> searchProducts(String query) async {
    final lowerQuery = query.toLowerCase();

    try {
      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'isAdmin': isAdmin,
          'search': lowerQuery,
          'limit': 5,
        },
      );

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;
        return dataList
            .map((json) => fromJson(json as Map<String, dynamic>))
            .map((c) => c.copyWith()) // 👈 defensive copy
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error searching categories: $e');
      return [];
    }
  }

  @override
  Future<List<CategoryModel>> fetchPaginatedItems(int limit) async {
    try {
      pageSize = limit;

      final response = await dio.get(
        getEndpoint(),
        queryParameters: {
          'isAdmin': isAdmin,
          'page': currentPage,
          'pageSize': pageSize,
        },
      );

      if (response.data['Success'] == true) {
        final List<dynamic> dataList = response.data['Data'] as List<dynamic>;
        totalCount = response.data['TotalCount'] ?? 0;
        currentPage++;

        return dataList
            .map((json) => fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch items';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  @override
  Future<void> deleteItem(CategoryModel item) async {
    try {
      final id = getId(item);
      final response = await dio.delete('${getEndpoint()}/$id');

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to delete item';
      }
    } catch (e) {
      throw handleException(e);
    }
  }
}
