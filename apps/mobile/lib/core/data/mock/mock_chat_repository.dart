import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/chat_repository.dart';

/// Shared in-memory mock implementation of [ChatRepository].
class MockChatRepository extends ChangeNotifier implements ChatRepository {
  final bool seedInitialData;

  MockChatRepository({this.seedInitialData = true}) {
    _threads = seedInitialData
        ? List.from(MockSeedData.initialChatThreads())
        : <ChatThreadModel>[];
  }

  late List<ChatThreadModel> _threads;
  int _threadSequence = 100;
  int _messageSequence = 100;

  @override
  List<ChatThreadModel> getThreadsForBuyerSync(String buyerId) {
    return List.unmodifiable(
      _threads.where((t) => t.buyerId == buyerId),
    );
  }

  @override
  List<ChatThreadModel> getThreadsForSellerSync(String sellerId) {
    return List.unmodifiable(
      _threads.where((t) => t.sellerId == sellerId),
    );
  }

  @override
  ChatThreadModel? getThreadByIdSync(
    String threadId, {
    String? requesterId,
  }) {
    final index = _threads.indexWhere((t) => t.id == threadId);
    if (index == -1) return null;
    final thread = _threads[index];
    if (requesterId != null && !thread.involvesUser(requesterId)) {
      return null;
    }
    return thread;
  }

  @override
  ChatThreadModel getOrCreateThreadSync({
    required String buyerId,
    required String sellerId,
    required String buyerName,
    required String storeName,
    String? relatedProductId,
    String? relatedOrderId,
    bool hasPurchased = false,
  }) {
    final cleanBuyerId = buyerId.trim();
    final cleanSellerId = sellerId.trim();
    final cleanProductId = relatedProductId?.trim().isEmpty ?? true
        ? null
        : relatedProductId!.trim();
    final cleanOrderId = relatedOrderId?.trim().isEmpty ?? true
        ? null
        : OrderModel.normalizeId(relatedOrderId!);

    int existingIndex = -1;

    if (cleanOrderId != null) {
      // Order-scoped threads are isolated per order ID.
      existingIndex = _threads.indexWhere(
        (t) =>
            t.buyerId == cleanBuyerId &&
            t.sellerId == cleanSellerId &&
            t.relatedOrderId != null &&
            OrderModel.normalizeId(t.relatedOrderId!) == cleanOrderId,
      );
    } else if (cleanProductId != null) {
      // Product-inquiry threads stay isolated per product and separate from order threads.
      existingIndex = _threads.indexWhere(
        (t) =>
            t.buyerId == cleanBuyerId &&
            t.sellerId == cleanSellerId &&
            (t.relatedOrderId == null || t.relatedOrderId!.isEmpty) &&
            t.relatedProductId == cleanProductId,
      );
    } else {
      // General thread fallback without order/product specificity.
      existingIndex = _threads.indexWhere(
        (t) =>
            t.buyerId == cleanBuyerId &&
            t.sellerId == cleanSellerId &&
            (t.relatedOrderId == null || t.relatedOrderId!.isEmpty) &&
            (t.relatedProductId == null || t.relatedProductId!.isEmpty),
      );
      if (existingIndex == -1) {
        existingIndex = _threads.indexWhere(
          (t) => t.buyerId == cleanBuyerId && t.sellerId == cleanSellerId,
        );
      }
    }

    if (existingIndex != -1) {
      final existing = _threads[existingIndex];
      final enriched = existing.copyWith(
        buyerName:
            buyerName.trim().isNotEmpty ? buyerName.trim() : existing.buyerName,
        storeName:
            storeName.trim().isNotEmpty ? storeName.trim() : existing.storeName,
        hasPurchased: existing.hasPurchased || hasPurchased,
        relatedProductId: existing.relatedProductId ?? cleanProductId,
        relatedOrderId: existing.relatedOrderId ?? cleanOrderId,
      );
      if (enriched.buyerName != existing.buyerName ||
          enriched.storeName != existing.storeName ||
          enriched.hasPurchased != existing.hasPurchased ||
          enriched.relatedProductId != existing.relatedProductId ||
          enriched.relatedOrderId != existing.relatedOrderId) {
        _threads[existingIndex] = enriched;
      }
      return _threads[existingIndex];
    }

    String newId;
    do {
      _threadSequence++;
      newId = 'chat_$_threadSequence';
    } while (_threads.any((t) => t.id == newId));

    final created = ChatThreadModel(
      id: newId,
      buyerId: cleanBuyerId,
      sellerId: cleanSellerId,
      buyerName: buyerName.trim().isNotEmpty ? buyerName.trim() : 'Pembeli',
      storeName: storeName.trim().isNotEmpty ? storeName.trim() : 'Toko Mitra',
      lastMessage: '',
      lastMessageTimeLabel: 'Baru',
      unreadCount: 0,
      buyerUnreadCount: 0,
      sellerUnreadCount: 0,
      hasPurchased: hasPurchased || cleanOrderId != null,
      relatedProductId: cleanProductId,
      relatedOrderId: cleanOrderId,
      messages: const [],
    );
    _threads.insert(0, created);
    return created;
  }

  @override
  Future<List<ChatThreadModel>> getThreadsForBuyer(String buyerId) =>
      Future.value(getThreadsForBuyerSync(buyerId));

