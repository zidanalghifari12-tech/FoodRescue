import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/security/password_hasher.dart';
import 'package:foodrescue/core/session/session_storage.dart';

/// Mock implementation of [AuthRepository] featuring salted password hashes,
/// duplicate email/phone validation, role-isolated login checks, and
/// lightweight local [SessionStorage] persistence.
class MockAuthRepository extends ChangeNotifier implements AuthRepository {
  final List<UserModel> _users = [];
  final Map<String, String> _passwordHashes = {};
  final SessionStorage _sessionStorage;

  String? _currentUserId;
  String? _lastErrorMessage;
  int _nextUserNumber = 100;

  MockAuthRepository({SessionStorage? sessionStorage})
      : _sessionStorage = sessionStorage ?? _createDefaultSessionStorage() {
    _initSeedData();
  }

  static SessionStorage _createDefaultSessionStorage() {
    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        return InMemorySessionStorage();
      }
      return FileSessionStorage();
    } catch (_) {
      return InMemorySessionStorage();
    }
  }

  @override
  SessionStorage get sessionStorage => _sessionStorage;

  @override
  String? get lastErrorMessage => _lastErrorMessage;

  void _initSeedData() {
    _users
      ..clear()
      ..addAll(MockSeedData.initialUsers());
    _passwordHashes.clear();

    for (final user in _users) {
      if (user.authMethod == AuthMethod.emailPassword) {
        _passwordHashes[user.id] = PasswordHasher.hashPassword('password123');
      }
    }

    _currentUserId = null;
    _lastErrorMessage = null;
    _nextUserNumber = 100;
  }

  /// Exposes stored password hashes strictly for unit security verification
  /// (confirms hashes are salted digests and never plaintext).
  @visibleForTesting
  String? debugGetPasswordHash(String userId) => _passwordHashes[userId];

  @override
  UserModel? get currentUser => getCurrentUserSync();

  @override
  bool get isAuthenticated => _currentUserId != null && currentUser != null;

  @override
  UserModel? getCurrentUserSync() {
    if (_currentUserId == null) return null;
    final found = findUserByIdSync(_currentUserId!);
    return found?.copyWith(isAuthenticated: true);
  }

  @override
  UserModel getActiveBuyerSync() {
    final current = getCurrentUserSync();
    if (current != null && current.role == UserRole.buyer) {
      return current;
    }
    return _users.firstWhere(
      (u) => u.id == MockSeedData.defaultBuyerId,
      orElse: () => _users.firstWhere((u) => u.role == UserRole.buyer),
    );
  }

  @override
  UserModel getActiveSellerSync() {
    final current = getCurrentUserSync();
    if (current != null && current.role == UserRole.seller) {
      return current;
    }
    return _users.firstWhere(
      (u) => u.id == MockSeedData.defaultSellerId,
      orElse: () => _users.firstWhere((u) => u.role == UserRole.seller),
    );
  }

  @override
  UserModel? findUserByIdSync(String userId) {
    for (final user in _users) {
      if (user.id == userId) return user;
    }
    return null;
  }

  String _normalizePhone(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('62') && digits.length > 2) {
      return '0${digits.substring(2)}';
    }
    if (digits.startsWith('8') && digits.length >= 8) {
      return '0$digits';
    }
    return digits;
  }

  bool _isPhoneFormatValid(String phone) {
    final normalized = _normalizePhone(phone);
    return normalized.length >= 9 && normalized.length <= 15;
  }

  @override
  UserModel? findAccountByIdentifierSync(String identifier) {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    final isEmail = trimmed.contains('@');
    final normalizedPhone = isEmail ? '' : _normalizePhone(trimmed);

    for (final user in _users) {
      if (isEmail && user.email.trim().toLowerCase() == lower) {
        return user;
      }
      if (!isEmail && normalizedPhone.isNotEmpty) {
        final userPhone = _normalizePhone(user.phoneNumber);
        if (userPhone.isNotEmpty && userPhone == normalizedPhone) {
          return user;
        }
      }
      // Fallback exact email match even if caller passed strange input
      if (!isEmail && user.email.trim().toLowerCase() == lower) {
        return user;
      }
    }
    return null;
  }

  @override
  bool isDuplicateEmail(String email, {String? excludeUserId}) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _users.any(
      (u) =>
          u.id != excludeUserId &&
          u.email.trim().toLowerCase() == normalized,
    );
  }

  @override
  bool isDuplicatePhone(String phone, {String? excludeUserId}) {
    final normalized = _normalizePhone(phone);
    if (normalized.isEmpty) return false;
    return _users.any((u) {
      if (u.id == excludeUserId) return false;
      final existing = _normalizePhone(u.phoneNumber);
      return existing.isNotEmpty && existing == normalized;
    });
  }

  @override
  bool hasPasswordSync(String userId) {
    final hash = _passwordHashes[userId];
    return hash != null && hash.isNotEmpty;
  }

  @override
  Future<List<UserModel>> getUsers() =>
      Future.value(List.unmodifiable(_users));

  @override
  Future<UserModel?> findAccountByIdentifier(String identifier) {
    return Future.value(findAccountByIdentifierSync(identifier));
  }

  @override
  Future<UserModel?> getUserById(String userId) {
    return Future.value(findUserByIdSync(userId));
  }

  @override
  Future<SessionSnapshot?> getSavedSession() => _sessionStorage.loadSession();

  Future<void> _persistSessionForUser(
    UserModel user, {
    required AuthMethod method,
  }) async {
    await _sessionStorage.saveSession(
      SessionSnapshot(
        userId: user.id,
        role: user.role,
        authMethod: method,
        savedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<UserModel?> loginWithEmailOrPhone({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty) {
      _lastErrorMessage = 'Email atau nomor WhatsApp wajib diisi.';
      return null;
    }
    if (password.isEmpty) {
      _lastErrorMessage = 'Kata sandi wajib diisi.';
      return null;
    }

    final existing = findAccountByIdentifierSync(trimmed);
    if (existing == null) {
      _lastErrorMessage =
          'Akun tidak ditemukan. Periksa email/nomor atau daftar akun baru.';
      return null;
    }

    final storedHash = _passwordHashes[existing.id];
    if (storedHash == null || storedHash.isEmpty) {
      if (existing.authMethod == AuthMethod.google) {
        _lastErrorMessage =
            'Akun ini terdaftar menggunakan Google. Gunakan tombol Google atau Lupa Kata Sandi.';
      } else {
        _lastErrorMessage =
            'Akun ini terdaftar menggunakan WhatsApp OTP. Masuk via WhatsApp atau atur kata sandi lewat Lupa Kata Sandi.';
      }
      return null;
    }

    if (!PasswordHasher.verifyPassword(password, storedHash)) {
      _lastErrorMessage =
          'Kata sandi salah. Silakan periksa kembali kata sandi Anda.';
      return null;
    }

    _lastErrorMessage = null;
    _currentUserId = existing.id;
    final authenticated = existing.copyWith(isAuthenticated: true);
    await _persistSessionForUser(
      authenticated,
      method: AuthMethod.emailPassword,
    );
    notifyListeners();
    return authenticated;
  }

  @override
  Future<UserModel?> loginWithWhatsApp({
    required String phoneNumber,
    UserRole? expectedRole,
    String? name,
  }) async {
    if (!_isPhoneFormatValid(phoneNumber)) {
      _lastErrorMessage = 'Nomor WhatsApp tidak valid.';
      return null;
    }

    final existing = findAccountByIdentifierSync(_normalizePhone(phoneNumber));
    if (existing == null) {
      _lastErrorMessage =
          'Nomor WhatsApp belum terdaftar. Silakan daftar akun terlebih dahulu.';
      return null;
    }

    if (expectedRole != null && existing.role != expectedRole) {
      _lastErrorMessage = existing.role == UserRole.seller
          ? 'Nomor WhatsApp ini terdaftar sebagai akun Penjual. Silakan masuk melalui alur Penjual, bukan Pembeli.'
          : 'Nomor WhatsApp ini terdaftar sebagai akun Pembeli. Silakan masuk melalui alur Pembeli, bukan Penjual.';
      return null;
    }

    _lastErrorMessage = null;
    _currentUserId = existing.id;
    final authenticated = existing.copyWith(isAuthenticated: true);
    await _persistSessionForUser(
      authenticated,
      method: AuthMethod.whatsappOtp,
    );
    notifyListeners();
    return authenticated;
  }

  @override
  Future<UserModel?> loginWithGoogle({
    UserRole? expectedRole,
    String? email,
  }) async {
    UserModel? matched;
    if (email != null && email.trim().isNotEmpty) {
      matched = findAccountByIdentifierSync(email.trim().toLowerCase());
      if (matched == null) {
        _lastErrorMessage =
            'Akun Google ($email) belum terdaftar di FoodRescue.';
        return null;
      }
    } else {
      final targetRole = expectedRole ?? UserRole.buyer;
      for (final user in _users) {
        if (user.role == targetRole && user.authMethod == AuthMethod.google) {
          matched = user;
          break;
        }
      }
      if (matched == null) {
        _lastErrorMessage = targetRole == UserRole.seller
            ? 'Belum ada akun Penjual yang tertaut dengan Google. Gunakan WhatsApp atau Email Penjual.'
            : 'Belum ada akun Pembeli yang tertaut dengan Google.';
        return null;
      }
    }

    if (expectedRole != null && matched.role != expectedRole) {
      _lastErrorMessage = matched.role == UserRole.seller
          ? 'Akun Google ini terdaftar sebagai Penjual. Silakan masuk melalui portal Penjual.'
          : 'Akun Google ini terdaftar sebagai Pembeli. Silakan masuk melalui portal Pembeli.';
      return null;
    }

    _lastErrorMessage = null;
    _currentUserId = matched.id;
    final authenticated = matched.copyWith(isAuthenticated: true);
    await _persistSessionForUser(authenticated, method: AuthMethod.google);
    notifyListeners();
    return authenticated;
  }

  @override
  Future<UserModel?> restoreSession() async {
    final snapshot = await _sessionStorage.loadSession();
    if (snapshot == null) {
      _currentUserId = null;
      return null;
    }

    final user = findUserByIdSync(snapshot.userId);
    if (user == null || user.role != snapshot.role) {
      await _sessionStorage.clearSession();
      _currentUserId = null;
      return null;
    }

    _lastErrorMessage = null;
    _currentUserId = user.id;
    notifyListeners();
    return user.copyWith(isAuthenticated: true);
  }

  @override
  Future<UserModel> registerBuyer({
    required String name,
    required String phone,
    required String email,
    required AuthMethod authMethod,
    String? password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final normalizedPhone =
        phone.trim().isEmpty ? '' : _normalizePhone(phone);

    if (trimmedName.isEmpty) {
      _lastErrorMessage = 'Nama lengkap wajib diisi.';
      throw StateError(_lastErrorMessage!);
    }
    if (trimmedEmail.isNotEmpty && isDuplicateEmail(trimmedEmail)) {
      _lastErrorMessage =
          'Email sudah terdaftar. Gunakan email lain atau silakan masuk.';
      throw StateError(_lastErrorMessage!);
    }
    if (normalizedPhone.isNotEmpty) {
      if (!_isPhoneFormatValid(normalizedPhone)) {
        _lastErrorMessage = 'Nomor WhatsApp tidak valid.';
        throw StateError(_lastErrorMessage!);
      }
      if (isDuplicatePhone(normalizedPhone)) {
        _lastErrorMessage =
            'Nomor WhatsApp sudah terdaftar. Gunakan nomor lain atau silakan masuk.';
        throw StateError(_lastErrorMessage!);
      }
    }
    if (authMethod == AuthMethod.emailPassword &&
        (password == null || password.length < 8)) {
      _lastErrorMessage = 'Kata sandi minimal 8 karakter.';
      throw StateError(_lastErrorMessage!);
    }

    final newUser = UserModel(
      id: 'buyer_${++_nextUserNumber}',
      role: UserRole.buyer,
      name: trimmedName,
      phoneNumber: normalizedPhone,
      email: trimmedEmail.isEmpty
          ? 'buyer$_nextUserNumber@foodrescue.local'
          : trimmedEmail,
      authMethod: authMethod,
      location: 'Bandar Lampung',
      memberSince: 'Pembeli baru hari ini',
      isPushNotificationEnabled: true,
      isAuthenticated: true,
    );

    _users.add(newUser);
    if (password != null && password.isNotEmpty) {
      _passwordHashes[newUser.id] = PasswordHasher.hashPassword(password);
    }

    _lastErrorMessage = null;
    _currentUserId = newUser.id;
    await _persistSessionForUser(newUser, method: authMethod);
    notifyListeners();
    return newUser;
  }

  @override
  Future<UserModel> registerSeller({
    required String storeName,
    required String ownerName,
    required String storeAddress,
    required String phone,
    required String email,
    String? password,
  }) async {
    final trimmedStore = storeName.trim();
    final trimmedOwner = ownerName.trim();
    final trimmedAddress = storeAddress.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final normalizedPhone = _normalizePhone(phone);

    if (trimmedStore.isEmpty || trimmedOwner.isEmpty || trimmedAddress.isEmpty) {
      _lastErrorMessage = 'Nama toko, pemilik, dan alamat wajib diisi.';
      throw StateError(_lastErrorMessage!);
    }
    if (!_isPhoneFormatValid(normalizedPhone)) {
      _lastErrorMessage = 'Nomor WhatsApp tidak valid.';
      throw StateError(_lastErrorMessage!);
    }
    if (trimmedEmail.isNotEmpty && isDuplicateEmail(trimmedEmail)) {
      _lastErrorMessage =
          'Email sudah terdaftar. Gunakan email lain atau silakan masuk.';
      throw StateError(_lastErrorMessage!);
    }
    if (isDuplicatePhone(normalizedPhone)) {
      _lastErrorMessage =
          'Nomor WhatsApp sudah terdaftar. Gunakan nomor lain atau silakan masuk.';
      throw StateError(_lastErrorMessage!);
    }
    if (password != null && password.isNotEmpty && password.length < 8) {
      _lastErrorMessage = 'Kata sandi minimal 8 karakter.';
      throw StateError(_lastErrorMessage!);
    }

    final effectiveMethod =
        (password != null && password.isNotEmpty)
            ? AuthMethod.emailPassword
            : AuthMethod.whatsappOtp;

    final newUser = UserModel(
      id: 'seller_${++_nextUserNumber}',
      role: UserRole.seller,
      name: trimmedOwner,
      phoneNumber: normalizedPhone,
      email: trimmedEmail.isEmpty
          ? 'seller$_nextUserNumber@foodrescue.local'
          : trimmedEmail,
      authMethod: effectiveMethod,
      location: 'Bandar Lampung',
      memberSince: 'Penjual baru hari ini',
      isPushNotificationEnabled: true,
      storeName: trimmedStore,
      storeAddress: trimmedAddress,
      operatingHours: 'Setiap Hari, 16.00 – 21.00 WIB',
      storeDescription: 'Surplus pangan segar harian dari $trimmedStore.',
      isStoreOpen: true,
      isAuthenticated: true,
    );

    _users.add(newUser);
    if (password != null && password.isNotEmpty) {
      _passwordHashes[newUser.id] = PasswordHasher.hashPassword(password);
    }

    _lastErrorMessage = null;
    _currentUserId = newUser.id;
    await _persistSessionForUser(newUser, method: effectiveMethod);
    notifyListeners();
    return newUser;
  }

  @override
  Future<bool> resetPassword({
    required String identifier,
    required String newPassword,
  }) async {
    final user = findAccountByIdentifierSync(identifier);
    if (user == null) {
      _lastErrorMessage =
          'Akun dengan email atau nomor WhatsApp tersebut tidak ditemukan.';
      return false;
    }
    if (newPassword.length < 8) {
      _lastErrorMessage = 'Kata sandi baru minimal 8 karakter.';
      return false;
    }

    _passwordHashes[user.id] = PasswordHasher.hashPassword(newPassword);
    _lastErrorMessage = null;
    notifyListeners();
    return true;
  }

  @override
  Future<bool> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = findUserByIdSync(userId);
    if (user == null) {
      _lastErrorMessage = 'Akun tidak ditemukan.';
      return false;
    }
    if (newPassword.length < 8) {
      _lastErrorMessage = 'Kata sandi baru minimal 8 karakter.';
      return false;
    }

    final existingHash = _passwordHashes[userId];
    if (existingHash != null && existingHash.isNotEmpty) {
      if (!PasswordHasher.verifyPassword(oldPassword, existingHash)) {
        _lastErrorMessage = 'Kata sandi lama tidak sesuai.';
        return false;
      }
    }

    _passwordHashes[userId] = PasswordHasher.hashPassword(newPassword);
    _lastErrorMessage = null;
    notifyListeners();
    return true;
  }

  @override
  Future<void> updateUserProfile(UserModel user) async {
    if (user.email.trim().isNotEmpty &&
        isDuplicateEmail(user.email, excludeUserId: user.id)) {
      _lastErrorMessage = 'Email sudah digunakan oleh akun lain.';
      throw StateError(_lastErrorMessage!);
    }
    if (user.phoneNumber.trim().isNotEmpty &&
        isDuplicatePhone(user.phoneNumber, excludeUserId: user.id)) {
      _lastErrorMessage = 'Nomor WhatsApp sudah digunakan oleh akun lain.';
      throw StateError(_lastErrorMessage!);
    }

    final sanitizedPhone =
        user.phoneNumber.trim().isEmpty ? '' : _normalizePhone(user.phoneNumber);
    final sanitized = user.copyWith(
      email: user.email.trim().toLowerCase(),
      phoneNumber: sanitizedPhone,
    );

    final index = _users.indexWhere((item) => item.id == sanitized.id);
    if (index >= 0) {
      _users[index] = sanitized;
    } else {
      _users.add(sanitized);
    }
    _lastErrorMessage = null;
    notifyListeners();
  }

  @override
  Future<void> logout() async {
    _currentUserId = null;
    _lastErrorMessage = null;
    notifyListeners();
    await _sessionStorage.clearSession();
  }

  @override
  Future<void> reset() async {
    await _sessionStorage.clearSession();
    _initSeedData();
    notifyListeners();
  }
}
