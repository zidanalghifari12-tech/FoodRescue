import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/features/seller/models/seller_profile_model.dart';

class _SellerExtendedMetadata {
  final String businessCategory;
  final String joinedSince;
  final List<String> categories;
  final List<String> openDays;
  final String pickupStartTime;
  final String pickupEndTime;
  final String locationLandmark;
  final int profileCompletionPercent;

  const _SellerExtendedMetadata({
    this.businessCategory = 'Sayur & Buah',
    this.joinedSince = 'Penjual sejak Maret 2024',
    this.categories = const ['Sayur & Buah'],
    this.openDays = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
    this.pickupStartTime = '16.00',
    this.pickupEndTime = '21.00',
    this.locationLandmark = 'depan gerbang pasar',
    this.profileCompletionPercent = 60,
  });

  _SellerExtendedMetadata copyWith({
    String? businessCategory,
    String? joinedSince,
    List<String>? categories,
    List<String>? openDays,
    String? pickupStartTime,
    String? pickupEndTime,
    String? locationLandmark,
    int? profileCompletionPercent,
  }) {
    return _SellerExtendedMetadata(
      businessCategory: businessCategory ?? this.businessCategory,
      joinedSince: joinedSince ?? this.joinedSince,
      categories: categories ?? this.categories,
      openDays: openDays ?? this.openDays,
      pickupStartTime: pickupStartTime ?? this.pickupStartTime,
      pickupEndTime: pickupEndTime ?? this.pickupEndTime,
      locationLandmark: locationLandmark ?? this.locationLandmark,
      profileCompletionPercent:
          profileCompletionPercent ?? this.profileCompletionPercent,
    );
  }
}

/// Shared Seller store profile manager synchronized per seller account with [AuthRepository].
class SellerProfileManager extends ChangeNotifier {
  static final SellerProfileManager _instance = SellerProfileManager._internal();
  factory SellerProfileManager() => _instance;

  AuthRepository? _boundRepository;

