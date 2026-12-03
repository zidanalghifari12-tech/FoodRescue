import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/session/session_storage.dart';

/// Shared authentication & active profile contract backed by mock storage today
/// and swappable to a remote authentication API in later phases.
abstract class AuthRepository implements Listenable {
  UserModel? get currentUser;
  bool get isAuthenticated;
  String? get lastErrorMessage;
  SessionStorage get sessionStorage;

  UserModel? getCurrentUserSync();
  UserModel getActiveBuyerSync();
  UserModel getActiveSellerSync();
  UserModel? findUserByIdSync(String userId);
  UserModel? findAccountByIdentifierSync(String identifier);

  Future<List<UserModel>> getUsers();
  Future<UserModel?> findAccountByIdentifier(String identifier);
  Future<UserModel?> getUserById(String userId);
  Future<SessionSnapshot?> getSavedSession();

  Future<UserModel?> loginWithEmailOrPhone({
    required String identifier,
    required String password,
  });

  Future<UserModel?> loginWithWhatsApp({
    required String phoneNumber,
    UserRole? expectedRole,
    String? name,
  });

  Future<UserModel?> loginWithGoogle({
    UserRole? expectedRole,
    String? email,
  });

  Future<UserModel?> restoreSession();

  Future<UserModel> registerBuyer({
    required String name,
    required String phone,
    required String email,
    required AuthMethod authMethod,
    String? password,
  });

  Future<UserModel> registerSeller({
    required String storeName,
    required String ownerName,
    required String storeAddress,
    required String phone,
    required String email,
    String? password,
  });

  Future<bool> resetPassword({
    required String identifier,
    required String newPassword,
  });

  Future<bool> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  });

  bool hasPasswordSync(String userId);
  bool isDuplicateEmail(String email, {String? excludeUserId});
  bool isDuplicatePhone(String phone, {String? excludeUserId});

  Future<void> updateUserProfile(UserModel user);
  Future<void> logout();
  Future<void> reset();
}
