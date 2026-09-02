import 'package:get/get.dart';

import '../../../../data/abstract/base_data_table_controller.dart';
import '../../../../data/repositories/reviews/reviews_repository.dart';
import '../../models/review_model.dart';

class ReviewController extends TBaseTableController<ReviewModel> {
  static ReviewController get instance => Get.find();

  // Inject the repository
  final ReviewRepository reviewRepository = Get.find<ReviewRepository>();

  Future<void> refreshData() async {
    if (isLoading.value) return;
    allItems.clear();
    filteredItems.clear();
    selectedRows.clear();
    statusToggleSwitchLoaders.clear();
    featuredToggleSwitchLoaders.clear();
    allItemsFetched.value = false;
    await fetchData();
    update();
  }

  @override
  Future<List<ReviewModel>> fetchItems() async {
    final result = await reviewRepository.getPendingReviews(pageSize: 999);
    return result.reviews;
  }

  @override
  bool containsSearchQuery(ReviewModel item, String query) {
    return item.reviewText.toLowerCase().contains(query.toLowerCase()) ||
        item.productName.toLowerCase().contains(query.toLowerCase()) ||
        item.userNameSafe.toLowerCase().contains(query.toLowerCase());
  }

  /// Sorting related code
  void sortByName(int sortColumnIndex, bool ascending) {
    sortByProperty(sortColumnIndex, ascending, (ReviewModel category) => category.reviewText.toLowerCase());
  }

  @override
  Future<ReviewModel?> updateStatusToggleSwitch(bool toggle, ReviewModel item) async {
    if (item.isApproved == toggle) return null;

    item.isApproved = toggle;
    await reviewRepository.moderateReview(
      reviewId: item.reviewId,
      status: toggle ? 'approved' : 'rejected',
    );

    removeItemFromLists(item);
    
    // UI'ın güncellenmesi için listeyi yeniliyoruz
    update();

    return null;
  }

  @override
  Future<ReviewModel?> updateFeaturedToggleSwitch(bool toggle, ReviewModel item) async {
    return item;
  }

  @override
  Future<void> deleteItem(ReviewModel item) async {
    // Now, delete the brand itself
    await reviewRepository.deleteReview(review: item, productId: item.productId);
  }
}
