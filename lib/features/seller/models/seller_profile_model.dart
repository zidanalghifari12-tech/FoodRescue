class SellerProfileModel {
  final String id;
  final String storeName;
  final String ownerName;
  final String phone;
  final String email;
  final String storeAddress;
  final String businessCategory;
  final String operatingHours;
  final String joinedSince;
  final String? avatarUrl;
  final bool isVerified;
  final bool isOpen;
  final String description;
  final List<String> categories;
  final List<String> openDays;
  final String pickupStartTime;
  final String pickupEndTime;
  final String locationLandmark;
  final int profileCompletionPercent;
  final bool orderNotificationEnabled;

  const SellerProfileModel({
    required this.id,
    required this.storeName,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.storeAddress,
    this.businessCategory = 'Sayur & Buah',
    this.operatingHours = 'Setiap Hari, 16.00 – 21.00 WIB',
    this.joinedSince = 'Penjual sejak Maret 2024',
    this.avatarUrl,
    this.isVerified = true,
    this.isOpen = true,
    this.description = 'Sayur sisa pasar, diambil sore hari',
    this.categories = const ['Sayur & Buah'],
    this.openDays = const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
    this.pickupStartTime = '16.00',
    this.pickupEndTime = '21.00',
    this.locationLandmark = 'depan gerbang pasar',
    this.profileCompletionPercent = 60,
    this.orderNotificationEnabled = true,
  });

  bool get isStoreOpen => isOpen;

  String get formattedOperatingHours =>
      'Setiap Hari, $pickupStartTime – $pickupEndTime WIB';

  SellerProfileModel copyWith({
    String? id,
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
    return SellerProfileModel(
      id: id ?? this.id,
      storeName: storeName ?? this.storeName,
      ownerName: ownerName ?? this.ownerName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      storeAddress: storeAddress ?? this.storeAddress,
      businessCategory: businessCategory ?? this.businessCategory,
      operatingHours: operatingHours ?? this.operatingHours,
      joinedSince: joinedSince ?? this.joinedSince,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isVerified: isVerified ?? this.isVerified,
      isOpen: isOpen ?? this.isOpen,
      description: description ?? this.description,
      categories: categories ?? this.categories,
      openDays: openDays ?? this.openDays,
      pickupStartTime: pickupStartTime ?? this.pickupStartTime,
      pickupEndTime: pickupEndTime ?? this.pickupEndTime,
      locationLandmark: locationLandmark ?? this.locationLandmark,
      profileCompletionPercent:
          profileCompletionPercent ?? this.profileCompletionPercent,
      orderNotificationEnabled:
          orderNotificationEnabled ?? this.orderNotificationEnabled,
    );
  }
}
