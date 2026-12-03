import 'dart:async';

import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/chat_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/chat/models/chat_conversation_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';

class ChatManager extends ChangeNotifier {
  static final ChatManager _instance = ChatManager._internal();
  factory ChatManager() => _instance;

  ChatRepository? _boundChatRepository;
  AuthRepository? _boundAuthRepository;
  OrderRepository? _boundOrderRepository;
  ProductRepository? _boundProductRepository;

  ChatManager._internal() {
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

  UserModel get _activeBuyer => _authRepository.getActiveBuyerSync();
  String get _activeBuyerId => _activeBuyer.id;

  List<ChatConversationModel> get conversations => List.unmodifiable(
        _chatRepository
            .getThreadsForBuyerSync(_activeBuyerId)
            .map(_toConversationModel),
      );

  int get totalUnreadCount => _chatRepository
      .getThreadsForBuyerSync(_activeBuyerId)
      .fold(0, (sum, item) => sum + item.unreadCountFor(UserRole.buyer));

  ChatThreadModel? getThreadById(String threadId) {
    return _chatRepository.getThreadByIdSync(
      threadId,
      requesterId: _activeBuyerId,
    );
  }

  /// Resolves an existing Buyer-Seller thread matching exact order or product scope,
  /// or creates a single new thread in [ChatRepository] without duplicating it.
  ChatThreadModel resolveOrCreateThread({
    String? threadId,
    String? sellerId,
    required String storeName,
    String? relatedProductId,
    String? relatedOrderId,
    OrderModel? order,
    FeedProduct? product,
  }) {
    if (threadId != null && threadId.trim().isNotEmpty) {
      final existing = getThreadById(threadId.trim());
      if (existing != null) {
        return existing;
      }
    }

    final rawOrderId = relatedOrderId ?? order?.orderNumber;
    final cleanOrderId = rawOrderId != null && rawOrderId.trim().isNotEmpty
        ? domain.OrderModel.normalizeId(rawOrderId)
        : null;

    final rawProductId = relatedProductId ??
        product?.id ??
        (order != null && order.items.isNotEmpty
            ? order.items.first.product.id
            : null);
    final cleanProductId =
        rawProductId != null && rawProductId.trim().isNotEmpty
            ? rawProductId.trim()
            : null;

    final resolvedSellerId = _resolveSellerId(
      explicitSellerId: sellerId,
      storeName: storeName,
      orderId: cleanOrderId,
      productId: cleanProductId,
    );

    final sellerUser = _authRepository.findUserByIdSync(resolvedSellerId);
    final resolvedStoreName = storeName.trim().isNotEmpty
        ? storeName.trim()
        : (sellerUser?.displayName ?? 'Toko Mitra');

    final hasPurchased = cleanOrderId != null ||
        _orderRepository.getBuyerOrdersSync(_activeBuyerId).any(
              (o) =>
                  o.sellerId == resolvedSellerId &&
                  o.status != domain.UnifiedOrderStatus.cancelled,
            );

    final beforeCount =
        _chatRepository.getThreadsForBuyerSync(_activeBuyerId).length;
    final resolved = _chatRepository.getOrCreateThreadSync(
      buyerId: _activeBuyerId,
      sellerId: resolvedSellerId,
      buyerName: _activeBuyer.displayName,
      storeName: resolvedStoreName,
      relatedProductId: cleanProductId,
      relatedOrderId: cleanOrderId,
      hasPurchased: hasPurchased,
    );
    final afterCount =
        _chatRepository.getThreadsForBuyerSync(_activeBuyerId).length;
    if (afterCount != beforeCount) {
      scheduleMicrotask(() => notifyListeners());
    }
    return resolved;
  }

  Future<ChatThreadModel?> sendMessage({
    required String threadId,
    required String text,
  }) async {
    if (!_hasActiveSession) return null;
    if (text.trim().isEmpty) return null;
    if (getThreadById(threadId) == null) return null;
    return _chatRepository.sendMessage(
      threadId: threadId,
      senderId: _activeBuyerId,
      senderRole: UserRole.buyer,
      text: text.trim(),
    );
  }

  void markAsRead(String id) {
    final thread = getThreadById(id);
    if (thread == null) return;
    _chatRepository.markThreadRead(id, readerRole: UserRole.buyer);
  }

  void markAsReadByStoreName(String storeName) {
    final cleanStore = storeName.trim().toLowerCase();
    for (final thread
        in _chatRepository.getThreadsForBuyerSync(_activeBuyerId)) {
      if (thread.storeName.trim().toLowerCase() == cleanStore &&
          thread.unreadCountFor(UserRole.buyer) > 0) {
        _chatRepository.markThreadRead(thread.id, readerRole: UserRole.buyer);
      }
    }
  }

  List<ChatConversationModel> getFilteredConversations({
    String filter = 'Semua',
    String searchQuery = '',
  }) {
    final query = searchQuery.trim().toLowerCase();

    return conversations.where((chat) {
      if (filter == 'Belum dibaca' && !chat.isUnread) {
        return false;
      }
      if (filter == 'Pernah membeli' && !chat.hasPurchased) {
        return false;
      }

      if (query.isNotEmpty) {
        final matchStore = chat.storeName.toLowerCase().contains(query);
        final matchMessage = chat.lastMessage.toLowerCase().contains(query);
        final matchOrder =
            (chat.relatedOrderId ?? '').toLowerCase().contains(query);
        final matchProduct =
            (chat.productName ?? '').toLowerCase().contains(query);
        if (!matchStore && !matchMessage && !matchOrder && !matchProduct) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  void reset() {
    _chatRepository.reset();
  }

  String _resolveSellerId({
    String? explicitSellerId,
    required String storeName,
    String? orderId,
    String? productId,
  }) {
    if (explicitSellerId != null && explicitSellerId.trim().isNotEmpty) {
      return explicitSellerId.trim();
    }
    if (orderId != null) {
      final order = _orderRepository.getOrderByIdSync(orderId);
      if (order != null) return order.sellerId;
    }
    if (productId != null) {
      final product = _productRepository.getProductByIdSync(productId);
      if (product != null) return product.sellerId;
    }

    final cleanStore = storeName.trim().toLowerCase();
    for (final t in _chatRepository.getThreadsForBuyerSync(_activeBuyerId)) {
      if (t.storeName.trim().toLowerCase() == cleanStore) {
        return t.sellerId;
      }
    }
    for (final p in _productRepository.getBuyerCatalogSync()) {
      if (p.sellerName.trim().toLowerCase() == cleanStore) {
        return p.sellerId;
      }
    }
    return _authRepository.getActiveSellerSync().id;
  }

  ChatConversationModel _toConversationModel(ChatThreadModel thread) {
    final seller = _authRepository.findUserByIdSync(thread.sellerId);
    final product = thread.relatedProductId != null
        ? _productRepository.getProductByIdSync(thread.relatedProductId!)
        : null;
    final hasPurchased = thread.hasPurchased ||
        _orderRepository.getBuyerOrdersSync(_activeBuyerId).any(
              (o) =>
                  o.sellerId == thread.sellerId &&
                  o.status != domain.UnifiedOrderStatus.cancelled,
            );

    final (icon, iconColor, iconBg) = _iconThemeForSeller(thread.sellerId);
    return ChatConversationModel(
      id: thread.id,
      buyerId: thread.buyerId,
      sellerId: thread.sellerId,
      storeName: thread.storeName,
      storeLocation: seller?.storeAddress ??
          product?.locationAddress ??
          'Bandar Lampung',
      lastMessage: thread.lastMessage.isNotEmpty
          ? thread.lastMessage
          : 'Belum ada pesan',
      time: thread.lastMessageTimeLabel,
      unreadCount: thread.unreadCountFor(UserRole.buyer),
      hasPurchased: hasPurchased,
      relatedProductId: thread.relatedProductId,
      relatedOrderId: thread.relatedOrderId,
      productName: product?.name,
      icon: icon,
      iconColor: iconColor,
      iconBgColor: iconBg,
    );
  }

  (IconData, Color, Color) _iconThemeForSeller(String sellerId) {
    switch (sellerId) {
      case 'seller_007':
        return (
          Icons.eco_rounded,
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
        );
      case 'seller_003':
        return (
          Icons.local_shipping_rounded,
          const Color(0xFF0284C7),
          const Color(0xFFE0F2FE),
        );
      case 'seller_002':
        return (
          Icons.bakery_dining_rounded,
          const Color(0xFF9333EA),
          const Color(0xFFF3E8FF),
        );
      default:
        return (
          Icons.storefront_rounded,
          const Color(0xFF047857),
          const Color(0xFFDCFCE7),
        );
    }
  }
}

