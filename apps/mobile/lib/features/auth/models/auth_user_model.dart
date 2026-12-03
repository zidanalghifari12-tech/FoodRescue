enum UserRole {
  buyer,
  seller,
}

enum AuthMethod {
  emailPassword,
  whatsappOtp,
  google,
}

class AuthUserModel {
  final String id;
  final UserRole role;
  final String name;
  final String phoneNumber;
  final String? email;
  final AuthMethod authMethod;
  final bool isAuthenticated;
  final String? storeName; // Untuk penjual

  const AuthUserModel({
    required this.id,
    required this.role,
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.authMethod,
    this.isAuthenticated = true,
    this.storeName,
  });

  bool get isBuyer => role == UserRole.buyer;
  bool get isSeller => role == UserRole.seller;

  AuthUserModel copyWith({
    String? id,
    UserRole? role,
    String? name,
    String? phoneNumber,
    String? email,
    AuthMethod? authMethod,
    bool? isAuthenticated,
    String? storeName,
  }) {
    return AuthUserModel(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      authMethod: authMethod ?? this.authMethod,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      storeName: storeName ?? this.storeName,
    );
  }
}
