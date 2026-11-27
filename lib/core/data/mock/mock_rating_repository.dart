import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/rating_repository.dart';

/// In-memory mock implementation of [RatingRepository].
/// Enforces single rating per completed transaction owned by the submitting Buyer.
class MockRatingRepository extends ChangeNotifier implements RatingRepository {
  MockRatingRepository({
    this.orderRepository,
    this.seedInitialData = false,
    List<RatingModel>? initialRatings,
  }) {
    if (initialRatings != null) {
      _ratings.addAll(initialRatings);
    }
  }

  final OrderRepository? orderRepository;
  final bool seedInitialData;
  final List<RatingModel> _ratings = [];
  int _sequence = 100;

  @override
  List<RatingModel> getAllRatingsSync() => List.unmodifiable(_ratings);

  @override
  List<RatingModel> getRatingsForSellerSync(String sellerId) {
    final cleanSellerId = sellerId.trim();
    if (cleanSellerId.isEmpty) return const [];
    return List.unmodifiable(
      _ratings.where((r) => r.sellerId == cleanSellerId),
    );
  }

  @override
  List<RatingModel> getRatingsForBuyerSync(String buyerId) {
    final cleanBuyerId = buyerId.trim();
    if (cleanBuyerId.isEmpty) return const [];
    return List.unmodifiable(
      _ratings.where((r) => r.buyerId == cleanBuyerId),
    );
  }

  @override
  RatingModel? getRatingByOrderIdSync(String orderId) {
    final normalized = OrderModel.normalizeId(orderId);
    if (normalized.isEmpty) return null;
    final index = _ratings.indexWhere(
      (r) => OrderModel.normalizeId(r.orderId) == normalized,
    );
    if (index == -1) return null;
    return _ratings[index];
  }

  @override
  bool hasRatingForOrderSync(String orderId) =>
      getRatingByOrderIdSync(orderId) != null;

  @override
  SellerRatingSummary getSellerSummarySync(String sellerId) {
    final sellerRatings = getRatingsForSellerSync(sellerId);
    if (sellerRatings.isEmpty) {
      return SellerRatingSummary.empty(sellerId);
    }
    final total = sellerRatings.fold<int>(0, (sum, r) => sum + r.rating);
    return SellerRatingSummary(
      sellerId: sellerId,
      averageRating: total / sellerRatings.length,
      reviewCount: sellerRatings.length,
    );
  }

  @override
  Future<List<RatingModel>> getRatingsForSeller(String sellerId) =>
      Future.value(getRatingsForSellerSync(sellerId));

  @override
  Future<List<RatingModel>> getRatingsForBuyer(String buyerId) =>
      Future.value(getRatingsForBuyerSync(buyerId));

  @override
  Future<RatingModel?> getRatingByOrderId(String orderId) =>
      Future.value(getRatingByOrderIdSync(orderId));

  @override
  Future<SellerRatingSummary> getSellerSummary(String sellerId) =>
      Future.value(getSellerSummarySync(sellerId));

  @override
  Future<RatingModel> submitRating(RatingModel rating) async {
    final normalizedOrderId = OrderModel.normalizeId(rating.orderId);
    final cleanBuyerId = rating.buyerId.trim();

    if (normalizedOrderId.isEmpty) {
      throw StateError('ID pesanan tidak valid untuk pemberian rating.');
    }
    if (cleanBuyerId.isEmpty) {
      throw StateError('Akun pembeli tidak valid untuk memberi rating.');
    }
    if (rating.rating < 1 || rating.rating > 5) {
      throw RangeError.range(rating.rating, 1, 5, 'rating',
          'Rating harus bernilai antara 1 hingga 5 bintang.');
    }

    String resolvedSellerId = rating.sellerId.trim();
    String resolvedProductId = rating.productId.trim();
    String resolvedProductName = rating.productName.trim();
    String resolvedStoreName = rating.storeName.trim();

    if (orderRepository != null) {
      final order = orderRepository!.getOrderByIdSync(normalizedOrderId);
      if (order == null) {
        throw StateError('Pesanan $normalizedOrderId tidak ditemukan.');
      }
      if (order.buyerId != cleanBuyerId) {
        throw StateError(
          'Anda tidak memiliki izin memberi rating untuk transaksi milik pembeli lain.',
        );
      }
      if (order.status != UnifiedOrderStatus.completed) {
        throw StateError(
          'Rating hanya dapat diberikan setelah pesanan berstatus Selesai.',
        );
      }
      resolvedSellerId = order.sellerId;
      if (resolvedProductId.isEmpty) {
        resolvedProductId = order.primaryProductId;
      }
      if (resolvedProductName.isEmpty) {
        resolvedProductName = order.primaryProductName;
      }
      if (resolvedStoreName.isEmpty) {
        resolvedStoreName = order.storeName;
      }
    }

    if (resolvedSellerId.isEmpty) {
      throw StateError('ID penjual tidak valid untuk penyimpanan rating.');
    }

    if (hasRatingForOrderSync(normalizedOrderId)) {
      throw StateError(
        'Transaksi ${OrderModel.formatOrderNumber(normalizedOrderId)} sudah diberi rating sebelumnya.',
      );
    }

    _sequence += 1;
    final cleanReview = rating.review?.trim();
    final canonical = RatingModel(
      id: rating.id.trim().isNotEmpty ? rating.id.trim() : 'rat_$_sequence',
      orderId: normalizedOrderId,
      productId: resolvedProductId,
      sellerId: resolvedSellerId,
      buyerId: cleanBuyerId,
      buyerName: rating.buyerName.trim().isNotEmpty
          ? rating.buyerName.trim()
          : 'Pembeli',
      rating: rating.rating,
      review: (cleanReview == null || cleanReview.isEmpty) ? null : cleanReview,
      createdAt: rating.createdAt,
      productName: resolvedProductName.isNotEmpty
          ? resolvedProductName
          : 'Produk Surplus Pakan',
      storeName: resolvedStoreName,
    );

    _ratings.insert(0, canonical);
    notifyListeners();
    return canonical;
  }

  @override
  Future<void> reset() {
    _ratings.clear();
    _sequence = 100;
    notifyListeners();
    return Future.value();
  }
}
