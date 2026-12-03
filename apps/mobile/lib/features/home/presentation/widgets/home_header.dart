import 'dart:io';

import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/notifications/app_notification_manager.dart';
import 'package:foodrescue/core/notifications/notification_center_sheet.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/profile/presentation/pages/buyer_profile_page.dart';
import 'package:foodrescue/features/profile/presentation/pages/edit_profile_page.dart';

class HomeHeader extends StatelessWidget {
  final VoidCallback? onNotificationTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onLocationTap;

  const HomeHeader({
    super.key,
    this.onNotificationTap,
    this.onProfileTap,
    this.onLocationTap,
  });

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildAvatarContent(String name, String? imagePath) {
    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return ClipOval(
          child: Image.file(
            file,
            width: 30,
            height: 30,
            fit: BoxFit.cover,
          ),
        );
      }
    }
    return Text(
      _initialsFor(name),
      style: const TextStyle(
        fontFamily: AppTheme.headingFontFamily,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: Color(0xFF047857),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileManager = UserProfileManager();
    final notificationManager = AppNotificationManager();

    return ListenableBuilder(
      listenable: Listenable.merge([profileManager, notificationManager]),
      builder: (context, _) {
        final profile = profileManager.profile;
        final unreadCount =
            notificationManager.unreadCountForRole(UserRole.buyer);

        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 6.0),
          child: Row(
            children: [
              // Compact FoodRescue Logo
              Image.asset(
                'assets/images/food_rescue.png',
                height: 34,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),

              // Compact Area Pakan Selector Pill (left-aligned, shrinks safely on long text)
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    key: const Key('home_header_location_button'),
                    onTap: onLocationTap ??
                        () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const EditProfilePage(),
                            ),
                          );
                        },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: AppTheme.primaryColor,
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'AREA PAKAN',
                                  style: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF94A3B8),
                                    letterSpacing: 0.5,
                                    height: 1.1,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        profile.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily:
                                              AppTheme.headingFontFamily,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.neutralColor,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 14,
                                      color: Color(0xFF64748B),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Minimal Notification Bell with Red Dot Indicator
              InkWell(
                key: const Key('home_header_notification_button'),
                onTap: onNotificationTap ??
                    () => showNotificationCenterSheet(
                          context,
                          role: UserRole.buyer,
                        ),
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: AppTheme.neutralColor,
                        size: 22,
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          top: 5,
                          right: 5,
                          child: Container(
                            key: const Key('buyer_notification_badge'),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Compact Profile Avatar (no thick border)
              GestureDetector(
                key: const Key('home_header_profile_avatar'),
                onTap: onProfileTap ??
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BuyerProfilePage(),
                        ),
                      );
                    },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFEF3C7),
                    border: Border.all(
                      color: const Color(0xFFD1FAE5),
                      width: 1.0,
                    ),
                  ),
                  child: Center(
                    child: _buildAvatarContent(
                      profile.name,
                      profile.avatarImagePath,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
