import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/rating_repository.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';

class RatingSubmitResult {
  const RatingSubmitResult._({
    required this.success,
    this.rating,
    this.errorMessage,
  });

  final bool success;
  final RatingModel? rating;
  final String? errorMessage;

  factory RatingSubmitResult.success(RatingModel rating) =>
      RatingSubmitResult._(success: true, rating: rating);

  factory RatingSubmitResult.failure(String message) =>
      RatingSubmitResult._(success: false, errorMessage: message);
}

/// Reactive state & validation manager coordinating Buyer rating submissions
/// and Seller store reviews via shared domain repositories.
class RatingManager extends ChangeNotifier {
  static final RatingManager _instance = RatingManager._internal();
  factory RatingManager() => _instance;

  RatingRepository? _boundRatingRepo;
  OrderRepository? _boundOrderRepo;
  AuthRepository? _boundAuthRepo;

  RatingManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
  }

  void _bindRepositories() {
    void rebind(Object? prev, Object next) {
      if (prev is Listenable && prev != next) {
        prev.removeListener(_onSourceChanged);
      }
      if (next is Listenable) {
        next.removeListener(_onSourceChanged);
        next.addListener(_onSourceChanged);
      }
    }

    rebind(_boundRatingRepo, _ratingRepository);
    rebind(_boundOrderRepo, _orderRepository);
    rebind(_boundAuthRepo, _authRepository);
    _boundRatingRepo = _ratingRepository;
    _boundOrderRepo = _orderRepository;
    _boundAuthRepo = _authRepository;
  }

  void _onSourceChanged() {
    notifyListeners();
  }

  RatingRepository get _ratingRepository =>
      RepositoryRegistry.instance.ratingRepository;
  OrderRepository get _orderRepository =>
      RepositoryRegistry.instance.orderRepository;
  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;

  bool get _hasActiveSession => !AuthManager().wasExplicitlyLoggedOut;
  UserModel get _activeBuyer => _authRepository.getActiveBuyerSync();
  UserModel get _activeSeller => _authRepository.getActiveSellerSync();

  bool hasRatingForOrder(String orderId) =>
      _ratingRepository.hasRatingForOrderSync(orderId);

  RatingModel? getRatingForOrder(String orderId) =>
      _ratingRepository.getRatingByOrderIdSync(orderId);

  bool canRateOrder(String orderId) {
    if (!_hasActiveSession) return false;
    final order = _orderRepository.getOrderByIdSync(orderId);
    if (order == null) return false;
    if (order.buyerId != _activeBuyer.id) return false;
    if (order.status != UnifiedOrderStatus.completed) return false;
    if (hasRatingForOrder(order.id)) return false;
    return true;
  }

  SellerRatingSummary getSellerRatingSummary(String sellerId) =>
      _ratingRepository.getSellerSummarySync(sellerId);

  List<RatingModel> getSellerReviews(String sellerId) =>
      _ratingRepository.getRatingsForSellerSync(sellerId);

  /// Strict active Seller view: never returns reviews from another store.
  SellerRatingSummary get activeSellerSummary =>
      _ratingRepository.getSellerSummarySync(_activeSeller.id);

  /// Strict active Seller review list: scoped to logged-in Seller ID.
  List<RatingModel> get activeSellerReviews =>
      _ratingRepository.getRatingsForSellerSync(_activeSeller.id);

  Future<RatingSubmitResult> submitOrderRating({
    required String orderId,
    required int rating,
    String? review,
  }) async {
    if (!_hasActiveSession) {
      return RatingSubmitResult.failure(
        'Sesi Anda telah berakhir. Silakan masuk kembali untuk memberi rating.',
      );
    }

    final normalizedOrderId = OrderModel.normalizeId(orderId);
    if (normalizedOrderId.isEmpty) {
      return RatingSubmitResult.failure('Nomor pesanan tidak valid.');
    }

    if (rating < 1 || rating > 5) {
      return RatingSubmitResult.failure(
        'Rating harus dipilih antara 1 sampai 5 bintang.',
      );
    }

    final order = _orderRepository.getOrderByIdSync(normalizedOrderId);
    if (order == null) {
      return RatingSubmitResult.failure('Pesanan tidak ditemukan.');
    }

    final activeBuyer = _activeBuyer;
    if (order.buyerId != activeBuyer.id) {
      return RatingSubmitResult.failure(
        'Anda hanya dapat memberi rating untuk transaksi milik akun Anda sendiri.',
      );
    }

    if (order.status != UnifiedOrderStatus.completed) {
      return RatingSubmitResult.failure(
        'Pesanan belum selesai dan belum dapat diberi rating.',
      );
    }

    if (_ratingRepository.hasRatingForOrderSync(normalizedOrderId)) {
      return RatingSubmitResult.failure(
        'Transaksi ini sudah diberi rating sebelumnya.',
      );
    }

    try {
      final created = await _ratingRepository.submitRating(
        RatingModel(
          id: '',
          orderId: normalizedOrderId,
          productId: order.primaryProductId,
          sellerId: order.sellerId,
          buyerId: activeBuyer.id,
          buyerName: activeBuyer.name,
          productName: order.primaryProductName,
          storeName: order.storeName,
          rating: rating,
          review: review?.trim(),
          createdAt: DateTime.now(),
        ),
      );
      return RatingSubmitResult.success(created);
    } on ArgumentError catch (e) {
      return RatingSubmitResult.failure(e.message?.toString() ?? 'Input tidak valid.');
    } on StateError catch (e) {
      return RatingSubmitResult.failure(e.message);
    } catch (_) {
      return RatingSubmitResult.failure(
        'Terjadi kesalahan saat mengirim rating.',
      );
    }
  }

  Future<void> reset() => _ratingRepository.reset();
}
