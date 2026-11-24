import 'package:flutter/foundation.dart';
import '../models/seller_chat_model.dart';

class SellerChatManager extends ChangeNotifier {
  static final SellerChatManager _instance = SellerChatManager._internal();
  factory SellerChatManager() => _instance;

  SellerChatManager._internal() {
    reset();
  }

  final List<SellerConversationModel> _conversations = [];

  List<SellerConversationModel> get conversations =>
      List.unmodifiable(_conversations);

  int get totalCount => 12;

  int get unreadCount {
    final count = _conversations.fold<int>(0, (sum, c) => sum + c.unreadCount);
    // In initial state, ensure it matches the 3 badge on Belum Dibaca and BottomNav Chat
    return count > 0 ? count + 1 : 0;
  }

  int get unreadConversationsCount {
    return _conversations.where((c) => c.unreadCount > 0).length + 1;
  }

  int get newOrdersCount {
    return _conversations.where((c) => c.hasNewOrder).length;
  }

  void reset() {
    _conversations.clear();
    _conversations.addAll([
      // 1. Herman Wijaya (Online, Unread: 1, New Order: true)
      const SellerConversationModel(
        id: 'chat_herman',
        buyerName: 'Herman Wijaya',
        productName: 'Sayuran Hijau & Kol',
        productWeight: '3Kg',
        productPrice: 1000,
        productStock: '3 Kg tersedia',
        productImage: 'assets/images/vegetables.png',
        lastMessage: 'Siap Bu, Saya sudah pesan 1Kg. ....',
        lastMessageTime: '09:22',
        unreadCount: 1,
        isOnline: true,
        onlineStatusText: 'Online • Merespon Cepat',
        hasNewOrder: true,
        orderId: '#FR-88219',
        orderStatusText: 'Pesanan #FR-88219 Dikonfirmasi',
        orderSummary: '1Kg Sisa Sayuran & Kol',
        orderTime: '09:12',
        messages: [
          SellerChatMessage(
            id: 'msg_1',
            text:
                'Halo Bu, Saya tertarik buat ambil 2 kg. Bisa saya ambil jam 10 ini?',
            isSeller: false,
            time: '09:10',
          ),
          SellerChatMessage(
            id: 'msg_2',
            text: 'Dan untuk alamat lengkap tokonya ada di sebelah mana ya Bu?',
            isSeller: false,
            time: '09:10',
          ),
          SellerChatMessage(
            id: 'msg_3',
            text:
                'Bisa Pak, dan untuk alamat lengkapnya ada di Pasar Tempel Jalan Caringin, bandar Lampung (dekat ayam potong mas Mull)',
            isSeller: true,
            time: '09:21',
          ),
          SellerChatMessage(
            id: 'msg_4',
            text: 'Siap Bu, Saya sudah pesan 1Kg. Terimakasih!',
            isSeller: false,
            time: '09:10',
          ),
          SellerChatMessage(
            id: 'msg_5',
            text: '',
            isSeller: false,
            time: '09:12',
            isOrderCard: true,
            orderId: '#FR-88219',
            orderTitle: 'Pesanan #FR-88219 Dikonfirmasi',
            orderSubtitle: '1Kg Sisa Sayuran & Kol',
            orderTime: '09:12',
          ),
        ],
      ),

      // 2. Juned Pratama (Offline, Unread: 1, New Order: true)
      const SellerConversationModel(
        id: 'chat_juned',
        buyerName: 'Juned Pratama',
        productName: 'Sayuran Hijau & Kol',
        productWeight: '1Kg',
        productPrice: 1000,
        productStock: '5 Kg tersedia',
        productImage: 'assets/images/vegetables.png',
        lastMessage: 'Terima kasih infonya Bu.',
        lastMessageTime: 'Kemarin',
        unreadCount: 1,
        isOnline: false,
        onlineStatusText: 'Offline',
        hasNewOrder: true,
        orderId: '#FR-88220',
        orderStatusText: 'Pesanan #FR-88220 Dikonfirmasi',
        orderSummary: '1Kg Sayuran Hijau & Kol',
        orderTime: 'Kemarin, 14:00',
        messages: [
          SellerChatMessage(
            id: 'juned_msg_1',
            text: 'Halo Bu Ida, apa sayur kol masih tersedia?',
            isSeller: false,
            time: 'Kemarin 13:45',
          ),
          SellerChatMessage(
            id: 'juned_msg_2',
            text: 'Masih Pak, silakan dipesan ya.',
            isSeller: true,
            time: 'Kemarin 13:50',
          ),
          SellerChatMessage(
            id: 'juned_msg_3',
            text: 'Terima kasih infonya Bu.',
            isSeller: false,
            time: 'Kemarin',
          ),
        ],
      ),

      // 3. Siti Sarah (Offline, Unread: 0, New Order: false)
      const SellerConversationModel(
        id: 'chat_siti',
        buyerName: 'Siti Sarah',
        productName: 'Sayuran Hijau & Kol',
        productWeight: '1Kg',
        productPrice: 1000,
        productStock: '2 Kg tersedia',
        productImage: 'assets/images/vegetables.png',
        lastMessage: 'Terimakasih',
        lastMessageTime: 'Senin',
        unreadCount: 0,
        isOnline: false,
        onlineStatusText: 'Offline',
        hasNewOrder: false,
        orderId: '#FR-88215',
        orderStatusText: 'Pesanan #FR-88215 Selesai',
        orderSummary: '1Kg Sayuran Hijau',
        orderTime: 'Senin, 10:00',
        messages: [
          SellerChatMessage(
            id: 'siti_msg_1',
            text: 'Terimakasih',
            isSeller: false,
            time: 'Senin',
          ),
        ],
      ),

      // 4. Rina Wulandari (Offline, Unread: 0, New Order: false, Read checkmark)
      const SellerConversationModel(
        id: 'chat_rina',
        buyerName: 'Rina Wulandari',
        productName: 'Sayuran Hijau & Kol',
        productWeight: '2Kg',
        productPrice: 1000,
        productStock: '4 Kg tersedia',
        productImage: 'assets/images/vegetables.png',
        lastMessage: 'Baik, pesanan sudah diterima.',
        lastMessageTime: '12 Mar',
        unreadCount: 0,
        isOnline: false,
        onlineStatusText: 'Offline',
        hasNewOrder: false,
        hasReadTicks: true,
        orderId: '#FR-88210',
        orderStatusText: 'Pesanan #FR-88210 Selesai',
        orderSummary: '2Kg Sayuran Hijau & Kol',
        orderTime: '12 Mar, 11:30',
        messages: [
          SellerChatMessage(
            id: 'rina_msg_1',
            text: 'Baik, pesanan sudah diterima.',
            isSeller: false,
            time: '12 Mar',
          ),
        ],
      ),
    ]);
    notifyListeners();
  }

