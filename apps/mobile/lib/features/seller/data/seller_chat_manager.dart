import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/chat_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import '../models/seller_chat_model.dart';

class SellerChatManager extends ChangeNotifier {
  static final SellerChatManager _instance = SellerChatManager._internal();
  factory SellerChatManager() => _instance;

  ChatRepository? _boundChatRepository;
  AuthRepository? _boundAuthRepository;
  OrderRepository? _boundOrderRepository;
  ProductRepository? _boundProductRepository;

  SellerChatManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
  }

  void _bindRepositories() {
    if (_boundChatRepository != null &&
        _boundChatRepository != _chatRepository) {
      _boundChatRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundAuthRepository != null &&
        _boundAuthRepository != _authRepository) {
      _boundAuthRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundOrderRepository != null &&
        _boundOrderRepository != _orderRepository) {
      _boundOrderRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundProductRepository != null &&
        _boundProductRepository != _productRepository) {
      _boundProductRepository!.removeListener(_onRepositoryChanged);
    }
    _boundChatRepository = _chatRepository;
    _boundAuthRepository = _authRepository;
    _boundOrderRepository = _orderRepository;
    _boundProductRepository = _productRepository;

    _chatRepository.removeListener(_onRepositoryChanged);
    _chatRepository.addListener(_onRepositoryChanged);
    _authRepository.removeListener(_onRepositoryChanged);
    _authRepository.addListener(_onRepositoryChanged);
    _orderRepository.removeListener(_onRepositoryChanged);
    _orderRepository.addListener(_onRepositoryChanged);
    _productRepository.removeListener(_onRepositoryChanged);
    _productRepository.addListener(_onRepositoryChanged);
  }

  ChatRepository get _chatRepository =>
      RepositoryRegistry.instance.chatRepository;
  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;
  OrderRepository get _orderRepository =>
      RepositoryRegistry.instance.orderRepository;
  ProductRepository get _productRepository =>
      RepositoryRegistry.instance.productRepository;

  bool get _hasActiveSession => !AuthManager().wasExplicitlyLoggedOut;

  void _onRepositoryChanged() {
    notifyListeners();
  }

  UserModel get _activeSeller => _authRepository.getActiveSellerSync();
  String get _activeSellerId => _activeSeller.id;

  List<SellerConversationModel> get conversations => List.unmodifiable(
        _chatRepository
            .getThreadsForSellerSync(_activeSellerId)
            .map(_toSellerConversation),
      );

  /// Real thread count directly from repository.
  int get totalCount =>
      _chatRepository.getThreadsForSellerSync(_activeSellerId).length;

  /// Real unread message count for active seller directly from repository.
  int get unreadCount => _chatRepository
      .getThreadsForSellerSync(_activeSellerId)
      .fold<int>(0, (sum, c) => sum + c.unreadCountFor(UserRole.seller));

  int get unreadConversationsCount => _chatRepository
      .getThreadsForSellerSync(_activeSellerId)
      .where((c) => c.unreadCountFor(UserRole.seller) > 0)
      .length;

  int get newOrdersCount =>
      conversations.where((c) => c.hasNewOrder).length;

  void reset() {
    _chatRepository.reset();
  }

  List<SellerConversationModel> getFilteredConversations({
    required String filter,
    String query = '',
  }) {
    List<SellerConversationModel> result = List.from(conversations);

    if (filter == 'Belum Dibaca') {
      result = result.where((c) => c.unreadCount > 0).toList();
    } else if (filter == 'Pesanan Baru') {
      result = result.where((c) => c.hasNewOrder).toList();
    }

    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      result = result.where((c) {
        return c.buyerName.toLowerCase().contains(q) ||
            c.lastMessage.toLowerCase().contains(q) ||
            c.productName.toLowerCase().contains(q) ||
            (c.orderId ?? '').toLowerCase().contains(q);
      }).toList();
    }

    return result;
  }

  SellerConversationModel? getConversationById(String id) {
    final thread = _chatRepository.getThreadByIdSync(
      id,
      requesterId: _activeSellerId,
    );
    if (thread == null) return null;
    return _toSellerConversation(thread);
  }

  /// Resolves or creates a Seller-Buyer thread scoped strictly to a transaction/order.
  SellerConversationModel openOrCreateThreadForOrder(
    SellerTransactionModel transaction,
  ) {
    final cleanOrderId = domain.OrderModel.normalizeId(transaction.id);
    final domainOrder = _orderRepository.getOrderByIdSync(cleanOrderId);

    final buyerId = domainOrder?.buyerId ??
        _resolveBuyerIdByName(transaction.buyerName) ??
        _authRepository.getActiveBuyerSync().id;
    final sellerId = domainOrder?.sellerId ?? _activeSellerId;

    if (sellerId != _activeSellerId) {
      throw StateError(
        'Pesanan $cleanOrderId bukan milik penjual $_activeSellerId.',
      );
    }

    final productId = domainOrder?.primaryProductId.isNotEmpty == true
        ? domainOrder!.primaryProductId
        : (transaction.productId.isNotEmpty ? transaction.productId : null);

    final beforeCount =
        _chatRepository.getThreadsForSellerSync(_activeSellerId).length;
    final thread = _chatRepository.getOrCreateThreadSync(
      buyerId: buyerId,
      sellerId: _activeSellerId,
      buyerName: domainOrder?.buyerName ?? transaction.buyerName,
      storeName: domainOrder?.storeName ?? _activeSeller.displayName,
      relatedProductId: productId,
      relatedOrderId: cleanOrderId,
      hasPurchased: true,
    );
    final afterCount =
        _chatRepository.getThreadsForSellerSync(_activeSellerId).length;
    if (afterCount != beforeCount) {
      scheduleMicrotask(() => notifyListeners());
    }
    return _toSellerConversation(thread);
  }

  void markAsRead(String id) {
    final thread = _chatRepository.getThreadByIdSync(
      id,
      requesterId: _activeSellerId,
    );
    if (thread == null) return;
    _chatRepository.markThreadRead(id, readerRole: UserRole.seller);
  }

  Future<void> sendMessage(String conversationId, String text) async {
    if (!_hasActiveSession) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final thread = _chatRepository.getThreadByIdSync(
      conversationId,
      requesterId: _activeSellerId,
    );
    if (thread == null) return;

    await _chatRepository.sendMessage(
      threadId: conversationId,
      senderId: _activeSellerId,
      senderRole: UserRole.seller,
      text: trimmed,
    );
  }

  String? _resolveBuyerIdByName(String buyerName) {
    final clean = buyerName.trim().toLowerCase();
    for (final order in _orderRepository.getSellerOrdersSync(_activeSellerId)) {
      if (order.buyerName.trim().toLowerCase() == clean) {
        return order.buyerId;
      }
    }
    for (final t in _chatRepository.getThreadsForSellerSync(_activeSellerId)) {
      if (t.buyerName.trim().toLowerCase() == clean) {
        return t.buyerId;
      }
    }
    return null;
  }

  SellerConversationModel _toSellerConversation(ChatThreadModel thread) {
    final order =
        thread.relatedOrderId != null && thread.relatedOrderId!.isNotEmpty
            ? _orderRepository.getOrderByIdSync(thread.relatedOrderId!)
            : null;
    final resolvedProductId = thread.relatedProductId ??
        (order != null && order.primaryProductId.isNotEmpty
            ? order.primaryProductId
            : null);
    final product = resolvedProductId != null
        ? _productRepository.getProductByIdSync(resolvedProductId)
        : null;

    final productName = product?.name ??
        (order?.primaryProductName ?? 'Produk Surplus Pakan');
    final productPrice = product?.price ??
        (order != null && order.items.isNotEmpty
            ? order.items.first.unitPrice
            : 1000);
    final productWeight = order != null
        ? '${order.totalWeightKg}Kg'
        : (product?.stockLabel ?? '1Kg');
    final productStock = product?.stockLabel ?? 'Tersedia';
    final productImage =
        product?.imageAsset ?? order?.imageAsset ?? 'assets/images/vegetables.png';

    final domainMessages = thread.chronologicalMessages;
    final uiMessages = domainMessages
        .map(
          (m) => SellerChatMessage(
            id: m.id,
            text: m.text,
            isSeller: m.senderRole == UserRole.seller,
            time: m.timestampLabel,
          ),
        )
        .toList();

    final hasNewOrder = order != null && !order.status.isTerminal;
    final lastMsg = domainMessages.isNotEmpty ? domainMessages.last : null;
    final hasReadTicks = lastMsg != null &&
        lastMsg.senderRole == UserRole.seller &&
        lastMsg.isRead;

    return SellerConversationModel(
      id: thread.id,
      buyerId: thread.buyerId,
      sellerId: thread.sellerId,
      buyerName: thread.buyerName,
      relatedProductId: resolvedProductId,
      productName: productName,
      productWeight: productWeight,
      productPrice: productPrice,
      productStock: productStock,
      productImage: productImage,
      lastMessage: thread.lastMessage.isNotEmpty
          ? thread.lastMessage
          : 'Belum ada pesan',
      lastMessageTime: thread.lastMessageTimeLabel,
      unreadCount: thread.unreadCountFor(UserRole.seller),
      isOnline: hasNewOrder,
      onlineStatusText: hasNewOrder ? 'Online • Merespon Cepat' : 'Offline',
      hasNewOrder: hasNewOrder,
      hasReadTicks: hasReadTicks,
      orderId: order?.orderNumber ??
          (thread.relatedOrderId != null && thread.relatedOrderId!.isNotEmpty
              ? domain.OrderModel.formatOrderNumber(thread.relatedOrderId!)
              : null),
      orderStatusText: order != null
          ? 'Pesanan ${order.orderNumber} ${order.status.label}'
          : null,
      orderSummary: order != null
          ? '${order.totalWeightKg}Kg ${order.primaryProductName}'
          : null,
      orderTime: order?.pickup.pickupTime,
      messages: uiMessages,
    );
  }
}
