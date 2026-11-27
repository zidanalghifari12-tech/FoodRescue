import 'package:foodrescue/core/domain/models/user_model.dart';

/// Core domain model for a chat message between Buyer and Seller.
class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.timestampLabel,
    this.isRead = false,
    this.sentAt,
  });

  final String id;
  final String threadId;
  final String senderId;
  final UserRole senderRole;
  final String text;
  final String timestampLabel;
  final bool isRead;
  final DateTime? sentAt;

  ChatMessageModel copyWith({
    String? id,
    String? threadId,
    String? senderId,
    UserRole? senderRole,
    String? text,
    String? timestampLabel,
    bool? isRead,
    DateTime? sentAt,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      senderId: senderId ?? this.senderId,
      senderRole: senderRole ?? this.senderRole,
      text: text ?? this.text,
      timestampLabel: timestampLabel ?? this.timestampLabel,
      isRead: isRead ?? this.isRead,
      sentAt: sentAt ?? this.sentAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'threadId': threadId,
      'senderId': senderId,
      'senderRole': senderRole.code,
      'text': text,
      'timestampLabel': timestampLabel,
      'isRead': isRead,
      'sentAt': sentAt?.toIso8601String(),
    };
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String? ?? '',
      threadId: json['threadId'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      senderRole: UserRole.fromString(json['senderRole'] as String?),
      text: json['text'] as String? ?? '',
      timestampLabel: json['timestampLabel'] as String? ?? '',
      isRead: json['isRead'] as bool? ?? false,
      sentAt: json['sentAt'] != null
          ? DateTime.tryParse(json['sentAt'] as String)
          : null,
    );
  }
}

/// Core domain model representing a conversation thread linked by [buyerId] and [sellerId].
class ChatThreadModel {
  const ChatThreadModel({
    required this.id,
    required this.buyerId,
    required this.sellerId,
    required this.buyerName,
    required this.storeName,
    required this.lastMessage,
    required this.lastMessageTimeLabel,
    this.unreadCount = 0,
    this.buyerUnreadCount = 0,
    this.sellerUnreadCount = 0,
    this.hasPurchased = false,
    this.relatedProductId,
    this.relatedOrderId,
    this.messages = const [],
  });

  final String id;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String storeName;
  final String lastMessage;
  final String lastMessageTimeLabel;
  final int unreadCount;
  final int buyerUnreadCount;
  final int sellerUnreadCount;
  final bool hasPurchased;
  final String? relatedProductId;
  final String? relatedOrderId;
  final List<ChatMessageModel> messages;

  bool involvesUser(String userId) => buyerId == userId || sellerId == userId;

  int unreadCountFor(UserRole role) {
    return role == UserRole.buyer ? buyerUnreadCount : sellerUnreadCount;
  }

  List<ChatMessageModel> get chronologicalMessages {
    final copy = List<ChatMessageModel>.from(messages);
    copy.sort((a, b) {
      if (a.sentAt != null && b.sentAt != null) {
        return a.sentAt!.compareTo(b.sentAt!);
      }
      return 0;
    });
    return List.unmodifiable(copy);
  }

  ChatThreadModel copyWith({
    String? id,
    String? buyerId,
    String? sellerId,
    String? buyerName,
    String? storeName,
    String? lastMessage,
    String? lastMessageTimeLabel,
    int? unreadCount,
    int? buyerUnreadCount,
    int? sellerUnreadCount,
    bool? hasPurchased,
    String? relatedProductId,
    String? relatedOrderId,
    List<ChatMessageModel>? messages,
  }) {
    return ChatThreadModel(
      id: id ?? this.id,
      buyerId: buyerId ?? this.buyerId,
      sellerId: sellerId ?? this.sellerId,
      buyerName: buyerName ?? this.buyerName,
      storeName: storeName ?? this.storeName,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTimeLabel: lastMessageTimeLabel ?? this.lastMessageTimeLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      buyerUnreadCount: buyerUnreadCount ?? this.buyerUnreadCount,
      sellerUnreadCount: sellerUnreadCount ?? this.sellerUnreadCount,
      hasPurchased: hasPurchased ?? this.hasPurchased,
      relatedProductId: relatedProductId ?? this.relatedProductId,
      relatedOrderId: relatedOrderId ?? this.relatedOrderId,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'buyerId': buyerId,
      'sellerId': sellerId,
      'buyerName': buyerName,
      'storeName': storeName,
      'lastMessage': lastMessage,
      'lastMessageTimeLabel': lastMessageTimeLabel,
      'unreadCount': unreadCount,
      'buyerUnreadCount': buyerUnreadCount,
      'sellerUnreadCount': sellerUnreadCount,
      'hasPurchased': hasPurchased,
      'relatedProductId': relatedProductId,
      'relatedOrderId': relatedOrderId,
      'messages': messages.map((e) => e.toJson()).toList(),
    };
  }

  factory ChatThreadModel.fromJson(Map<String, dynamic> json) {
    final fallbackUnread = (json['unreadCount'] as num?)?.toInt() ?? 0;
    return ChatThreadModel(
      id: json['id'] as String? ?? '',
      buyerId: json['buyerId'] as String? ?? '',
      sellerId: json['sellerId'] as String? ?? '',
      buyerName: json['buyerName'] as String? ?? '',
      storeName: json['storeName'] as String? ?? '',
      lastMessage: json['lastMessage'] as String? ?? '',
      lastMessageTimeLabel: json['lastMessageTimeLabel'] as String? ?? '',
      unreadCount: fallbackUnread,
      buyerUnreadCount:
          (json['buyerUnreadCount'] as num?)?.toInt() ?? fallbackUnread,
      sellerUnreadCount: (json['sellerUnreadCount'] as num?)?.toInt() ?? 0,
      hasPurchased: json['hasPurchased'] as bool? ?? false,
      relatedProductId: json['relatedProductId'] as String?,
      relatedOrderId: json['relatedOrderId'] as String?,
      messages: (json['messages'] as List<dynamic>?)
              ?.map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