  List<SellerConversationModel> getFilteredConversations({
    required String filter,
    String query = '',
  }) {
    List<SellerConversationModel> result = List.from(_conversations);

    // Filter type
    if (filter == 'Belum Dibaca') {
      result = result.where((c) => c.unreadCount > 0).toList();
    } else if (filter == 'Pesanan Baru') {
      result = result.where((c) => c.hasNewOrder).toList();
    }

    // Search query
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      result = result.where((c) {
        return c.buyerName.toLowerCase().contains(q) ||
            c.lastMessage.toLowerCase().contains(q) ||
            c.productName.toLowerCase().contains(q);
      }).toList();
    }

    return result;
  }

  SellerConversationModel? getConversationById(String id) {
    try {
      return _conversations.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  void markAsRead(String id) {
    final index = _conversations.indexWhere((c) => c.id == id);
    if (index != -1 && _conversations[index].unreadCount > 0) {
      _conversations[index] = _conversations[index].copyWith(unreadCount: 0);
      notifyListeners();
    }
  }

  void sendMessage(String conversationId, String text) {
    if (text.trim().isEmpty) return;

    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) return;

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final newMessage = SellerChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      text: text.trim(),
      isSeller: true,
      time: timeStr,
    );

    final updatedMessages = List<SellerChatMessage>.from(_conversations[index].messages)
      ..add(newMessage);

    _conversations[index] = _conversations[index].copyWith(
      lastMessage: text.trim(),
      lastMessageTime: timeStr,
      hasReadTicks: true,
      messages: updatedMessages,
    );

    notifyListeners();
  }
}
