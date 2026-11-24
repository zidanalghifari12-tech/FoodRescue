import 'package:flutter/material.dart';
import 'package:foodrescue/features/seller/models/seller_profile_model.dart';

class SellerProfileManager extends ChangeNotifier {
  static final SellerProfileManager _instance =
      SellerProfileManager._internal();
  factory SellerProfileManager() => _instance;

  SellerProfileManager._internal();

  static const SellerProfileModel _initialProfile = SellerProfileModel(
    id: 'seller_001',
    storeName: 'Toko Sayur Ibu Ida',
    ownerName: 'Ibu Ida',
    phone: '081234567890',
    email: 'tokosayur.ida@gmail.com',
    storeAddress: 'Jl. Pajajaran No. 45, Bandar Lampung',
    businessCategory: 'Sayur & Buah',
    operatingHours: 'Setiap Hari, 16.00 – 21.00 WIB',
    joinedSince: 'Penjual sejak Maret 2024',
    isVerified: true,
    isOpen: true,
    description: 'Sayur sisa pasar, diambil sore hari',
    categories: ['Sayur & Buah'],
    openDays: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
    pickupStartTime: '16.00',
    pickupEndTime: '21.00',
    locationLandmark: 'depan gerbang pasar',
    profileCompletionPercent: 60,
    orderNotificationEnabled: true,
  );

  SellerProfileModel _profile = _initialProfile;

  SellerProfileModel get profile => _profile;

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
    _profile = _profile.copyWith(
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
    notifyListeners();
  }

  void registerSeller({
    required String storeName,
    required String ownerName,
    required String storeAddress,
    required String phone,
    required String email,
  }) {
    _profile = _profile.copyWith(
      storeName: storeName,
      ownerName: ownerName,
      storeAddress: storeAddress,
      phone: phone,
      email: email,
      joinedSince: 'Penjual sejak November 2026',
      isVerified: true,
      isOpen: true,
    );
    notifyListeners();
  }

  void toggleStoreOpenStatus() {
    _profile = _profile.copyWith(isOpen: !_profile.isOpen);
    notifyListeners();
  }

  void toggleStoreStatus() => toggleStoreOpenStatus();

  void toggleOrderNotification(bool value) {
    _profile = _profile.copyWith(orderNotificationEnabled: value);
    notifyListeners();
  }

  void resetToDefault() {
    _profile = _initialProfile;
    notifyListeners();
  }
}
