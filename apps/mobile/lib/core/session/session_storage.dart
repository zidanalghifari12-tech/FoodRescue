import 'dart:convert';
import 'dart:io';

import 'package:foodrescue/core/domain/models/user_model.dart';

/// Lightweight local session snapshot storing only non-sensitive identity
/// metadata so active role and account can be restored across app restarts.
class SessionSnapshot {
  final String userId;
  final UserRole role;
  final AuthMethod authMethod;
  final DateTime savedAt;

  const SessionSnapshot({
    required this.userId,
    required this.role,
    required this.authMethod,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'role': role.name,
      'authMethod': authMethod.name,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  static SessionSnapshot? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final userId = json['userId']?.toString().trim() ?? '';
    final roleName = json['role']?.toString().trim() ?? '';
    final authName = json['authMethod']?.toString().trim() ?? '';
    final savedAtRaw = json['savedAt']?.toString().trim() ?? '';
    if (userId.isEmpty || roleName.isEmpty || savedAtRaw.isEmpty) {
      return null;
    }

    UserRole? role;
    for (final value in UserRole.values) {
      if (value.name == roleName) {
        role = value;
        break;
      }
    }
    if (role == null) return null;

    AuthMethod method = AuthMethod.emailPassword;
    for (final value in AuthMethod.values) {
      if (value.name == authName) {
        method = value;
        break;
      }
    }

    final savedAt = DateTime.tryParse(savedAtRaw);
    if (savedAt == null) return null;

    return SessionSnapshot(
      userId: userId,
      role: role,
      authMethod: method,
      savedAt: savedAt,
    );
  }
}

/// Abstract local session storage contract.
///
/// Limitation: In the mock/offline phase, session persistence uses lightweight
/// local storage (in-memory during automated tests or an unencrypted local
/// JSON file in app temp/cache directory at runtime) storing ONLY `{userId,
/// role, authMethod, savedAt}`. No passwords, password hashes, OTP codes, or
/// server refresh tokens are ever persisted here. Production migration should
/// swap this with encrypted platform storage + backend session/JWT tokens.
abstract class SessionStorage {
  Future<SessionSnapshot?> loadSession();
  Future<void> saveSession(SessionSnapshot snapshot);
  Future<void> clearSession();
  bool get isPersistentAcrossRestarts;
  String get limitationNote;
}

/// In-memory session store safe for isolated widget/unit tests and web fallback.
class InMemorySessionStorage implements SessionStorage {
  SessionSnapshot? _snapshot;

  @override
  bool get isPersistentAcrossRestarts => false;

  @override
  String get limitationNote =>
      'Sesi disimpan di memori sementara selama aplikasi berjalan (hilang saat proses ditutup).';

  @override
  Future<void> clearSession() async {
    _snapshot = null;
  }

  @override
  Future<SessionSnapshot?> loadSession() async => _snapshot;

  @override
  Future<void> saveSession(SessionSnapshot snapshot) async {
    _snapshot = snapshot;
  }
}

/// Local JSON file session store for simulated persistence across restarts
/// without requiring external native plugins.
class FileSessionStorage implements SessionStorage {
  final File _file;

  FileSessionStorage({File? file}) : _file = file ?? defaultSessionFile();

  static File defaultSessionFile() {
    return File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}foodrescue_local_session.json',
    );
  }

  @override
  bool get isPersistentAcrossRestarts => true;

  @override
  String get limitationNote =>
      'Simulasi sesi lokal JSON tanpa enkripsi keystore/backend JWT; hanya menyimpan userId, role, dan authMethod (tanpa kata sandi/OTP).';

  @override
  Future<SessionSnapshot?> loadSession() async {
    try {
      if (!await _file.exists()) return null;
      final raw = await _file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        await clearSession();
        return null;
      }
      final snapshot = SessionSnapshot.fromJson(decoded);
      if (snapshot == null) {
        await clearSession();
        return null;
      }
      return snapshot;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSession(SessionSnapshot snapshot) async {
    try {
      await _file.parent.create(recursive: true);
      await _file.writeAsString(jsonEncode(snapshot.toJson()), flush: true);
    } catch (_) {
      // Safe fallback when filesystem is restricted (e.g. sandboxed environments).
    }
  }

  @override
  Future<void> clearSession() async {
    try {
      if (await _file.exists()) {
        await _file.delete();
      }
    } catch (_) {
      // Safe no-op if already removed or inaccessible.
    }
  }
}
