import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/pickup_payload.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';

class CheckoutLineInput {
  const CheckoutLineInput({
    required this.productId,
    required this.sellerName,
    required this.storeAddress,
    required this.distanceKm,
    required this.isOpen,
    required this.productName,
    required this.unitPrice,
    this.priceUnit = '/Kg',
    required this.quantity,
    required this.fallbackMaxStockKg,
    this.sellerId,
  });

  final String productId;
  final String? sellerId;
  final String sellerName;
  final String storeAddress;
  final double distanceKm;
  final bool isOpen;
  final String productName;
  final int unitPrice;
  final String priceUnit;
  final int quantity;
  final int fallbackMaxStockKg;
}

class CheckoutResult {
  const CheckoutResult({
    required this.success,
    this.createdOrders = const [],
    this.errorMessage,
    this.wasIdempotentReplay = false,
  });

  factory CheckoutResult.success(
    List<OrderModel> orders, {
    bool wasIdempotentReplay = false,
  }) =>
      CheckoutResult(
        success: true,
        createdOrders: orders,
        wasIdempotentReplay: wasIdempotentReplay,
      );

  factory CheckoutResult.failure(String message) => CheckoutResult(
        success: false,
        errorMessage: message,
      );

  final bool success;
  final List<OrderModel> createdOrders;
  final String? errorMessage;
  final bool wasIdempotentReplay;
}

/// Coordinates transactional Buyer checkout, multi-seller splitting,
/// stock validation/deduction, idempotency, and order status transitions.
class OrderLifecycleService {
  OrderLifecycleService(
    this._authRepository,
    this._productRepository,
    this._orderRepository,
  );

  final AuthRepository _authRepository;
  final ProductRepository _productRepository;
  final OrderRepository _orderRepository;

  int _sequence = 1;
  final Map<String, List<String>> _idempotentCheckouts = {};
  final Set<String> _stockRestoredOrderIds = {};
  final Set<String> _activeCheckoutInFlightKeys = {};
  final Set<String> _usedPickupTokens = {};

  /// Formats any [DateTime] into readable local Indonesian text without hardcoded times.
  static String formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (isToday) {
      return 'Hari ini, $hh.$mm WIB';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh.$mm WIB';
  }

  void resetTracking() {
    _usedPickupTokens.clear();
    _idempotentCheckouts.clear();
    _stockRestoredOrderIds.clear();
    _activeCheckoutInFlightKeys.clear();
  }

