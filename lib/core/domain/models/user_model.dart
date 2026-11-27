enum UserRole {
  buyer('buyer', 'Pembeli'),
  seller('seller', 'Penjual');

  const UserRole(this.code, this.label);

  final String code;
  final String label;

  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'seller':
      case 'penjual':
        return UserRole.seller;
      case 'buyer':
      case 'pembeli':
      default:
        return UserRole.buyer;
    }
  }
}

enum AuthMethod {
  emailPassword('email_password'),
  whatsappOtp('whatsapp_otp'),
  google('google');

  const AuthMethod(this.code);

  final String code;

  static AuthMethod fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'whatsapp_otp':
      case 'whatsappotp':
        return AuthMethod.whatsappOtp;
      case 'google':
        return AuthMethod.google;
      case 'email_password':
      case 'emailpassword':
      default:
        return AuthMethod.emailPassword;
    }
  }
}

/// Core domain model representing a Buyer or Seller account without UI types.
class UserModel {
  const UserModel({
    required this.id,
    required this.role,
    required this.name,
    required this.phoneNumber,
    required this.email,
    this.authMethod = AuthMethod.emailPassword,
    this.location = 'Bandar Lampung',
    this.memberSince,
    this.avatarUrl,
    this.avatarImagePath,
    this.isPushNotificationEnabled = true,
    this.storeName,
    this.storeAddress,
    this.operatingHours,
    this.storeDescription,
    this.isStoreOpen = true,
    this.isAuthenticated = false,
  });

  final String id;
  final UserRole role;
  final String name;
  final String phoneNumber;
  final String email;
  final AuthMethod authMethod;
  final String location;
  final String? memberSince;
  final String? avatarUrl;
  final String? avatarImagePath;
  final bool isPushNotificationEnabled;
  final String? storeName;
  final String? storeAddress;
  final String? operatingHours;
  final String? storeDescription;
  final bool isStoreOpen;
  final bool isAuthenticated;

  String get displayName =>
      role == UserRole.seller && (storeName?.isNotEmpty ?? false)
          ? storeName!
          : name;

  UserModel copyWith({
    String? id,
    UserRole? role,
    String? name,
    String? phoneNumber,
    String? email,
    AuthMethod? authMethod,
    String? location,
    String? memberSince,
    String? avatarUrl,
    String? avatarImagePath,
    bool clearAvatarImage = false,
    bool? isPushNotificationEnabled,
    String? storeName,
    String? storeAddress,
    String? operatingHours,
    String? storeDescription,
    bool? isStoreOpen,
    bool? isAuthenticated,
  }) {
    return UserModel(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      authMethod: authMethod ?? this.authMethod,
      location: location ?? this.location,
      memberSince: memberSince ?? this.memberSince,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarImagePath:
          clearAvatarImage ? null : (avatarImagePath ?? this.avatarImagePath),
      isPushNotificationEnabled:
          isPushNotificationEnabled ?? this.isPushNotificationEnabled,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      operatingHours: operatingHours ?? this.operatingHours,
      storeDescription: storeDescription ?? this.storeDescription,
      isStoreOpen: isStoreOpen ?? this.isStoreOpen,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role.code,
      'name': name,
      'phoneNumber': phoneNumber,
      'email': email,
      'authMethod': authMethod.code,
      'location': location,
      'memberSince': memberSince,
      'avatarUrl': avatarUrl,
      'avatarImagePath': avatarImagePath,
      'isPushNotificationEnabled': isPushNotificationEnabled,
      'storeName': storeName,
      'storeAddress': storeAddress,
      'operatingHours': operatingHours,
      'storeDescription': storeDescription,
      'isStoreOpen': isStoreOpen,
      'isAuthenticated': isAuthenticated,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String?),
      name: json['name'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      email: json['email'] as String? ?? '',
      authMethod: AuthMethod.fromString(json['authMethod'] as String?),
      location: json['location'] as String? ?? 'Bandar Lampung',
      memberSince: json['memberSince'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      avatarImagePath: json['avatarImagePath'] as String?,
      isPushNotificationEnabled:
          json['isPushNotificationEnabled'] as bool? ?? true,
      storeName: json['storeName'] as String?,
      storeAddress: json['storeAddress'] as String?,
      operatingHours: json['operatingHours'] as String?,
      storeDescription: json['storeDescription'] as String?,
      isStoreOpen: json['isStoreOpen'] as bool? ?? true,
      isAuthenticated: json['isAuthenticated'] as bool? ?? false,
    );
  }
}
