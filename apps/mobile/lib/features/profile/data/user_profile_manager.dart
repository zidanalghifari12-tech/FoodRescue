import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/features/profile/models/user_profile_model.dart';

/// Shared Buyer profile state synchronized with active account in [AuthRepository].
class UserProfileManager extends ChangeNotifier {
  static final UserProfileManager _instance = UserProfileManager._internal();
  factory UserProfileManager() => _instance;

  AuthRepository? _boundRepository;

  UserProfileManager._internal() {
    _bindRepository();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepository);
  }

  void _bindRepository() {
    if (_boundRepository != null && _boundRepository != _authRepository) {
      _boundRepository!.removeListener(_onAuthChanged);
    }
    _boundRepository = _authRepository;
    _authRepository.removeListener(_onAuthChanged);
    _authRepository.addListener(_onAuthChanged);
  }

  AuthRepository get _authRepository => RepositoryRegistry.instance.authRepository;

  UserProfileModel? _guestOverride;

  void _onAuthChanged() {
    notifyListeners();
  }

  UserProfileModel _fromDomainUser(domain.UserModel user) {
    final avatarPath =
        (user.avatarImagePath != null && user.avatarImagePath!.trim().isNotEmpty)
            ? user.avatarImagePath
            : null;
    return UserProfileModel(
      id: user.id,
      name: user.name,
      email: user.email,
      phone: user.phoneNumber,
      memberSince: user.memberSince ?? 'Pembeli sejak Maret 2024',
      location: user.location,
      avatarUrl: user.avatarUrl,
      avatarImagePath: avatarPath,
      isPushNotificationEnabled: user.isPushNotificationEnabled,
    );
  }

  UserProfileModel get profile {
    final current = _authRepository.getCurrentUserSync();
    if (current != null && current.role == domain.UserRole.buyer) {
      return _fromDomainUser(current);
    }
    return _guestOverride ?? _fromDomainUser(_authRepository.getActiveBuyerSync());
  }

  void syncFromDomainUser(domain.UserModel user) {
    if (user.role != domain.UserRole.buyer) return;
    _guestOverride = null;
    notifyListeners();
  }

  void setPushNotification(bool enabled) {
    final current = _authRepository.getCurrentUserSync();
    if (current != null && current.role == domain.UserRole.buyer) {
      _authRepository.updateUserProfile(
        current.copyWith(isPushNotificationEnabled: enabled),
      );
    } else {
      _guestOverride = profile.copyWith(isPushNotificationEnabled: enabled);
    }
    notifyListeners();
  }

  void updateProfile({
    String? name,
    String? email,
    String? phone,
    String? memberSince,
    String? location,
    String? avatarUrl,
    String? avatarImagePath,
    bool clearAvatarImage = false,
  }) {
    final base = profile;
    final next = base.copyWith(
      name: name,
      email: email,
      phone: phone,
      memberSince: memberSince,
      location: location,
      avatarUrl: avatarUrl,
      avatarImagePath: avatarImagePath,
      clearAvatarImage: clearAvatarImage,
    );

    final current = _authRepository.getCurrentUserSync();
    if (current != null && current.role == domain.UserRole.buyer) {
      _authRepository.updateUserProfile(
        current.copyWith(
          name: next.name,
          email: next.email,
          phoneNumber: next.phone,
          memberSince: next.memberSince,
          location: next.location,
          avatarUrl: next.avatarUrl,
          avatarImagePath: clearAvatarImage ? '' : (next.avatarImagePath ?? ''),
        ),
      );
    } else {
      _guestOverride = next;
    }
    notifyListeners();
  }

  Future<String?> saveProfileChanges({
    required String name,
    required String email,
    required String phone,
    String? location,
    String? avatarImagePath,
    bool clearAvatarImage = false,
  }) async {
    try {
      final current = _authRepository.getCurrentUserSync();
      final target = (current != null && current.role == domain.UserRole.buyer)
          ? current
          : _authRepository.getActiveBuyerSync();

      final updatedDomain = target.copyWith(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        phoneNumber: phone.trim(),
        location: location ?? target.location,
        avatarImagePath: clearAvatarImage ? '' : avatarImagePath,
      );
      await _authRepository.updateUserProfile(updatedDomain);
      if (current == null || current.role != domain.UserRole.buyer) {
        _guestOverride = _fromDomainUser(updatedDomain);
      }
      notifyListeners();
      return null;
    } on StateError catch (err) {
      return err.message;
    }
  }

  void clearSessionState() {
    _guestOverride = null;
    notifyListeners();
  }

  void resetToDefault() {
    _guestOverride = null;
    notifyListeners();
  }
}
