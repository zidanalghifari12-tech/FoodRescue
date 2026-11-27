import 'package:foodrescue/core/domain/models/order_model.dart';

/// Aggregated rating metrics scoped to a single Seller store.
class SellerRatingSummary {
  const SellerRatingSummary({
    required this.sellerId,
    required this.averageRating,
    required this.reviewCount,
  });

  final String sellerId;
  final double averageRating;
  final int reviewCount;

  bool get hasReviews => reviewCount > 0;

  static SellerRatingSummary empty(String sellerId) => SellerRatingSummary(
        sellerId: sellerId,
        averageRating: 0.0,
        reviewCount: 0,
      );
}

/// Canonical domain entity representing a Buyer rating & optional review
/// tied one-to-one with a completed [OrderModel] via [orderId].
class RatingModel {
  const RatingModel({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.sellerId,
    required this.buyerId,
    required this.rating,
    this.review,
    required this.createdAt,
    this.buyerName = 'Pembeli',
    this.productName = 'Produk Surplus Pakan',
    this.storeName = '',
  });

  final String id;
  final String orderId;
  final String productId;
  final String sellerId;
  final String buyerId;
  final int rating;
  final String? review;
  final DateTime createdAt;
  final String buyerName;
  final String productName;
  final String storeName;

  String get trimmedReview => (review ?? '').trim();
  bool get hasReview => trimmedReview.isNotEmpty;

  String get formattedDate {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '${createdAt.day} ${months[createdAt.month]} ${createdAt.year} · $hour:$minute WIB';
  }

  RatingModel copyWith({
    String? id,
    String? orderId,
    String? productId,
    String? sellerId,
    String? buyerId,
    int? rating,
    String? review,
    DateTime? createdAt,
    String? buyerName,
    String? productName,
    String? storeName,
  }) {
    return RatingModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      sellerId: sellerId ?? this.sellerId,
      buyerId: buyerId ?? this.buyerId,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      createdAt: createdAt ?? this.createdAt,
      buyerName: buyerName ?? this.buyerName,
      productName: productName ?? this.productName,
      storeName: storeName ?? this.storeName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': OrderModel.normalizeId(orderId),
      'productId': productId,
      'sellerId': sellerId,
      'buyerId': buyerId,
      'rating': rating,
      'review': review,
      'createdAt': createdAt.toIso8601String(),
      'buyerName': buyerName,
      'productName': productName,
      'storeName': storeName,
    };
  }

  factory RatingModel.fromJson(Map<String, dynamic> json) {
    final normalizedOrderId =
        OrderModel.normalizeId(json['orderId'] as String? ?? '');
    return RatingModel(
      id: json['id'] as String? ?? '',
      orderId: normalizedOrderId,
      productId: json['productId'] as String? ?? '',
      sellerId: json['sellerId'] as String? ?? '',
      buyerId: json['buyerId'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      review: json['review'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      buyerName: json['buyerName'] as String? ?? 'Pembeli',
      productName: json['productName'] as String? ?? 'Produk Surplus Pakan',
      storeName: json['storeName'] as String? ?? '',
    );
  }
}
