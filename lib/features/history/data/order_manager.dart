import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/models/cart_item_model.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/buyer/models/order_ui_mapper.dart';

/// Singleton reactive manager for Buyer orders backed by shared [OrderRepository]
/// and [OrderLifecycleService].
class OrderManager extends ChangeNotifier {
  static final OrderManager _instance = OrderManager._internal();
  factory OrderManager() => _instance;

  OrderRepository? _boundOrderRepository;
  AuthRepository? _boundAuthRepository;

  OrderManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
  }

  void _bindRepositories() {
    if (_boundOrderRepository != null &&
        _boundOrderRepository != _orderRepository) {
      _boundOrderRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundAuthRepository != null &&
        _boundAuthRepository != _authRepository) {
      _boundAuthRepository!.removeListener(_onRepositoryChanged);
    }
    _boundOrderRepository = _orderRepository;
    _boundAuthRepository = _authRepository;
    _orderRepository.removeListener(_onRepositoryChanged);
    _orderRepository.addListener(_onRepositoryChanged);
    _authRepository.removeListener(_onRepositoryChanged);
    _authRepository.addListener(_onRepositoryChanged);
  }

  OrderRepository get _orderRepository =>
      RepositoryRegistry.instance.orderRepository;
  ProductRepository get _productRepository =>
      RepositoryRegistry.instance.productRepository;
  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;
  OrderLifecycleService get _lifecycleService =>
      RepositoryRegistry.instance.orderLifecycleService;

  bool get _hasActiveBuyerSession => !AuthManager().wasExplicitlyLoggedOut;

  final Map<String, String> _displayNameOverrides = {
    'PK-240318': 'Sayuran Hijau & Kol',
  };
  final Map<String, String> _displayQuantityOverrides = {
    'PK-240318': '2 Kg',
  };

  void _onRepositoryChanged() {
    notifyListeners();
  }

  String get _activeBuyerId => _authRepository.getActiveBuyerSync().id;

  List<OrderModel> get orders {
    return _orderRepository.getBuyerOrdersSync(_activeBuyerId).map((d) {
      return OrderUiMapper.toBuyerOrder(
        d,
        productRepository: _productRepository,
        overrideProductName: _displayNameOverrides[d.id],
        overrideQuantity: _displayQuantityOverrides[d.id],
      );
    }).toList();
  }

  int get completedCount =>
      orders.where((o) => o.orderStatus == OrderStatus.completed).length;

  /// Validates stock, splits items by sellerId, reduces stock, and creates orders.
  Future<CheckoutResult> checkoutCartItems({
    required List<CartItem> selectedItems,
    required String pickupSchedule,
    required String pickupTime,
    String notes = '',
    PaymentMethod? paymentMethod,
    int serviceFeePerOrder = 0,
    String? idempotencyKey,
  }) async {
    if (!_hasActiveBuyerSession) {
      return CheckoutResult.failure(
        'Sesi Anda telah berakhir. Silakan masuk kembali untuk membuat pesanan.',
      );
    }
    final lines = selectedItems.map((item) {
      final p = item.product;
      return CheckoutLineInput(
        productId: p.id,
        sellerName: p.sellerName,
        storeAddress: p.locationAddress,
        distanceKm: p.distanceKm,
        isOpen: p.isOpen,
        productName: p.name,
        unitPrice: p.price,
        priceUnit: p.priceUnit,
        quantity: item.quantity,
        fallbackMaxStockKg: p.maxStockKg,
      );
    }).toList();

    return _lifecycleService.checkout(
      lines: lines,
      pickupSchedule: pickupSchedule,
      pickupTime: pickupTime,
      notes: notes,
      paymentMethod: paymentMethod,
      serviceFeePerOrder: serviceFeePerOrder,
      idempotencyKey: idempotencyKey,
    );
  }

  void addOrder(OrderModel order) {
    final normalizedId = domain.OrderModel.normalizeId(order.orderNumber);
    if (order.displayProductName != null) {
      _displayNameOverrides[normalizedId] = order.displayProductName!;
    }
    if (order.displayQuantity != null) {
      _displayQuantityOverrides[normalizedId] = order.displayQuantity!;
    }

    String? resolvedSellerId;
    if (order.items.isNotEmpty) {
      resolvedSellerId = _productRepository
          .getProductByIdSync(order.items.first.product.id)
          ?.sellerId;
    }

    final domainOrder = OrderUiMapper.fromBuyerOrder(
      order,
      authRepository: _authRepository,
      productRepository: _productRepository,
      buyerId: _activeBuyerId,
      sellerId: resolvedSellerId,
    );
    _orderRepository.createOrder(domainOrder);
  }

  bool updateOrderStatus(String orderNumber, OrderStatus status) {
    if (!_hasActiveBuyerSession) return false;
    final existing = _orderRepository.getOrderByIdSync(orderNumber);
    if (existing == null ||
        existing.buyerId != _activeBuyerId ||
        !existing.status.canTransitionTo(status)) {
      return false;
    }
    if (status == OrderStatus.cancelled) {
      _lifecycleService.cancelOrder(
        orderNumber,
        reason: 'Dibatalkan oleh pembeli',
      );
      return true;
    }
    _orderRepository.updateOrderStatus(
      orderNumber,
      OrderUiMapper.fromBuyerOrderStatus(status),
    );
    return true;
  }

  bool confirmOrderBySeller(String orderNumber) =>
      updateOrderStatus(orderNumber, OrderStatus.processing);

  bool confirmOrder(String orderNumber) =>
      updateOrderStatus(orderNumber, OrderStatus.processing);

  bool markOrderReadyForPickup(String orderNumber) {
    final existing = _orderRepository.getOrderByIdSync(orderNumber);
    if (existing == null || existing.status.isTerminal) return false;
    _lifecycleService.markReadyForPickup(orderNumber);
    return true;
  }

  bool setReadyForPickup(String orderNumber) =>
      markOrderReadyForPickup(orderNumber);

  bool completeOrder(String orderNumber) {
    final existing = _orderRepository.getOrderByIdSync(orderNumber);
    if (existing == null || existing.status != OrderStatus.readyForPickup) {
      return false;
    }
    _lifecycleService.completePickup(orderNumber);
    return true;
  }

  bool cancelOrder(String orderNumber) {
    if (!_hasActiveBuyerSession) return false;
    final existing = _orderRepository.getOrderByIdSync(orderNumber);
    if (existing == null ||
        existing.buyerId != _activeBuyerId ||
        existing.status.isTerminal) {
      return false;
    }
    _lifecycleService.cancelOrder(
      orderNumber,
      reason: 'Dibatalkan oleh pembeli',
    );
    return true;
  }

  OrderModel? getOrder(String orderNumber) {
    final normalized = domain.OrderModel.normalizeId(orderNumber);
    final d = _orderRepository.getOrderByIdSync(normalized);
    if (d == null) return null;
    return OrderUiMapper.toBuyerOrder(
      d,
      productRepository: _productRepository,
      overrideProductName: _displayNameOverrides[d.id],
      overrideQuantity: _displayQuantityOverrides[d.id],
    );
  }

  List<OrderModel> getFilteredOrders({
    String statusFilter = 'Semua',
    String searchQuery = '',
  }) {
    final q = searchQuery.trim().toLowerCase();
    return orders.where((order) {
      final matchesFilter = switch (statusFilter) {
        'Menunggu Konfirmasi' =>
          order.orderStatus == OrderStatus.pendingConfirmation,
        'Diproses' => order.orderStatus == OrderStatus.processing ||
            order.orderStatus == OrderStatus.readyForPickup,
        'Selesai' => order.orderStatus == OrderStatus.completed,
        'Dibatalkan' => order.orderStatus == OrderStatus.cancelled,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return order.orderNumber.toLowerCase().contains(q) ||
          order.storeName.toLowerCase().contains(q) ||
          order.primaryProductName.toLowerCase().contains(q);
    }).toList();
  }

  void resetToDefault() {
    _displayNameOverrides
      ..clear()
      ..['PK-240318'] = 'Sayuran Hijau & Kol';
    _displayQuantityOverrides
      ..clear()
      ..['PK-240318'] = '2 Kg';
    _orderRepository.reset();
    _lifecycleService.resetTracking();
  }
}
