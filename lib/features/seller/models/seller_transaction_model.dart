import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/payment_model.dart';

/// Convenience aliases pointing directly to [UnifiedOrderStatus] so Seller
/// UI and tests share the canonical status enum without duplicating enums.
class SellerTransactionStatus {
  SellerTransactionStatus._();

  static const UnifiedOrderStatus menungguKonfirmasi =
      UnifiedOrderStatus.pendingConfirmation;
  static const UnifiedOrderStatus diproses = UnifiedOrderStatus.processing;
  static const UnifiedOrderStatus menungguPengambilan =
      UnifiedOrderStatus.readyForPickup;
  static const UnifiedOrderStatus selesai = UnifiedOrderStatus.completed;
  static const UnifiedOrderStatus dibatalkan = UnifiedOrderStatus.cancelled;
}

extension SellerOrderStatusLabelX on UnifiedOrderStatus {
  String get sellerLabel {
    switch (this) {
      case UnifiedOrderStatus.pendingConfirmation:
        return 'Menunggu Konfirmasi';
      case UnifiedOrderStatus.processing:
        return 'Diproses';
      case UnifiedOrderStatus.readyForPickup:
        return 'Menunggu Pengambilan';
      case UnifiedOrderStatus.completed:
        return 'Selesai';
      case UnifiedOrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }
}

class SellerTransactionModel {
  final String id;
  final String buyerName;
  final String productId;
  final String productName;
  final int quantity;
  final int weightKg;
  final int price;
  final int totalPrice;
  final String pickupTime;
  final String pickupMethod;
  final String orderTime;
  final UnifiedOrderStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<OrderItemModel> items;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String pickupToken;
  final String qrPayload;
  final bool isTokenUsed;
  final String? imageAsset;
  final String? notes;

  const SellerTransactionModel({
    required this.id,
    required this.buyerName,
    required this.productId,
    required this.productName,
    this.quantity = 1,
    required this.weightKg,
    required this.price,
    required this.totalPrice,
    required this.pickupTime,
    this.pickupMethod = 'Ambil di toko',
    this.orderTime = '',
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.items = const [],
    this.paymentMethod = PaymentMethod.codPickup,
    this.paymentStatus = PaymentStatus.pending,
    this.pickupToken = '',
    this.qrPayload = '',
    this.isTokenUsed = false,
    this.imageAsset,
    this.notes,
  });

  String get formattedPrice {
    final str = totalPrice.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  String get formattedItemAndWeight {
    if (items.length > 1) {
      return '${items.length} produk (${weightKg}Kg total)';
    }
    return '${weightKg}Kg $productName';
  }

  SellerTransactionModel copyWith({
    String? id,
    String? buyerName,
    String? productId,
    String? productName,
    int? quantity,
    int? weightKg,
    int? price,
    int? totalPrice,
    String? pickupTime,
    String? pickupMethod,
    String? orderTime,
    UnifiedOrderStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<OrderItemModel>? items,
    PaymentMethod? paymentMethod,
    PaymentStatus? paymentStatus,
    String? pickupToken,
    String? qrPayload,
    bool? isTokenUsed,
    String? imageAsset,
    String? notes,
  }) {
    return SellerTransactionModel(
      id: id ?? this.id,
      buyerName: buyerName ?? this.buyerName,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      weightKg: weightKg ?? this.weightKg,
      price: price ?? this.price,
      totalPrice: totalPrice ?? this.totalPrice,
      pickupTime: pickupTime ?? this.pickupTime,
      pickupMethod: pickupMethod ?? this.pickupMethod,
      orderTime: orderTime ?? this.orderTime,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      pickupToken: pickupToken ?? this.pickupToken,
      qrPayload: qrPayload ?? this.qrPayload,
      isTokenUsed: isTokenUsed ?? this.isTokenUsed,
      imageAsset: imageAsset ?? this.imageAsset,
      notes: notes ?? this.notes,
    );
  }
}

enum QrValidationType {
  valid,
  invalidFormat,
  orderNotFound,
  alreadyCompleted,
  invalidStatus,
  mismatchedOrder,
  unauthorizedSeller,
  invalidToken,
  tokenUsed,
}

class QrValidationResult {
  final bool isValid;
  final String message;
  final QrValidationType type;
  final SellerTransactionModel? matchedOrder;

  const QrValidationResult({
    required this.isValid,
    required this.message,
    required this.type,
    this.matchedOrder,
  });
}
