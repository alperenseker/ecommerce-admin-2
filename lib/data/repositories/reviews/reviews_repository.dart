import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import '../../../features/product_management/models/product_model.dart';
import '../../../features/product_management/models/review_model.dart';

abstract class ReviewRepository
    implements TBaseRepositoryController<ReviewModel> {
  Future<ReviewModel> submitReview({
    required ProductModel product,
    required double rating,
    String? comment,
    bool isApproved,
  });

  Future<void> deleteReview({
    required ReviewModel review,
    required String productId,
  });

  Future<({
    List<ReviewModel>   reviews,
    ReviewSummaryModel? summary,
    int                 total,
    int                 page,
    int                 pageSize,
  })> getProductReviews(
    String productId, {
    int    page,
    int    pageSize,
    int?   rating,
    String sort,
  });

  Future<ReviewModel> getReview(String reviewId);

  Future<({
    List<ReviewModel> reviews,
    int               total,
    int               page,
    int               pageSize,
  })> getUserReviews(
    String userId, {
    int page,
    int pageSize,
  });

  Future<({
    List<ReviewModel> reviews,
    int               total,
    int               page,
    int               pageSize,
  })> getPendingReviews({
    int page,
    int pageSize,
  });

  Future<void> moderateReview({
    required String reviewId,
    required String status,
    String?         adminNote,
    String?         moderatedBy,
  });

  Future<String> createReview({
    required String   productId,
    required String   userId,
    required int      rating,
    String?           title,
    String?           body,
    List<String>?     images,
  });

  Future<void> updateReview({
    required String   reviewId,
    required int      rating,
    String?           title,
    String?           body,
    List<String>?     images,
  });

  Future<void> voteReview({
    required String reviewId,
    required String userId,
    required bool   isHelpful,
  });
}

