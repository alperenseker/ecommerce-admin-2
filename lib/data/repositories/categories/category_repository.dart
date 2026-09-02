import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';

import '../../../features/data_management/models/category_model.dart';

abstract class CategoryRepository implements TBaseRepositoryController<CategoryModel> {
  Future<List<CategoryModel>> searchProducts(String query);
  // Future<void> addCategoryWithSubCategories(CategoryModel category);
  Future<String> addCategory(CategoryModel category);
  Future<void> updateCategory(CategoryModel category);
  Future<void> saveCategoryTree(CategoryModel category);
}