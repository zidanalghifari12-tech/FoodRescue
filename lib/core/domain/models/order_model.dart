import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';

enum UnifiedOrderStatus {
  pendingConfirmation(
    'pending_confirmation',
    'Menunggu Konfirmasi',
    'MENUNGGU KONFIRMASI',
  ),
  processing(
    'processing',
    'Diproses',
    'DIPROSES',
  ),
  readyForPickup(
    'ready_for_pickup',
    'Siap Diambil',
    'SIAP DIAMBIL',
  ),
  completed(
    'completed',
    'Selesai',
    'SELESAI',
  ),
  cancelled(
    'cancelled',
    'Dibatalkan',
    'DIBATALKAN',
  );

  const UnifiedOrderStatus(this.code, this.label, this.badgeText);

  final String code;
  final String label;
  final String badgeText;

  bool get isTerminal =>
      this == UnifiedOrderStatus.completed ||
      this == UnifiedOrderStatus.cancelled;

  bool canTransitionTo(UnifiedOrderStatus target) {
    if (this == target || isTerminal) return false;
    switch (this) {
      case UnifiedOrderStatus.pendingConfirmation:
        return target == UnifiedOrderStatus.processing ||
            target == UnifiedOrderStatus.readyForPickup ||
            target == UnifiedOrderStatus.cancelled;
      case UnifiedOrderStatus.processing:
        return target == UnifiedOrderStatus.readyForPickup ||
            target == UnifiedOrderStatus.cancelled;
      case UnifiedOrderStatus.readyForPickup:
        return target == UnifiedOrderStatus.completed ||
            target == UnifiedOrderStatus.cancelled;
      case UnifiedOrderStatus.completed:
      case UnifiedOrderStatus.cancelled:
        return false;
    }
  }

  static UnifiedOrderStatus fromString(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'pending_confirmation':
      case 'pendingconfirmation':
      case 'menunggu konfirmasi':
      case 'menunggu_konfirmasi':
        return UnifiedOrderStatus.pendingConfirmation;
      case 'processing':
      case 'diproses':
      case 'pesanan dikonfirmasi':
      case 'berhasil':
        return UnifiedOrderStatus.processing;
      case 'ready_for_pickup':
      case 'readyforpickup':
      case 'siap diambil':
      case 'siap_diambil':
      case 'menunggu pengambilan':
      case 'perlu diambil':
        return UnifiedOrderStatus.readyForPickup;
      case 'completed':
      case 'selesai':
        return UnifiedOrderStatus.completed;
      case 'cancelled':
      case 'dibatalkan':
      case 'batal':
        return UnifiedOrderStatus.cancelled;
      default:
        return UnifiedOrderStatus.pendingConfirmation;
    }
  }
}

/// Single canonical order aggregate shared by Buyer and Seller repositories.
class OrderModel {
  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.buyerId,
    required this.sellerId,
    required this.buyerName,
    required this.storeName,
    required this.storeAddress,
    this.distanceKm = 0.0,
    required this.items,
    required this.payment,
    required this.pickup,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.notes = '',
    this.cancellationReason,
    this.imageAsset,
  });

  final String id;
  final String orderNumber;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String storeName;
  final String storeAddress;
  final double distanceKm;
  final List<OrderItemModel> items;
  final PaymentModel payment;
  final PickupModel pickup;
  final UnifiedOrderStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String notes;
  final String? cancellationReason;
  final String? imageAsset;

  static String normalizeId(String raw) {
    final trimmed = raw.trim();
    return trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
  }

  static String formatOrderNumber(String raw) {
    final normalized = normalizeId(raw);
    return normalized.isEmpty ? '#PK-000000' : '#$normalized';
  }

  int get totalWeightKg {
    if (items.isEmpty) return 0;
    return items.fold<int>(0, (sum, item) => sum + item.weightKg);
  }

  int get totalAmount => payment.totalAmount;

  String get primaryProductId =>
      items.isNotEmpty ? items.first.productId : '';

  String get primaryProductName =>
      items.isNotEmpty ? items.first.productName : 'Produk Pangan Surplus';

  OrderModel copyWith({
    String? id,
    String? orderNumber,
    String? buyerId,
    String? sellerId,
    String? buyerName,
    String? storeName,
    String? storeAddress,
    double? distanceKm,
    List<OrderItemModel>? items,
    PaymentModel? payment,
    PickupModel? pickup,
    UnifiedOrderStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
    String? cancellationReason,
    String? imageAsset,
  }) {
    return OrderModel(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      buyerId: buyerId ?? this.buyerId,
      sellerId: sellerId ?? this.sellerId,
      buyerName: buyerName ?? this.buyerName,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      distanceKm: distanceKm ?? this.distanceKm,
      items: items ?? this.items,
      payment: payment ?? this.payment,
      pickup: pickup ?? this.pickup,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      imageAsset: imageAsset ?? this.imageAsset,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderNumber': orderNumber,
      'buyerId': buyerId,
      'sellerId': sellerId,
      'buyerName': buyerName,
      'storeName': storeName,
      'storeAddress': storeAddress,
      'distanceKm': distanceKm,
      'items': items.map((e) => e.toJson()).toList(),
      'payment': payment.toJson(),
      'pickup': pickup.toJson(),
      'status': status.code,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'notes': notes,
      'cancellationReason': cancellationReason,
      'imageAsset': imageAsset,
    };
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final id = normalizeId(json['id'] as String? ?? '');
    final updatedAtRaw = json['updatedAt'] as String?;
    return OrderModel(
      id: id,
      orderNumber: json['orderNumber'] as String? ?? formatOrderNumber(id),
      buyerId: json['buyerId'] as String? ?? '',
      sellerId: json['sellerId'] as String? ?? '',
      buyerName: json['buyerName'] as String? ?? '',
      storeName: json['storeName'] as String? ?? '',
      storeAddress: json['storeAddress'] as String? ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      payment: json['payment'] != null
          ? PaymentModel.fromJson(json['payment'] as Map<String, dynamic>)
          : PaymentModel(
              id: 'pay_$id',
              orderId: id,
              subtotal: 0,
              totalAmount: 0,
            ),
      pickup: json['pickup'] != null
          ? PickupModel.fromJson(json['pickup'] as Map<String, dynamic>)
          : PickupModel(
              orderId: id,
              pickupCode: id,
              qrPayload: id,
            ),
      status: UnifiedOrderStatus.fromString(json['status'] as String?),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          updatedAtRaw != null ? DateTime.tryParse(updatedAtRaw) : null,
      notes: json['notes'] as String? ?? '',
      cancellationReason: json['cancellationReason'] as String?,
      imageAsset: json['imageAsset'] as String?,
    );
  }
}
