import 'package:get/get_state_manager/src/simple/get_controllers.dart';

abstract class TBaseRepositoryController<T> extends GetxController {
  Future<List<T>> fetchAllItems();
  Future<T> fetchSingleItem(String id);
  Future<String> addItem(T item);
  Future<void> updateItem(T item);
  Future<void> updateSingleField(String id, Map<String, dynamic> json);
  Future<void> deleteItem(T item);

  Future<T> getSingleItem(String id);
  Future<List<T>> getAllItems();
  Future<void> updateSingleItemRecord(String id, Map<String, dynamic> json);
  Future<void> deleteItemRecord(T item);
  Future<String> addNewItem(T item);
  Future<void> updateItemRecord(T item);

  Future<List<T>> fetchPaginatedItems(int limit);
}
