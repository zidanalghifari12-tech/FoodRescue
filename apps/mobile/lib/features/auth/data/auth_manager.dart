import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/session/session_storage.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';

class AuthResult {
  final bool success;
  final AuthUserModel? user;
  final String? errorMessage;

  UserRole? get role => user?.role;

  const AuthResult({
    required this.success,
    this.user,
    this.errorMessage,
  });

  factory AuthResult.failure(String message) => AuthResult(
        success: false,
        errorMessage: message,
      );

  factory AuthResult.success(AuthUserModel user) => AuthResult(
        success: true,
        user: user,
      );
}

/// Centralized Authentication State Manager bridging UI forms, role guards,
/// local session restore, and shared [AuthRepository].
class AuthManager extends ChangeNotifier {
  static final AuthManager _instance = AuthManager._internal();
  factory AuthManager() => _instance;

  AuthRepository? _boundRepository;

  AuthManager._internal() {
    _bindRepository();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepository);
  }

  void _bindRepository() {
    if (_boundRepository != null && _boundRepository != _authRepository) {
      _boundRepository!.removeListener(_onRepositoryChanged);
    }
    _boundRepository = _authRepository;
    _authRepository.removeListener(_onRepositoryChanged);
    _authRepository.addListener(_onRepositoryChanged);
  }

  bool _wasExplicitlyLoggedOut = false;

  AuthRepository get _authRepository => RepositoryRegistry.instance.authRepository;

  void _onRepositoryChanged() {
    notifyListeners();
  }

  AuthUserModel? get currentUser =>
      _toAuthUser(_authRepository.getCurrentUserSync());

  domain.UserRole? get currentRole =>
      _authRepository.getCurrentUserSync()?.role;

  bool get isAuthenticated => _authRepository.isAuthenticated;
  bool get isBuyer => currentUser?.role == UserRole.buyer;
  bool get isSeller => currentUser?.role == UserRole.seller;
  bool get wasExplicitlyLoggedOut => _wasExplicitlyLoggedOut;
  bool get currentUserHasPassword {
    final id = _authRepository.getCurrentUserSync()?.id;
    return id != null && _authRepository.hasPasswordSync(id);
  }

  SessionStorage get sessionStorage => _authRepository.sessionStorage;

  domain.UserModel getActiveBuyerSync() => _authRepository.getActiveBuyerSync();
  domain.UserModel getActiveSellerSync() => _authRepository.getActiveSellerSync();

  AuthUserModel? _toAuthUser(domain.UserModel? user) {
    if (user == null) return null;
    return AuthUserModel(
      id: user.id,
      role: user.role == domain.UserRole.seller
          ? UserRole.seller
          : UserRole.buyer,
      name: user.name,
      phoneNumber: user.phoneNumber,
      email: user.email,
      authMethod: switch (user.authMethod) {
        domain.AuthMethod.emailPassword => AuthMethod.emailPassword,
        domain.AuthMethod.whatsappOtp => AuthMethod.whatsappOtp,
        domain.AuthMethod.google => AuthMethod.google,
      },
      isAuthenticated: user.isAuthenticated,
      storeName: user.storeName,
    );
  }

  domain.UserRole _toDomainRole(UserRole role) {
    return role == UserRole.seller
        ? domain.UserRole.seller
        : domain.UserRole.buyer;
  }

  domain.AuthMethod _toDomainMethod(AuthMethod method) {
    return switch (method) {
      AuthMethod.emailPassword => domain.AuthMethod.emailPassword,
      AuthMethod.whatsappOtp => domain.AuthMethod.whatsappOtp,
      AuthMethod.google => domain.AuthMethod.google,
    };
  }

  String normalizePhoneNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('62') && digits.length > 2) {
      return '0${digits.substring(2)}';
    }
    if (digits.startsWith('8') && digits.length >= 8) {
      return '0$digits';
    }
    return digits;
  }

  AuthUserModel? findAccount(String identifier) {
    final found = _authRepository.findAccountByIdentifierSync(identifier);
    return _toAuthUser(found);
  }

  Future<bool> restoreSession() async {
    final restored = await _authRepository.restoreSession();
    if (restored == null) {
      return false;
    }
    _wasExplicitlyLoggedOut = false;
    _syncProfileFromDomainUser(restored);
    notifyListeners();
    return true;
  }

  Future<AuthResult> loginWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty) {
      return AuthResult.failure('Email atau nomor WhatsApp wajib diisi.');
    }
    if (password.isEmpty) {
      return AuthResult.failure('Kata sandi wajib diisi.');
    }

    final domainUser = await _authRepository.loginWithEmailOrPhone(
      identifier: trimmed,
      password: password,
    );
    if (domainUser == null) {
      return AuthResult.failure(
        _authRepository.lastErrorMessage ??
            'Email/nomor atau kata sandi tidak valid.',
      );
    }

    _wasExplicitlyLoggedOut = false;
    _syncProfileFromDomainUser(domainUser);
    notifyListeners();
    return AuthResult.success(_toAuthUser(domainUser)!);
  }

  Future<AuthResult> loginWithWhatsApp({
    required String phoneNumber,
    UserRole? expectedRole,
    String? name,
  }) async {
    final cleanPhone = normalizePhoneNumber(phoneNumber);
    if (cleanPhone.isEmpty || cleanPhone.length < 9) {
      return AuthResult.failure('Nomor WhatsApp tidak valid.');
    }

    final loggedIn = await _authRepository.loginWithWhatsApp(
      phoneNumber: cleanPhone,
      expectedRole: expectedRole != null ? _toDomainRole(expectedRole) : null,
      name: name,
    );
    if (loggedIn == null) {
      return AuthResult.failure(
        _authRepository.lastErrorMessage ??
            'Nomor WhatsApp belum terdaftar atau tidak sesuai peran akun.',
      );
    }

    _wasExplicitlyLoggedOut = false;
    _syncProfileFromDomainUser(loggedIn);
    notifyListeners();
    return AuthResult.success(_toAuthUser(loggedIn)!);
  }

  Future<AuthResult> loginWithGoogle({
    UserRole? expectedRole,
    String? email,
  }) async {
    final loggedIn = await _authRepository.loginWithGoogle(
      expectedRole: expectedRole != null ? _toDomainRole(expectedRole) : null,
      email: email,
    );
    if (loggedIn == null) {
      return AuthResult.failure(
        _authRepository.lastErrorMessage ?? 'Masuk dengan Google gagal.',
      );
    }

    _wasExplicitlyLoggedOut = false;
    _syncProfileFromDomainUser(loggedIn);
    notifyListeners();
    return AuthResult.success(_toAuthUser(loggedIn)!);
  }

  Future<AuthResult> registerBuyer({
    required String name,
    required String phone,
    String? email,
    String? password,
    required AuthMethod authMethod,
  }) async {
    try {
      final buyer = await _authRepository.registerBuyer(
        name: name.trim(),
        phone: phone.trim(),
        email: (email ?? '').trim(),
        password: password,
        authMethod: _toDomainMethod(authMethod),
      );
      _wasExplicitlyLoggedOut = false;
      _syncProfileFromDomainUser(buyer);
      notifyListeners();
      return AuthResult.success(_toAuthUser(buyer)!);
    } on StateError catch (err) {
      return AuthResult.failure(err.message);
    }
  }

  Future<AuthResult> registerSeller({
    required String storeName,
    required String ownerName,
    required String storeAddress,
    required String phone,
    required String email,
    String? password,
  }) async {
    try {
      final seller = await _authRepository.registerSeller(
        storeName: storeName.trim(),
        ownerName: ownerName.trim(),
        storeAddress: storeAddress.trim(),
        phone: phone.trim(),
        email: email.trim(),
        password: password,
      );
      _wasExplicitlyLoggedOut = false;
      _syncProfileFromDomainUser(seller);
      notifyListeners();
      return AuthResult.success(_toAuthUser(seller)!);
    } on StateError catch (err) {
      return AuthResult.failure(err.message);
    }
  }

  Future<AuthResult> resetPassword({
    required String identifier,
    required String newPassword,
  }) async {
    final ok = await _authRepository.resetPassword(
      identifier: identifier.trim(),
      newPassword: newPassword,
    );
    if (!ok) {
      return AuthResult.failure(
        _authRepository.lastErrorMessage ?? 'Gagal mereset kata sandi.',
      );
    }
    final account = findAccount(identifier.trim());
    return AuthResult(success: true, user: account);
  }

  Future<AuthResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = _authRepository.getCurrentUserSync();
    if (user == null) {
      return AuthResult.failure('Silakan masuk terlebih dahulu.');
    }
    final ok = await _authRepository.changePassword(
      userId: user.id,
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    if (!ok) {
      return AuthResult.failure(
        _authRepository.lastErrorMessage ?? 'Gagal mengubah kata sandi.',
      );
    }
    return AuthResult(success: true, user: _toAuthUser(user));
  }

  void _syncProfileFromDomainUser(domain.UserModel user) {
    if (user.role == domain.UserRole.seller) {
      SellerProfileManager().syncFromDomainUser(user);
    } else {
      UserProfileManager().syncFromDomainUser(user);
    }
  }

  Future<void> logout() async {
    final departingUserId = _authRepository.getCurrentUserSync()?.id;
    _wasExplicitlyLoggedOut = true;
    await _authRepository.logout();
    CartManager().clearSessionState(buyerId: departingUserId);
    UserProfileManager().clearSessionState();
    SellerProfileManager().clearSessionState();
    notifyListeners();
  }

  void resetToDefault() {
    _wasExplicitlyLoggedOut = false;
    _authRepository.logout();
    CartManager().resetToDefault();
    UserProfileManager().resetToDefault();
    SellerProfileManager().resetToDefault();
    notifyListeners();
  }
}
