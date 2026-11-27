import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/models/order_ui_mapper.dart';
import '../models/seller_transaction_model.dart';

class SellerTransactionManager extends ChangeNotifier {
  static final SellerTransactionManager _instance =
      SellerTransactionManager._internal();

  factory SellerTransactionManager() => _instance;

  OrderRepository? _boundOrderRepository;
  AuthRepository? _boundAuthRepository;

  SellerTransactionManager._internal() {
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
  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;
  OrderLifecycleService get _lifecycleService =>
      RepositoryRegistry.instance.orderLifecycleService;

  bool get _hasActiveSellerSession => !AuthManager().wasExplicitlyLoggedOut;

  void _onRepositoryChanged() {
    notifyListeners();
  }

  String get _activeSellerId => _authRepository.getActiveSellerSync().id;

  List<SellerTransactionModel> get _allSellerOrders => _orderRepository
      .getSellerOrdersSync(_activeSellerId)
      .map(OrderUiMapper.toSellerTransaction)
      .toList();

  List<SellerTransactionModel> get _transactions => _allSellerOrders
      .where((t) => t.status != SellerTransactionStatus.menungguKonfirmasi)
      .toList();

  List<SellerTransactionModel> get allOrders =>
      List.unmodifiable(_allSellerOrders);

  List<SellerTransactionModel> get transactions =>
      List.unmodifiable(_transactions);

  List<SellerTransactionModel> get incomingOrders => _allSellerOrders
      .where((t) => t.status == SellerTransactionStatus.menungguKonfirmasi)
      .toList();

  int get incomingCount => incomingOrders.length;

  int get processingCount => _allSellerOrders
      .where((t) => t.status == SellerTransactionStatus.diproses)
      .length;

  int get totalRescuedKg {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .fold<int>(0, (sum, t) => sum + t.weightKg);
  }

  int get totalNetIncome {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .fold<int>(0, (sum, t) => sum + t.totalPrice);
  }

  int get waitingPickupCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.menungguPengambilan)
        .length;
  }

  int get completedCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .length;
  }

  int get cancelledCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.dibatalkan)
        .length;
  }

  String get formattedTotalNetIncome {
    final str = totalNetIncome.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  List<SellerTransactionModel> getFiltered(String filter) {
    switch (filter) {
      case 'Menunggu Konfirmasi':
        return List.unmodifiable(incomingOrders);
      case 'Diproses':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.diproses)
            .toList();
      case 'Perlu Diambil':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.menungguPengambilan)
            .toList();
      case 'Selesai':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.selesai)
            .toList();
      case 'Dibatalkan':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.dibatalkan)
            .toList();
      case 'Semua':
      default:
        return List.unmodifiable(_transactions);
    }
  }

  /// Accepts an incoming pending order -> processing.
  bool acceptOrder(String id) {
    if (!_hasActiveSellerSession) return false;
    final cleanId = domain.OrderModel.normalizeId(id);
    final existing = _orderRepository.getOrderByIdSync(cleanId);
    if (existing == null ||
        existing.sellerId != _activeSellerId ||
        existing.status != domain.UnifiedOrderStatus.pendingConfirmation) {
      return false;
    }
    _lifecycleService.acceptOrder(cleanId);
    return true;
  }

  /// Marks an order as ready for pickup -> readyForPickup.
  bool markReadyForPickup(String id) {
    if (!_hasActiveSellerSession) return false;
    final cleanId = domain.OrderModel.normalizeId(id);
    final existing = _orderRepository.getOrderByIdSync(cleanId);
    if (existing == null ||
        existing.sellerId != _activeSellerId ||
        existing.status.isTerminal) {
      return false;
    }
    _lifecycleService.markReadyForPickup(cleanId);
    return true;
  }

  /// Direct confirm from incoming order flow -> readyForPickup (stepping via processing).
  bool confirmOrder(String id) => markReadyForPickup(id);

  /// Completes pickup for an active order.
  /// Requires [UnifiedOrderStatus.readyForPickup], matching seller, and valid unused token.
  bool confirmPickup(
    String id, {
    String? verificationToken,
    String? completionTime,
    DateTime? completedAt,
  }) {
    final cleanId = domain.OrderModel.normalizeId(id);
    final existing = _orderRepository.getOrderByIdSync(cleanId);
    if (existing == null ||
        existing.status != domain.UnifiedOrderStatus.readyForPickup ||
        existing.sellerId != _activeSellerId) {
      return false;
    }

    final expectedToken = existing.pickup.pickupToken.trim().toUpperCase();
    if (expectedToken.isEmpty || existing.pickup.isTokenUsed) {
      return false;
    }
    if (verificationToken != null &&
        verificationToken.trim().toUpperCase() != expectedToken) {
      return false;
    }

    final verifiedAt = completedAt ?? DateTime.now();
    _lifecycleService.completePickup(
      cleanId,
      expectedToken: verificationToken ?? existing.pickup.pickupToken,
      verifiedBySellerId: _activeSellerId,
      completedAt: verifiedAt,
    );

    final updated = _orderRepository.getOrderByIdSync(cleanId);
    return updated != null &&
        updated.status == domain.UnifiedOrderStatus.completed;
  }

  /// Validasi QR Code terstruktur untuk pesanan tertentu
  QrValidationResult validateQrForOrder({
    required String qrCode,
    required String targetOrderId,
    SellerTransactionModel? currentOrder,
  }) {
    final result = _lifecycleService.validatePickupQr(
      rawPayload: qrCode,
      expectedOrderId: targetOrderId,
      currentSellerId: _activeSellerId,
    );
    return _mapPickupValidation(result);
  }

  /// Validasi Kode Pengambilan Manual ([pickupToken] atau JSON QR payload)
  QrValidationResult validateManualCodeForOrder({
    required String manualCode,
    required String targetOrderId,
    SellerTransactionModel? currentOrder,
  }) {
    final result = _lifecycleService.validateManualPickupCode(
      rawInput: manualCode,
      targetOrderId: targetOrderId,
      currentSellerId: _activeSellerId,
    );
    return _mapPickupValidation(result);
  }

  QrValidationResult _mapPickupValidation(PickupValidationResult result) {
    final type = switch (result.status) {
      PickupValidationStatus.valid => QrValidationType.valid,
      PickupValidationStatus.invalidFormat => QrValidationType.invalidFormat,
      PickupValidationStatus.orderNotFound => QrValidationType.orderNotFound,
      PickupValidationStatus.mismatchedOrder => QrValidationType.mismatchedOrder,
      PickupValidationStatus.unauthorizedSeller =>
        QrValidationType.unauthorizedSeller,
      PickupValidationStatus.invalidToken => QrValidationType.invalidToken,
      PickupValidationStatus.tokenUsed => QrValidationType.tokenUsed,
      PickupValidationStatus.alreadyCompleted =>
        QrValidationType.alreadyCompleted,
      PickupValidationStatus.invalidStatus => QrValidationType.invalidStatus,
    };

    final matched =
        result.order != null ? OrderUiMapper.toSellerTransaction(result.order!) : null;

    return QrValidationResult(
      isValid: result.isValid,
      matchedOrder: matched,
      message: result.message,
      type: type,
    );
  }

  SellerTransactionModel? getOrderById(String id) {
    final cleanId = domain.OrderModel.normalizeId(id);
    final index = _allSellerOrders.indexWhere(
      (t) => domain.OrderModel.normalizeId(t.id) == cleanId,
    );
    if (index != -1) return _allSellerOrders[index];
    final fromRepo = _orderRepository.getOrderByIdSync(cleanId);
    if (fromRepo != null && fromRepo.sellerId == _activeSellerId) {
      return OrderUiMapper.toSellerTransaction(fromRepo);
    }
    return null;
  }

  SellerTransactionModel get defaultIncomingOrder {
    final pending = incomingOrders;
    if (pending.isNotEmpty) {
      return pending.first;
    }
    final now = DateTime.now();
    final formattedNow = OrderLifecycleService.formatTimestamp(now);
    return SellerTransactionModel(
      id: 'PK-240321',
      buyerName: 'Nadia Putri',
      productId: 'prod_s1',
      productName: 'Sayuran Hijau & Kol',
      weightKg: 2,
      price: 1000,
      totalPrice: 2000,
      pickupTime: formattedNow,
      orderTime: formattedNow,
      pickupMethod: 'Ambil di toko',
      status: SellerTransactionStatus.menungguKonfirmasi,
      createdAt: now,
      imageAsset: 'assets/images/vegetables.png',
    );
  }

  /// Cancels an active order and restores product stock safely.
  bool cancelTransaction(String id, {String? reason}) {
    if (!_hasActiveSellerSession) return false;
    final cleanId = domain.OrderModel.normalizeId(id);
    final existing = _orderRepository.getOrderByIdSync(cleanId);
    if (existing == null ||
        existing.sellerId != _activeSellerId ||
        existing.status.isTerminal) {
      return false;
    }
    _lifecycleService.cancelOrder(
      cleanId,
      reason: reason ?? 'Dibatalkan oleh penjual',
    );
    return true;
  }

  void addTransaction(SellerTransactionModel transaction) {
    if (!_hasActiveSellerSession) return;
    final activeSeller = _authRepository.getActiveSellerSync();
    final matchedBuyers = _allSellerOrders
        .where((t) => t.buyerName == transaction.buyerName)
        .toList();
    final domainOrder = OrderUiMapper.fromSellerTransaction(
      transaction,
      sellerId: activeSeller.id,
      sellerName: activeSeller.displayName,
      storeAddress:
          activeSeller.storeAddress ?? 'Jl. Pajajaran No. 45, Bandar Lampung',
      buyerId: matchedBuyers.isNotEmpty ? 'buyer_002' : 'buyer_001',
    );
    _orderRepository.createOrder(domainOrder);
  }

  void reset() {
    _orderRepository.reset();
    _lifecycleService.resetTracking();
  }
}
