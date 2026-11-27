import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/notifications/app_notification_manager.dart';
import 'package:foodrescue/core/theme/app_theme.dart';

/// Shared bottom sheet displaying live repository-backed notifications
/// for the active Buyer or Seller user.
Future<void> showNotificationCenterSheet(
  BuildContext context, {
  required UserRole role,
  VoidCallback? onOrdersTap,
  VoidCallback? onChatTap,
}) {
  final manager = AppNotificationManager();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: manager,
      builder: (ctx, _) {
        final notifications = manager.notificationsForRole(role);
        final unreadCount = manager.unreadCountForRole(role);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: Color(0xFF047857),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        role == UserRole.seller
                            ? 'Notifikasi Toko ($unreadCount baru)'
                            : 'Notifikasi Anda ($unreadCount baru)',
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                      ),
                    ),
                    if (unreadCount > 0)
                      TextButton(
                        key: const Key('mark_all_notifications_read'),
                        onPressed: () => manager.markAllAsRead(role),
                        child: const Text(
                          'Tandai Dibaca',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (notifications.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          color: Color(0xFF94A3B8),
                          size: 32,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Belum ada pembaruan pesanan atau pesan baru.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: notifications.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, index) {
                        final item = notifications[index];
                        final isChat =
                            item.type == AppNotificationType.chatMessage;
                        return InkWell(
                          onTap: () {
                            manager.markAsRead(
                              role: role,
                              notificationId: item.id,
                            );
                            Navigator.of(ctx).pop();
                            if (isChat) {
                              onChatTap?.call();
                            } else {
                              onOrdersTap?.call();
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: item.isRead
                                  ? const Color(0xFFF8FAFC)
                                  : const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: item.isRead
                                    ? const Color(0xFFE2E8F0)
                                    : const Color(0xFFBBF7D0),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isChat
                                      ? Icons.chat_bubble_outline_rounded
                                      : Icons.receipt_long_outlined,
                                  color: item.isRead
                                      ? const Color(0xFF64748B)
                                      : const Color(0xFF047857),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontFamily:
                                              AppTheme.headingFontFamily,
                                          fontSize: 13,
                                          fontWeight: item.isRead
                                              ? FontWeight.w600
                                              : FontWeight.bold,
                                          color: AppTheme.neutralColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: AppTheme.bodyFontFamily,
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF047857),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
