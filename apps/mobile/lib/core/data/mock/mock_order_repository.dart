import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/pickup_payload.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';

/// Shared in-memory mock implementation of [OrderRepository].
/// Guarantees unique normalized order IDs and bidirectional Buyer-Seller visibility.
class MockOrderRepository extends ChangeNotifier implements OrderRepository {
  final bool seedInitialData;

  MockOrderRepository({this.seedInitialData = true}) {
    _orders = seedInitialData
        ? List.from(MockSeedData.initialOrders())
        : <OrderModel>[];
  }

  late List<OrderModel> _orders;

  @override
  List<OrderModel> getAllOrdersSync() => List.unmodifiable(_orders);

  @override
  List<OrderModel> getBuyerOrdersSync(String buyerId) {
    return List.unmodifiable(
      _orders.where((o) => o.buyerId == buyerId),
    );
  }

  @override
  List<OrderModel> getSellerOrdersSync(String sellerId) {
    return List.unmodifiable(
      _orders.where((o) => o.sellerId == sellerId),
    );
  }

  @override
  OrderModel? getOrderByIdSync(String orderId) {
    final normalized = OrderModel.normalizeId(orderId);
    final index = _orders.indexWhere(
      (o) => OrderModel.normalizeId(o.id) == normalized,
    );
    if (index == -1) return null;
    return _orders[index];
  }

  @override
  Future<List<OrderModel>> getAllOrders() => Future.value(getAllOrdersSync());

  @override
  Future<List<OrderModel>> getBuyerOrders(String buyerId) =>
      Future.value(getBuyerOrdersSync(buyerId));

  @override
  Future<List<OrderModel>> getSellerOrders(String sellerId) =>
      Future.value(getSellerOrdersSync(sellerId));

  @override
  Future<OrderModel?> getOrderById(String orderId) =>
      Future.value(getOrderByIdSync(orderId));

  @override
  Future<OrderModel> createOrder(OrderModel order) {
    final normalizedId = OrderModel.normalizeId(
      order.id.isNotEmpty ? order.id : order.orderNumber,
    );
    final existingTokens = _orders
        .map((o) => o.pickup.pickupToken)
        .where((t) => t.isNotEmpty)
        .toSet();
    final resolvedToken = order.pickup.pickupToken.isNotEmpty
        ? order.pickup.pickupToken
        : PickupPayloadCodec.generatePickupToken(existingTokens: existingTokens);
    final resolvedPayload = order.pickup.qrPayload.startsWith('{')
        ? order.pickup.qrPayload
        : PickupPayloadCodec.encode(orderId: normalizedId, token: resolvedToken);

    final canonicalOrder = order.copyWith(
      id: normalizedId,
      orderNumber: OrderModel.formatOrderNumber(normalizedId),
      pickup: order.pickup.copyWith(
        orderId: normalizedId,
        pickupCode: order.pickup.pickupCode.isNotEmpty
            ? order.pickup.pickupCode
            : normalizedId,
        pickupToken: resolvedToken,
        qrPayload: resolvedPayload,
      ),
      payment: order.payment.copyWith(orderId: normalizedId),
      updatedAt: order.updatedAt ?? DateTime.now(),
    );

    final existingIndex = _orders.indexWhere(
      (o) => OrderModel.normalizeId(o.id) == normalizedId,
    );
    if (existingIndex != -1) {
      // Prevent duplicate order entries when updating/re-submitting the same ID.
      _orders[existingIndex] = canonicalOrder;
    } else {
      _orders.insert(0, canonicalOrder);
    }
    notifyListeners();
    return Future.value(canonicalOrder);
  }

  @override
  Future<OrderModel?> updateOrderStatus(
    String orderId,
    UnifiedOrderStatus status, {
    String? reason,
    String? verifiedBySellerId,
    DateTime? verifiedAt,
  }) {
    final normalizedId = OrderModel.normalizeId(orderId);
    final index = _orders.indexWhere(
      (o) => OrderModel.normalizeId(o.id) == normalizedId,
    );
    if (index == -1) return Future.value(null);

    final current = _orders[index];
    if (!current.status.canTransitionTo(status)) {
      return Future.value(null);
    }

    final now = verifiedAt ?? DateTime.now();

    final updatedPickup = switch (status) {
      UnifiedOrderStatus.readyForPickup => current.pickup.copyWith(
          status: PickupStatus.readyForPickup,
        ),
      UnifiedOrderStatus.completed => current.pickup.copyWith(
          status: PickupStatus.pickedUp,
          deadlineLabel: 'Selesai',
          verifiedAt: now,
          verifiedBySellerId: verifiedBySellerId ?? current.sellerId,
          isTokenUsed: true,
          tokenUsedAt: now,
        ),
      UnifiedOrderStatus.cancelled => current.pickup.copyWith(
          status: PickupStatus.cancelled,
          deadlineLabel: 'Dibatalkan',
        ),
      _ => current.pickup.copyWith(status: PickupStatus.scheduled),
    };

    final updatedPayment = switch (status) {
      UnifiedOrderStatus.completed => current.payment.copyWith(
          status: PaymentStatus.paid,
          paidAt: current.payment.paidAt ?? now,
        ),
      UnifiedOrderStatus.cancelled => current.payment.copyWith(
          status: PaymentStatus.refunded,
        ),
      _ => current.payment,
    };

    final updated = current.copyWith(
      status: status,
      pickup: updatedPickup,
      payment: updatedPayment,
      updatedAt: now,
      cancellationReason: reason ?? current.cancellationReason,
      notes: reason ?? current.notes,
    );

    _orders[index] = updated;
    notifyListeners();
    return Future.value(updated);
  }

  @override
  Future<bool> deleteOrder(String orderId) {
    final normalizedId = OrderModel.normalizeId(orderId);
    final before = _orders.length;
    _orders.removeWhere((o) => OrderModel.normalizeId(o.id) == normalizedId);
    final removed = _orders.length < before;
    if (removed) {
      notifyListeners();
    }
    return Future.value(removed);
  }

  @override
  Future<void> reset() {
    _orders = seedInitialData
        ? List.from(MockSeedData.initialOrders())
        : <OrderModel>[];
    notifyListeners();
    return Future.value();
  }
}