  @override
  Future<List<ChatThreadModel>> getThreadsForSeller(String sellerId) =>
      Future.value(getThreadsForSellerSync(sellerId));

  @override
  Future<ChatThreadModel?> getThreadById(
    String threadId, {
    String? requesterId,
  }) =>
      Future.value(getThreadByIdSync(threadId, requesterId: requesterId));

  @override
  Future<ChatThreadModel> getOrCreateThread({
    required String buyerId,
    required String sellerId,
    required String buyerName,
    required String storeName,
    String? relatedProductId,
    String? relatedOrderId,
    bool hasPurchased = false,
  }) {
    final existed = _threads.length;
    final thread = getOrCreateThreadSync(
      buyerId: buyerId,
      sellerId: sellerId,
      buyerName: buyerName,
      storeName: storeName,
      relatedProductId: relatedProductId,
      relatedOrderId: relatedOrderId,
      hasPurchased: hasPurchased,
    );
    if (_threads.length != existed) {
      notifyListeners();
    }
    return Future.value(thread);
  }

  @override
  Future<ChatThreadModel> sendMessage({
    required String threadId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  }) {
    if (senderId.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak valid untuk mengirim pesan.');
    }

    final trimmed = text.trim();
    final index = _threads.indexWhere((t) => t.id == threadId);

    if (trimmed.isEmpty) {
      if (index != -1) {
        return Future.value(_threads[index]);
      }
      throw ArgumentError('Pesan tidak boleh kosong.');
    }

    var now = DateTime.now();
    if (index != -1 && _threads[index].messages.isNotEmpty) {
      final lastSent = _threads[index].messages.last.sentAt;
      if (lastSent != null && !now.isAfter(lastSent)) {
        now = lastSent.add(const Duration(milliseconds: 1));
      }
    }

    final timeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    _messageSequence++;
    final message = ChatMessageModel(
      id: 'msg_${now.millisecondsSinceEpoch}_$_messageSequence',
      threadId: threadId,
      senderId: senderId,
      senderRole: senderRole,
      text: trimmed,
      timestampLabel: timeLabel,
      isRead: false,
      sentAt: now,
    );

    if (index != -1) {
      final current = _threads[index];
      if (!current.involvesUser(senderId)) {
        throw StateError(
          'Pengguna $senderId tidak berhak mengakses percakapan $threadId.',
        );
      }

      // Sending a reply means the active sender has seen incoming messages from the counterparty.
      final updatedExisting = current.messages
          .map(
            (m) => m.senderRole != senderRole ? m.copyWith(isRead: true) : m,
          )
          .toList();

      final newBuyerUnread =
          senderRole == UserRole.seller ? current.buyerUnreadCount + 1 : 0;
      final newSellerUnread =
          senderRole == UserRole.buyer ? current.sellerUnreadCount + 1 : 0;

      final updated = current.copyWith(
        lastMessage: trimmed,
        lastMessageTimeLabel: timeLabel,
        unreadCount: senderRole == UserRole.buyer
            ? newSellerUnread
            : newBuyerUnread,
        buyerUnreadCount: newBuyerUnread,
        sellerUnreadCount: newSellerUnread,
        messages: [...updatedExisting, message],
      );
      _threads.removeAt(index);
      _threads.insert(0, updated);
      notifyListeners();
      return Future.value(updated);
    }

    throw StateError('Percakapan $threadId tidak ditemukan.');
  }

  @override
  Future<void> markThreadRead(String threadId, {UserRole? readerRole}) {
    final index = _threads.indexWhere((t) => t.id == threadId);
    if (index == -1) return Future.value();

    final current = _threads[index];
    if (readerRole == null) {
      final updatedMessages = current.messages
          .map((m) => m.isRead ? m : m.copyWith(isRead: true))
          .toList();
      _threads[index] = current.copyWith(
        unreadCount: 0,
        buyerUnreadCount: 0,
        sellerUnreadCount: 0,
        messages: updatedMessages,
      );
      notifyListeners();
      return Future.value();
    }

    final hasUnreadMsgs = current.messages.any(
      (m) => m.senderRole != readerRole && !m.isRead,
    );
    final roleUnread = current.unreadCountFor(readerRole);
    if (roleUnread == 0 && !hasUnreadMsgs) {
      return Future.value();
    }

    final updatedMessages = current.messages
        .map(
          (m) => m.senderRole != readerRole ? m.copyWith(isRead: true) : m,
        )
        .toList();

    final nextBuyerUnread =
        readerRole == UserRole.buyer ? 0 : current.buyerUnreadCount;
    final nextSellerUnread =
        readerRole == UserRole.seller ? 0 : current.sellerUnreadCount;

    _threads[index] = current.copyWith(
      unreadCount: readerRole == UserRole.buyer
          ? nextSellerUnread
          : nextBuyerUnread,
      buyerUnreadCount: nextBuyerUnread,
      sellerUnreadCount: nextSellerUnread,
      messages: updatedMessages,
    );
    notifyListeners();
    return Future.value();
  }

  @override
  Future<void> reset() {
    _threads = seedInitialData
        ? List.from(MockSeedData.initialChatThreads())
        : <ChatThreadModel>[];
    _threadSequence = 100;
    _messageSequence = 100;
    notifyListeners();
    return Future.value();
  }
}
