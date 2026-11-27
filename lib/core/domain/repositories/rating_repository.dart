import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';

/// Contract for Buyer transaction ratings and Seller reviews.
/// Swappable to a REST API backend without changing UI widgets.
abstract class RatingRepository implements Listenable {
  List<RatingModel> getAllRatingsSync();
  List<RatingModel> getRatingsForSellerSync(String sellerId);
  List<RatingModel> getRatingsForBuyerSync(String buyerId);
  RatingModel? getRatingByOrderIdSync(String orderId);
  bool hasRatingForOrderSync(String orderId);
  SellerRatingSummary getSellerSummarySync(String sellerId);

  Future<List<RatingModel>> getRatingsForSeller(String sellerId);
  Future<List<RatingModel>> getRatingsForBuyer(String buyerId);
  Future<RatingModel?> getRatingByOrderId(String orderId);
  Future<SellerRatingSummary> getSellerSummary(String sellerId);
  Future<RatingModel> submitRating(RatingModel rating);
  Future<void> reset();
}