  SellerProfileManager._internal() {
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

  final Map<String, _SellerExtendedMetadata> _extrasBySellerId = {};
  SellerProfileModel? _guestOverride;

  void _onAuthChanged() {
    notifyListeners();
  }

  (String, String) _extractHours(String? operatingHours) {
    if (operatingHours == null) return ('16.00', '21.00');
    final matches =
        RegExp(r'(\d{2}\.\d{2})').allMatches(operatingHours).toList();
    if (matches.length >= 2) {
      return (matches[0].group(1)!, matches[1].group(1)!);
    }
    return ('16.00', '21.00');
  }

  String _inferCategory(domain.UserModel user) {
    final store = (user.storeName ?? '').toLowerCase();
    if (store.contains('bakery') || store.contains('roti')) {
      return 'Roti & Kue';
    }
    if (store.contains('tahu') || store.contains('kelapa')) {
      return 'Bahan Olahan & Ampas';
    }
    if (store.contains('dapur') || store.contains('mbg')) {
      return 'Sisa Masakan Layak';
    }
    if (store.contains('beras')) {
      return 'Dedak & Bekatul';
    }
    return 'Sayur & Buah';
  }

  SellerProfileModel _fromDomainSeller(domain.UserModel user) {
    final (start, end) = _extractHours(user.operatingHours);
    final category = _inferCategory(user);
    final extra = _extrasBySellerId[user.id] ??
        _SellerExtendedMetadata(
          businessCategory: category,
          joinedSince: user.memberSince ?? 'Penjual sejak Maret 2024',
          categories: [category],
          pickupStartTime: start,
          pickupEndTime: end,
          locationLandmark: user.storeAddress ?? user.location,
        );

    return SellerProfileModel(
      id: user.id,
      storeName: user.storeName ?? user.name,
      ownerName: user.name,
      phone: user.phoneNumber,
      email: user.email,
      storeAddress: user.storeAddress ?? user.location,
      businessCategory: extra.businessCategory,
      operatingHours: user.operatingHours ??
          'Setiap Hari, ${extra.pickupStartTime} – ${extra.pickupEndTime} WIB',
      joinedSince: extra.joinedSince,
      avatarUrl: user.avatarUrl,
      isVerified: true,
      isOpen: user.isStoreOpen,
      description:
          user.storeDescription ?? 'Sayur sisa pasar, diambil sore hari',
      categories: extra.categories,
      openDays: extra.openDays,
      pickupStartTime: extra.pickupStartTime,
      pickupEndTime: extra.pickupEndTime,
      locationLandmark: extra.locationLandmark,
      profileCompletionPercent: extra.profileCompletionPercent,
      orderNotificationEnabled: user.isPushNotificationEnabled,
    );
  }

  SellerProfileModel get profile {
    final current = _authRepository.getCurrentUserSync();
    if (current != null && current.role == domain.UserRole.seller) {
      return _fromDomainSeller(current);
    }
    if (_guestOverride != null) {
      return _guestOverride!;
    }
    return _fromDomainSeller(_authRepository.getActiveSellerSync());
  }

  void syncFromDomainUser(domain.UserModel user) {
    if (user.role != domain.UserRole.seller) return;
    _guestOverride = null;
    notifyListeners();
  }

  void updateProfile({
    String? storeName,
    String? ownerName,
    String? phone,
    String? email,
    String? storeAddress,
    String? businessCategory,
    String? operatingHours,
    String? joinedSince,
    String? avatarUrl,
    bool? isVerified,
    bool? isOpen,
    String? description,
    List<String>? categories,
    List<String>? openDays,
    String? pickupStartTime,
    String? pickupEndTime,
    String? locationLandmark,
    int? profileCompletionPercent,
    bool? orderNotificationEnabled,
  }) {
    final currentDomain = _authRepository.getCurrentUserSync();
    final activeSeller =
        (currentDomain != null && currentDomain.role == domain.UserRole.seller)
            ? currentDomain
            : _authRepository.getActiveSellerSync();

    final currentProfile = profile;
    final updated = currentProfile.copyWith(
      storeName: storeName,
      ownerName: ownerName,
      phone: phone,
      email: email,
      storeAddress: storeAddress,
      businessCategory: businessCategory,
      operatingHours: operatingHours,
      joinedSince: joinedSince,
      avatarUrl: avatarUrl,
      isVerified: isVerified,
      isOpen: isOpen,
      description: description,
      categories: categories,
      openDays: openDays,
      pickupStartTime: pickupStartTime,
      pickupEndTime: pickupEndTime,
      locationLandmark: locationLandmark,
      profileCompletionPercent: profileCompletionPercent,
      orderNotificationEnabled: orderNotificationEnabled,
    );

    _extrasBySellerId[activeSeller.id] = _SellerExtendedMetadata(
      businessCategory: updated.businessCategory,
      joinedSince: updated.joinedSince,
      categories: updated.categories,
      openDays: updated.openDays,
      pickupStartTime: updated.pickupStartTime,
      pickupEndTime: updated.pickupEndTime,
      locationLandmark: updated.locationLandmark,
      profileCompletionPercent: updated.profileCompletionPercent,
    );

    final formattedHours = operatingHours ??
        ((pickupStartTime != null || pickupEndTime != null)
            ? 'Setiap Hari, ${updated.pickupStartTime} – ${updated.pickupEndTime} WIB'
            : updated.operatingHours);

    if (currentDomain != null && currentDomain.role == domain.UserRole.seller) {
      _authRepository.updateUserProfile(
        activeSeller.copyWith(
          storeName: updated.storeName,
          name: updated.ownerName,
          phoneNumber: updated.phone,
          email: updated.email,
          storeAddress: updated.storeAddress,
          operatingHours: formattedHours,
          storeDescription: updated.description,
          isStoreOpen: updated.isOpen,
          isPushNotificationEnabled: updated.orderNotificationEnabled,
          avatarUrl: updated.avatarUrl,
        ),
      );
    } else {
      _authRepository.updateUserProfile(
        activeSeller.copyWith(
          storeName: updated.storeName,
          name: updated.ownerName,
          phoneNumber: updated.phone,
          email: updated.email,
          storeAddress: updated.storeAddress,
          operatingHours: formattedHours,
          storeDescription: updated.description,
          isStoreOpen: updated.isOpen,
          isPushNotificationEnabled: updated.orderNotificationEnabled,
          avatarUrl: updated.avatarUrl,
        ),
      );
      _guestOverride = updated.copyWith(operatingHours: formattedHours);
    }

    notifyListeners();
  }

  Future<String?> saveProfileChanges({
    required String storeName,
    required String ownerName,
    required String phone,
    required String email,
    required String storeAddress,
    String? businessCategory,
    String? operatingHours,
    String? description,
    String? pickupStartTime,
    String? pickupEndTime,
    String? locationLandmark,
  }) async {
    try {
      updateProfile(
        storeName: storeName,
        ownerName: ownerName,
        phone: phone,
        email: email,
        storeAddress: storeAddress,
        businessCategory: businessCategory,
        operatingHours: operatingHours,
        description: description,
        pickupStartTime: pickupStartTime,
        pickupEndTime: pickupEndTime,
        locationLandmark: locationLandmark,
      );
      return null;
    } on StateError catch (err) {
      return err.message;
    }
  }

  void registerSeller({
    required String storeName,
    required String ownerName,
    required String phone,
    required String email,
    required String storeAddress,
    String? operatingHours,
  }) {
    updateProfile(
      storeName: storeName,
      ownerName: ownerName,
      phone: phone,
      email: email,
      storeAddress: storeAddress,
      operatingHours: operatingHours ?? 'Setiap Hari, 16.00 – 21.00 WIB',
      joinedSince: 'Penjual baru hari ini',
      profileCompletionPercent: 40,
      isOpen: true,
    );
  }

  void toggleStoreOpenStatus() {
    updateProfile(isOpen: !profile.isOpen);
  }

  void toggleStoreStatus() => toggleStoreOpenStatus();

  void toggleOrderNotification(bool value) {
    updateProfile(orderNotificationEnabled: value);
  }

  void clearSessionState() {
    _guestOverride = null;
    notifyListeners();
  }

  void resetToDefault() {
    _extrasBySellerId.clear();
    _guestOverride = null;
    notifyListeners();
  }
}
