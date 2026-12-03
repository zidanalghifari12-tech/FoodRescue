class SellerChatMessage {
  final String id;
  final String text;
  final bool isSeller;
  final String time;
  final bool isOrderCard;
  final String? orderId;
  final String? orderTitle;
  final String? orderSubtitle;
  final String? orderTime;

  const SellerChatMessage({
    required this.id,
    required this.text,
    required this.isSeller,
    required this.time,
    this.isOrderCard = false,
    this.orderId,
    this.orderTitle,
    this.orderSubtitle,
    this.orderTime,
  });

  SellerChatMessage copyWith({
    String? id,
    String? text,
    bool? isSeller,
    String? time,
    bool? isOrderCard,
    String? orderId,
    String? orderTitle,
    String? orderSubtitle,
    String? orderTime,
  }) {
    return SellerChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      isSeller: isSeller ?? this.isSeller,
      time: time ?? this.time,
      isOrderCard: isOrderCard ?? this.isOrderCard,
      orderId: orderId ?? this.orderId,
      orderTitle: orderTitle ?? this.orderTitle,
      orderSubtitle: orderSubtitle ?? this.orderSubtitle,
      orderTime: orderTime ?? this.orderTime,
    );
  }
}

class SellerConversationModel {
  final String id;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String buyerAvatar;
  final String? relatedProductId;
  final String productName;
  final String productWeight;
  final int productPrice;
  final String productStock;
  final String productImage;
  final String lastMessage;
  final String lastMessageTime;
  final int unreadCount;
  final bool isOnline;
  final String onlineStatusText;
  final bool hasNewOrder;
  final bool hasReadTicks;
  final String? orderId;
  final String? orderStatusText;
  final String? orderSummary;
  final String? orderTime;
  final List<SellerChatMessage> messages;

  const SellerConversationModel({
    required this.id,
    this.buyerId = '',
    this.sellerId = '',
    required this.buyerName,
    this.buyerAvatar = 'assets/images/vegetables.png',
    this.relatedProductId,
    required this.productName,
    required this.productWeight,
    this.productPrice = 1000,
    this.productStock = '3 Kg tersedia',
    this.productImage = 'assets/images/vegetables.png',
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isOnline = false,
    this.onlineStatusText = 'Online • Merespon Cepat',
    this.hasNewOrder = false,
    this.hasReadTicks = false,
    this.orderId,
    this.orderStatusText,
    this.orderSummary,
    this.orderTime,
    this.messages = const [],
  });

  bool get isUnread => unreadCount > 0;

  SellerConversationModel copyWith({
    String? id,
    String? buyerId,
    String? sellerId,
    String? buyerName,
    String? buyerAvatar,
    String? relatedProductId,
    String? productName,
    String? productWeight,
    int? productPrice,
    String? productStock,
    String? productImage,
    String? lastMessage,
    String? lastMessageTime,
    int? unreadCount,
    bool? isOnline,
    String? onlineStatusText,
    bool? hasNewOrder,
    bool? hasReadTicks,
    String? orderId,
    String? orderStatusText,
    String? orderSummary,
    String? orderTime,
    List<SellerChatMessage>? messages,
  }) {
    return SellerConversationModel(
      id: id ?? this.id,
      buyerId: buyerId ?? this.buyerId,
      sellerId: sellerId ?? this.sellerId,
      buyerName: buyerName ?? this.buyerName,
      buyerAvatar: buyerAvatar ?? this.buyerAvatar,
      relatedProductId: relatedProductId ?? this.relatedProductId,
      productName: productName ?? this.productName,
      productWeight: productWeight ?? this.productWeight,
      productPrice: productPrice ?? this.productPrice,
      productStock: productStock ?? this.productStock,
      productImage: productImage ?? this.productImage,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      onlineStatusText: onlineStatusText ?? this.onlineStatusText,
      hasNewOrder: hasNewOrder ?? this.hasNewOrder,
      hasReadTicks: hasReadTicks ?? this.hasReadTicks,
      orderId: orderId ?? this.orderId,
      orderStatusText: orderStatusText ?? this.orderStatusText,
      orderSummary: orderSummary ?? this.orderSummary,
      orderTime: orderTime ?? this.orderTime,
      messages: messages ?? this.messages,
    );
  }
}
