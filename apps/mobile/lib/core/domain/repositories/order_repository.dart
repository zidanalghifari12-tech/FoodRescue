import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';

/// Contract for unified Buyer and Seller order lifecycle storage and queries.
abstract class OrderRepository implements Listenable {
  List<OrderModel> getAllOrdersSync();
  List<OrderModel> getBuyerOrdersSync(String buyerId);
  List<OrderModel> getSellerOrdersSync(String sellerId);
  OrderModel? getOrderByIdSync(String orderId);

  Future<List<OrderModel>> getAllOrders();
  Future<List<OrderModel>> getBuyerOrders(String buyerId);
  Future<List<OrderModel>> getSellerOrders(String sellerId);
  Future<OrderModel?> getOrderById(String orderId);
  Future<OrderModel> createOrder(OrderModel order);
  Future<OrderModel?> updateOrderStatus(
    String orderId,
    UnifiedOrderStatus status, {
    String? reason,
    String? verifiedBySellerId,
    DateTime? verifiedAt,
  });
  Future<bool> deleteOrder(String orderId);
  Future<void> reset();
}
