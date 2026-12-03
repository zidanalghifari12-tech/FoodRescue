import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/chat_repository.dart';
import 'package:foodrescue/core/domain/repositories/order_repository.dart';

enum AppNotificationType {
  orderUpdate,
  incomingOrder,
  chatMessage,
}

class AppNotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final AppNotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final String? referenceId;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.timestamp,
    required this.isRead,
    this.referenceId,
  });
}

/// Derives unified in-app notifications from [OrderRepository] and [ChatRepository]
/// strictly scoped to the active Buyer or Seller user without hardcoded counters.
class AppNotificationManager extends ChangeNotifier {
  static final AppNotificationManager _instance =
      AppNotificationManager._internal();
  factory AppNotificationManager() => _instance;

  AppNotificationManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
  }

  AuthRepository get _authRepository => RepositoryRegistry.instance.authRepository;
  OrderRepository get _orderRepository =>
      RepositoryRegistry.instance.orderRepository;
  ChatRepository get _chatRepository => RepositoryRegistry.instance.chatRepository;

  Object? _boundAuth;
  Object? _boundOrder;
  Object? _boundChat;

  final Map<String, Set<String>> _readIdsByUser = {};

  void _bindRepositories() {
    void rebind(Object? prev, Object next) {
      if (prev is Listenable && prev != next) {
        prev.removeListener(_onSourceChanged);
      }
      if (next is Listenable) {
        next.removeListener(_onSourceChanged);
        next.addListener(_onSourceChanged);
      }
    }

    rebind(_boundAuth, _authRepository);
    rebind(_boundOrder, _orderRepository);
    rebind(_boundChat, _chatRepository);
    _boundAuth = _authRepository;
    _boundOrder = _orderRepository;
    _boundChat = _chatRepository;
  }

  void _onSourceChanged() {
    notifyListeners();
  }

  UserModel _targetUserForRole(UserRole? role) {
    final current = _authRepository.getCurrentUserSync();
    if (current != null && (role == null || current.role == role)) {
      return current;
    }
    if (role == UserRole.seller) {
      return _authRepository.getActiveSellerSync();
    }
    return _authRepository.getActiveBuyerSync();
  }

  List<AppNotificationItem> notificationsForRole(UserRole role) {
    final user = _targetUserForRole(role);
    final readIds = _readIdsByUser[user.id] ?? const <String>{};
    final items = <AppNotificationItem>[];

    final orders = role == UserRole.seller
        ? _orderRepository.getSellerOrdersSync(user.id)
        : _orderRepository.getBuyerOrdersSync(user.id);

    for (final order in orders) {
      if (role == UserRole.seller) {
        if (order.status == UnifiedOrderStatus.pendingConfirmation ||
            order.status == UnifiedOrderStatus.readyForPickup) {
          final id = 'seller_order_${order.id}_${order.status.code}';
          final title = order.status == UnifiedOrderStatus.pendingConfirmation
              ? 'Pesanan Baru ${OrderModel.formatOrderNumber(order.orderNumber)}'
              : 'Menunggu Pengambilan ${OrderModel.formatOrderNumber(order.orderNumber)}';
          items.add(
            AppNotificationItem(
              id: id,
              title: title,
              subtitle:
                  '${order.buyerName} • ${order.primaryProductName} (${order.totalWeightKg} kg)',
              type: AppNotificationType.incomingOrder,
              timestamp: order.updatedAt ?? order.createdAt,
              isRead: readIds.contains(id),
              referenceId: order.id,
            ),
          );
        }
      } else {
        if (!order.status.isTerminal) {
          final id = 'buyer_order_${order.id}_${order.status.code}';
          items.add(
            AppNotificationItem(
              id: id,
              title:
                  '${OrderModel.formatOrderNumber(order.orderNumber)} • ${order.status.label}',
              subtitle: '${order.storeName} — ${order.primaryProductName}',
              type: AppNotificationType.orderUpdate,
              timestamp: order.updatedAt ?? order.createdAt,
              isRead: readIds.contains(id),
              referenceId: order.id,
            ),
          );
        }
      }
    }

    final threads = role == UserRole.seller
        ? _chatRepository.getThreadsForSellerSync(user.id)
        : _chatRepository.getThreadsForBuyerSync(user.id);

    for (final ChatThreadModel thread in threads) {
      final unread = thread.unreadCountFor(role);
      if (unread > 0) {
        final id = 'chat_${role.name}_${thread.id}_$unread';
        final counterparty =
            role == UserRole.seller ? thread.buyerName : thread.storeName;
        final latestSentAt = thread.chronologicalMessages.isNotEmpty
            ? (thread.chronologicalMessages.last.sentAt ?? DateTime.now())
            : DateTime.now();
        items.add(
          AppNotificationItem(
            id: id,
            title: 'Pesan baru dari $counterparty ($unread)',
            subtitle: thread.lastMessage,
            type: AppNotificationType.chatMessage,
            timestamp: latestSentAt,
            isRead: readIds.contains(id),
            referenceId: thread.id,
          ),
        );
      }
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(items);
  }

  int unreadCountForRole(UserRole role) {
    return notificationsForRole(role).where((item) => !item.isRead).length;
  }

  void markAsRead({
    required UserRole role,
    required String notificationId,
  }) {
    final user = _targetUserForRole(role);
    final set = _readIdsByUser.putIfAbsent(user.id, () => <String>{});
    if (set.add(notificationId)) {
      notifyListeners();
    }
  }

  void markAllAsRead(UserRole role) {
    final user = _targetUserForRole(role);
    final list = notificationsForRole(role);
    final set = _readIdsByUser.putIfAbsent(user.id, () => <String>{});
    var changed = false;
    for (final item in list) {
      if (set.add(item.id)) {
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  void reset() {
    _readIdsByUser.clear();
    notifyListeners();
  }
}