  String _generateUniqueOrderId() {
    final now = DateTime.now();
    final dateTag =
        '${(now.year % 100).toString().padLeft(2, '0')}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    while (true) {
      final candidate = 'PK-$dateTag-${_sequence.toString().padLeft(3, '0')}';
      _sequence++;
      if (_orderRepository.getOrderByIdSync(candidate) == null) {
        return candidate;
      }
    }
  }

  Future<String> _resolveSellerId(CheckoutLineInput line) async {
    final product = _productRepository.getProductByIdSync(line.productId);
    if (product != null && product.sellerId.isNotEmpty) {
      return product.sellerId;
    }
    if (line.sellerId != null && line.sellerId!.isNotEmpty) {
      return line.sellerId!;
    }
    final users = await _authRepository.getUsers();
    for (final u in users) {
      if (u.role == UserRole.seller &&
          u.displayName.toLowerCase() == line.sellerName.toLowerCase()) {
        return u.id;
      }
    }
    return 'seller_custom_${line.sellerName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}';
  }

  /// Validates stock, splits cart items by sellerId, deducts stock atomically,
  /// and creates one distinct [OrderModel] per seller.
  Future<CheckoutResult> checkout({
    required List<CheckoutLineInput> lines,
    required String pickupSchedule,
    required String pickupTime,
    String notes = '',
    PaymentMethod? paymentMethod,
    int serviceFeePerOrder = 0,
    String? idempotencyKey,
  }) async {
    if (idempotencyKey != null) {
      if (_idempotentCheckouts.containsKey(idempotencyKey)) {
        final existingOrders = _idempotentCheckouts[idempotencyKey]!
            .map(_orderRepository.getOrderByIdSync)
            .whereType<OrderModel>()
            .toList();
        return CheckoutResult.success(
          existingOrders,
          wasIdempotentReplay: true,
        );
      }
      if (_activeCheckoutInFlightKeys.contains(idempotencyKey)) {
        return CheckoutResult.failure('Checkout sedang diproses.');
      }
      _activeCheckoutInFlightKeys.add(idempotencyKey);
    }

    try {
      if (lines.isEmpty) {
        return CheckoutResult.failure(
          'Tidak ada produk yang dipilih untuk checkout.',
        );
      }

      // 1. Validate total requested quantity per productId BEFORE mutating anything.
      final Map<String, int> requestedByProduct = {};
      for (final line in lines) {
        if (line.quantity <= 0) {
          return CheckoutResult.failure(
            'Jumlah pembelian ${line.productName} harus minimal 1.',
          );
        }
        requestedByProduct[line.productId] =
            (requestedByProduct[line.productId] ?? 0) + line.quantity;
      }

      final Map<String, int> previousStockByProduct = {};
      for (final entry in requestedByProduct.entries) {
        final productId = entry.key;
        final requestedQty = entry.value;
        final liveProduct = _productRepository.getProductByIdSync(productId);
        final sampleLine = lines.firstWhere((l) => l.productId == productId);

        if (liveProduct != null) {
          if (!liveProduct.isOpen || liveProduct.status == 'Nonaktif') {
            return CheckoutResult.failure(
              'Produk ${liveProduct.name} sedang tidak aktif.',
            );
          }
          if (liveProduct.status == 'Stok Habis' ||
              liveProduct.maxStockKg <= 0) {
            return CheckoutResult.failure(
              'Stok ${liveProduct.name} sudah habis.',
            );
          }
          if (requestedQty > liveProduct.maxStockKg) {
            return CheckoutResult.failure(
              'Stok ${liveProduct.name} tidak mencukupi (tersedia ${liveProduct.maxStockKg}, diminta $requestedQty).',
            );
          }
          previousStockByProduct[productId] = liveProduct.maxStockKg;
        } else if (requestedQty > sampleLine.fallbackMaxStockKg) {
          return CheckoutResult.failure(
            'Stok ${sampleLine.productName} tidak mencukupi.',
          );
        }
      }

      // 2. Group lines strictly by resolved sellerId.
      final Map<String, List<CheckoutLineInput>> groupedBySeller = {};
      for (final line in lines) {
        final sellerId = await _resolveSellerId(line);
        groupedBySeller.putIfAbsent(sellerId, () => []).add(line);
      }

      final buyer = _authRepository.getActiveBuyerSync();
      final now = DateTime.now();
      final List<OrderModel> createdOrders = [];

      // 3. Apply stock deduction and persist orders with rollback safety.
      try {
        for (final entry in previousStockByProduct.entries) {
          final requestedQty = requestedByProduct[entry.key]!;
          final nextStock = entry.value - requestedQty;
          await _productRepository.updateProductStock(entry.key, nextStock);
        }

        for (final groupEntry in groupedBySeller.entries) {
          final sellerId = groupEntry.key;
          final sellerLines = groupEntry.value;
          final firstLine = sellerLines.first;
          final sellerAccount = _authRepository.findUserByIdSync(sellerId);
          final orderId = _generateUniqueOrderId();

          final orderItems = <OrderItemModel>[];
          int subtotal = 0;

          for (int i = 0; i < sellerLines.length; i++) {
            final line = sellerLines[i];
            final lineSubtotal = line.unitPrice * line.quantity;
            subtotal += lineSubtotal;
            orderItems.add(
              OrderItemModel(
                id: 'item_${orderId}_${i + 1}',
                orderId: orderId,
                productId: line.productId,
                productName: line.productName,
                unitPrice: line.unitPrice,
                priceUnit: line.priceUnit,
                quantity: line.quantity,
                weightKg: line.quantity,
                subtotal: lineSubtotal,
              ),
            );
          }

          final totalAmount = subtotal + serviceFeePerOrder;
          final resolvedPaymentMethod = totalAmount == 0
              ? PaymentMethod.free
              : (paymentMethod ?? PaymentMethod.codPickup);
          final resolvedPaymentStatus =
              resolvedPaymentMethod == PaymentMethod.codPickup
                  ? PaymentStatus.pending
                  : PaymentStatus.paid;

          final domainOrder = OrderModel(
            id: orderId,
            orderNumber: OrderModel.formatOrderNumber(orderId),
            buyerId: buyer.id,
            sellerId: sellerId,
            buyerName: buyer.name,
            storeName: sellerAccount?.displayName ?? firstLine.sellerName,
            storeAddress:
                sellerAccount?.storeAddress ?? firstLine.storeAddress,
            distanceKm: firstLine.distanceKm,
            items: orderItems,
            payment: PaymentModel(
              id: 'pay_$orderId',
              orderId: orderId,
              subtotal: subtotal,
              serviceFee: serviceFeePerOrder,
              totalAmount: totalAmount,
              method: resolvedPaymentMethod,
              status: resolvedPaymentStatus,
              paidAt:
                  resolvedPaymentStatus == PaymentStatus.paid ? now : null,
            ),
            pickup: _buildInitialPickup(
              orderId: orderId,
              pickupSchedule: pickupSchedule,
              pickupTime: pickupTime,
              notes: notes,
            ),
            status: UnifiedOrderStatus.pendingConfirmation,
            createdAt: now,
            updatedAt: now,
            notes: notes,
          );

          final saved = await _orderRepository.createOrder(domainOrder);
          createdOrders.add(saved);
        }
      } catch (e) {
        // Rollback stock & any partially created orders so partial mutations never leak.
        for (final entry in previousStockByProduct.entries) {
          await _productRepository.updateProductStock(entry.key, entry.value);
        }
        for (final created in createdOrders) {
          await _orderRepository.deleteOrder(created.id);
        }
        return CheckoutResult.failure('Gagal membuat pesanan: $e');
      }

      if (idempotencyKey != null) {
        _idempotentCheckouts[idempotencyKey] =
            createdOrders.map((o) => o.id).toList();
      }
      return CheckoutResult.success(createdOrders);
    } finally {
      if (idempotencyKey != null) {
        _activeCheckoutInFlightKeys.remove(idempotencyKey);
      }
    }
  }

  /// Adds an explicit UI-created [OrderModel] via repository safely without
  /// failing if called outside cart checkout (e.g., direct test order seeding).
  Future<OrderModel> registerDirectOrder(OrderModel order) async {
    return _orderRepository.createOrder(order);
  }

  /// Seller accepts pending order -> processing.
  Future<bool> acceptOrder(String orderId) async {
    final updated = await _orderRepository.updateOrderStatus(
      orderId,
      UnifiedOrderStatus.processing,
    );
    return updated != null;
  }

  /// Seller finishes preparing order -> readyForPickup.
  /// If currently pendingConfirmation, steps cleanly through processing first.
  Future<bool> markReadyForPickup(String orderId) async {
    final current = _orderRepository.getOrderByIdSync(orderId);
    if (current == null || current.status.isTerminal) return false;

    Future<OrderModel?>? step1Future;
    if (current.status == UnifiedOrderStatus.pendingConfirmation) {
      step1Future = _orderRepository.updateOrderStatus(
        orderId,
        UnifiedOrderStatus.processing,
      );
    }

    final step2Future = _orderRepository.updateOrderStatus(
      orderId,
      UnifiedOrderStatus.readyForPickup,
    );

    if (step1Future != null) {
      final step1 = await step1Future;
      if (step1 == null) return false;
    }
    final updated = await step2Future;
    return updated != null;
  }

  /// Seller verifies pickup -> completed.
  /// Rejects cancelled, already-completed, or unready orders.
  PickupModel _buildInitialPickup({
    required String orderId,
    required String pickupSchedule,
    required String pickupTime,
    required String notes,
  }) {
    final existingTokens = <String>{
      ..._usedPickupTokens,
      ..._orderRepository
          .getAllOrdersSync()
          .map((o) => o.pickup.pickupToken)
          .where((t) => t.isNotEmpty),
    };
    final token =
        PickupPayloadCodec.generatePickupToken(existingTokens: existingTokens);
    return PickupModel(
      orderId: orderId,
      pickupCode: orderId,
      pickupToken: token,
      qrPayload: PickupPayloadCodec.encode(orderId: orderId, token: token),
      method: 'Ambil di toko',
      scheduleLabel: pickupSchedule,
      pickupTime: '$pickupSchedule, $pickupTime',
      notes: notes,
      status: PickupStatus.scheduled,
    );
  }

  /// Validates a scanned QR payload against [OrderRepository] state, seller ownership,
  /// pickup status, and single-use pickup token.
  PickupValidationResult validatePickupQr({
    required String rawPayload,
    String? expectedOrderId,
    String? currentSellerId,
  }) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      return const PickupValidationResult(
        status: PickupValidationStatus.invalidFormat,
        message: 'QR Tidak Valid: Kode kosong.',
      );
    }

    final parsed = PickupPayloadCodec.tryParse(trimmed);
    if (parsed == null) {
      return const PickupValidationResult(
        status: PickupValidationStatus.invalidFormat,
        message:
            'QR Tidak Valid: Format QR pickup tidak dikenali. Gunakan QR pesanan resmi FoodRescue.',
      );
    }

    if (expectedOrderId != null && expectedOrderId.trim().isNotEmpty) {
      final cleanExpected = OrderModel.normalizeId(expectedOrderId);
      if (parsed.orderId != cleanExpected) {
        return PickupValidationResult(
          status: PickupValidationStatus.mismatchedOrder,
          message:
              'QR Tidak Valid: QR milik pesanan lain (#${parsed.orderId}), bukan #$cleanExpected.',
          payload: parsed,
        );
      }
    }

    final order = _orderRepository.getOrderByIdSync(parsed.orderId);
    if (order == null) {
      return PickupValidationResult(
        status: PickupValidationStatus.orderNotFound,
        message: 'Pesanan #${parsed.orderId} tidak ditemukan dalam sistem.',
        payload: parsed,
      );
    }

    return _validateOrderTokenAndStatus(
      order: order,
      submittedToken: parsed.token,
      currentSellerId: currentSellerId,
      payload: parsed,
    );
  }

  /// Validates a manual pickup code ([pickupToken] or structured JSON payload) for [targetOrderId].
  /// Bare order IDs (e.g. `PK-240318`) are explicitly rejected.
  PickupValidationResult validateManualPickupCode({
    required String rawInput,
    required String targetOrderId,
    String? currentSellerId,
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return const PickupValidationResult(
        status: PickupValidationStatus.invalidFormat,
        message: 'Kode pickup tidak boleh kosong.',
      );
    }

    if (trimmed.startsWith('{')) {
      return validatePickupQr(
        rawPayload: trimmed,
        expectedOrderId: targetOrderId,
        currentSellerId: currentSellerId,
      );
    }

    final cleanTargetId = OrderModel.normalizeId(targetOrderId);
    final normalizedInput = OrderModel.normalizeId(trimmed);
    if (normalizedInput == cleanTargetId || normalizedInput.startsWith('PK-')) {
      return const PickupValidationResult(
        status: PickupValidationStatus.invalidFormat,
        message:
            'Masukkan token pickup (contoh: FRP-XXXX-XXXX), bukan ID pesanan.',
      );
    }

    final order = _orderRepository.getOrderByIdSync(cleanTargetId);
    if (order == null) {
      return PickupValidationResult(
        status: PickupValidationStatus.orderNotFound,
        message: 'Pesanan #$cleanTargetId tidak ditemukan dalam sistem.',
      );
    }

    final sellerId = (currentSellerId != null && currentSellerId.trim().isNotEmpty)
        ? currentSellerId.trim()
        : _authRepository.getActiveSellerSync().id;
    if (order.sellerId != sellerId) {
      return PickupValidationResult(
        status: PickupValidationStatus.unauthorizedSeller,
        message: 'Akses ditolak: Pesanan #${order.id} bukan milik toko Anda.',
        order: order,
      );
    }

    final upperToken = trimmed.toUpperCase();
    final orderToken = order.pickup.pickupToken.trim().toUpperCase();
    if (upperToken != orderToken) {
      final otherMatches = _orderRepository.getAllOrdersSync().where(
            (o) =>
                OrderModel.normalizeId(o.id) != cleanTargetId &&
                o.pickup.pickupToken.trim().toUpperCase() == upperToken,
          );
      if (otherMatches.isNotEmpty) {
        final other = otherMatches.first;
        return PickupValidationResult(
          status: PickupValidationStatus.mismatchedOrder,
          message:
              'Token pickup milik pesanan lain (#${other.id}), bukan #${order.id}.',
          order: order,
        );
      }
    }

    final result = _validateOrderTokenAndStatus(
      order: order,
      submittedToken: upperToken,
      currentSellerId: sellerId,
    );
    if (result.isValid) {
      return PickupValidationResult(
        status: PickupValidationStatus.valid,
        message: 'Kode Berhasil Diverifikasi',
        order: result.order,
        payload: result.payload,
      );
    }
    return result;
  }

  PickupValidationResult _validateOrderTokenAndStatus({
    required OrderModel order,
    required String submittedToken,
    String? currentSellerId,
    PickupQrPayload? payload,
  }) {
    final sellerId = (currentSellerId != null && currentSellerId.trim().isNotEmpty)
        ? currentSellerId.trim()
        : _authRepository.getActiveSellerSync().id;

    if (order.sellerId != sellerId) {
      return PickupValidationResult(
        status: PickupValidationStatus.unauthorizedSeller,
        message: 'Akses ditolak: Pesanan #${order.id} bukan milik toko Anda.',
        order: order,
        payload: payload,
      );
    }

    final expectedToken = order.pickup.pickupToken.trim().toUpperCase();
    final candidateToken = submittedToken.trim().toUpperCase();
    if (expectedToken.isEmpty || candidateToken != expectedToken) {
      return PickupValidationResult(
        status: PickupValidationStatus.invalidToken,
        message:
            'Token pickup tidak valid atau tidak sesuai untuk pesanan #${order.id}.',
        order: order,
        payload: payload,
      );
    }

    final tokenAlreadyConsumed =
        order.pickup.isTokenUsed || _usedPickupTokens.contains(expectedToken);
    if (tokenAlreadyConsumed) {
      if (order.status == UnifiedOrderStatus.completed) {
        return PickupValidationResult(
          status: PickupValidationStatus.alreadyCompleted,
          message:
              'Pesanan #${order.id} sudah selesai diambil sebelumnya dan token tidak dapat digunakan ulang.',
          order: order,
          payload: payload,
        );
      }
      return PickupValidationResult(
        status: PickupValidationStatus.tokenUsed,
        message: 'Token QR untuk pesanan #${order.id} sudah pernah digunakan.',
        order: order,
        payload: payload,
      );
    }

    if (order.status == UnifiedOrderStatus.completed) {
      return PickupValidationResult(
        status: PickupValidationStatus.alreadyCompleted,
        message: 'Pesanan #${order.id} sudah selesai diambil sebelumnya.',
        order: order,
        payload: payload,
      );
    }

    if (order.status != UnifiedOrderStatus.readyForPickup) {
      return PickupValidationResult(
        status: PickupValidationStatus.invalidStatus,
        message:
            'Pesanan #${order.id} belum siap diambil (status saat ini: ${order.status.label}).',
        order: order,
        payload: payload,
      );
    }

    return PickupValidationResult(
      status: PickupValidationStatus.valid,
      message: 'QR Berhasil Diverifikasi',
      order: order,
      payload: payload,
    );
  }

  Future<bool> completePickup(
    String orderId, {
    String? expectedToken,
    String? verifiedBySellerId,
    DateTime? completedAt,
  }) async {
    final current = _orderRepository.getOrderByIdSync(orderId);
    if (current == null) return false;
    if (current.status != UnifiedOrderStatus.readyForPickup) {
      return false;
    }

    final sellerId =
        verifiedBySellerId ?? _authRepository.getActiveSellerSync().id;
    if (current.sellerId != sellerId) {
      return false;
    }

    final orderToken = current.pickup.pickupToken.trim().toUpperCase();
    if (orderToken.isEmpty ||
        current.pickup.isTokenUsed ||
        _usedPickupTokens.contains(orderToken)) {
      return false;
    }
    if (expectedToken != null &&
        expectedToken.trim().toUpperCase() != orderToken) {
      return false;
    }

    _usedPickupTokens.add(orderToken);
    final updated = await _orderRepository.updateOrderStatus(
      orderId,
      UnifiedOrderStatus.completed,
      verifiedBySellerId: sellerId,
      verifiedAt: completedAt ?? DateTime.now(),
    );
    if (updated != null) {
      return true;
    }
    _usedPickupTokens.remove(orderToken);
    return false;
  }

  /// Cancels an active order and restores its item stock to [ProductRepository]
  /// at most once. Completed or already-cancelled orders cannot be cancelled.
  Future<bool> cancelOrder(String orderId, {String? reason}) async {
    final normalizedId = OrderModel.normalizeId(orderId);
    final current = _orderRepository.getOrderByIdSync(normalizedId);
    if (current == null || current.status.isTerminal) {
      return false;
    }

    final updateFuture = _orderRepository.updateOrderStatus(
      normalizedId,
      UnifiedOrderStatus.cancelled,
      reason: reason,
    );

    final List<Future<ProductModel?>> stockFutures = [];
    if (!_stockRestoredOrderIds.contains(normalizedId)) {
      _stockRestoredOrderIds.add(normalizedId);
      for (final item in current.items) {
        final product = _productRepository.getProductByIdSync(item.productId);
        if (product != null) {
          final restoredStock = product.maxStockKg + item.quantity;
          stockFutures.add(
            _productRepository.updateProductStock(
              item.productId,
              restoredStock,
            ),
          );
        }
      }
    }

    final updated = await updateFuture;
    if (stockFutures.isNotEmpty) {
      await Future.wait(stockFutures);
    }
    return updated != null;
  }
}

enum PickupValidationStatus {
  valid,
  invalidFormat,
  orderNotFound,
  mismatchedOrder,
  unauthorizedSeller,
  invalidToken,
  tokenUsed,
  alreadyCompleted,
  invalidStatus,
}

class PickupValidationResult {
  const PickupValidationResult({
    required this.status,
    required this.message,
    this.order,
    this.payload,
  });

  final PickupValidationStatus status;
  final String message;
  final OrderModel? order;
  final PickupQrPayload? payload;

  bool get isValid => status == PickupValidationStatus.valid;
}
