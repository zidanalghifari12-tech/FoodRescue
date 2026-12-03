import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';

/// Contract for Buyer and Seller messaging conversations.
abstract class ChatRepository implements Listenable {
  List<ChatThreadModel> getThreadsForBuyerSync(String buyerId);
  List<ChatThreadModel> getThreadsForSellerSync(String sellerId);
  ChatThreadModel? getThreadByIdSync(String threadId, {String? requesterId});
  ChatThreadModel getOrCreateThreadSync({
    required String buyerId,
    required String sellerId,
    required String buyerName,
    required String storeName,
    String? relatedProductId,
    String? relatedOrderId,
    bool hasPurchased = false,
  });

  Future<List<ChatThreadModel>> getThreadsForBuyer(String buyerId);
  Future<List<ChatThreadModel>> getThreadsForSeller(String sellerId);
  Future<ChatThreadModel?> getThreadById(
    String threadId, {
    String? requesterId,
  });
  Future<ChatThreadModel> getOrCreateThread({
    required String buyerId,
    required String sellerId,
    required String buyerName,
    required String storeName,
    String? relatedProductId,
    String? relatedOrderId,
    bool hasPurchased = false,
  });
  Future<ChatThreadModel> sendMessage({
    required String threadId,
    required String senderId,
    required UserRole senderRole,
    required String text,
  });
  Future<void> markThreadRead(String threadId, {UserRole? readerRole});
  Future<void> reset();
}
