import 'dart:convert';
import 'dart:math';

/// Pure-Dart salted one-way password hasher with iterated 256-bit mixing
/// and constant-time comparison so plaintext passwords are never stored.
class PasswordHasher {
  PasswordHasher._();

  static const String _schemeVersion = 'fr-hash256-v1';
  static const int _defaultRounds = 512;
  static const int _stateWords = 8;

  static final Random _secureRandom = Random.secure();

  /// Generates a random 128-bit hex salt using a CSPRNG.
  static String generateSalt({int byteLength = 16}) {
    final buffer = StringBuffer();
    for (var i = 0; i < byteLength; i++) {
      final byte = _secureRandom.nextInt(256);
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// Computes a salted one-way hash string formatted as:
  /// `fr-hash256-v1$<salt>$<rounds>$<64-hex-chars>`.
  static String hashPassword(
    String password, {
    String? salt,
    int rounds = _defaultRounds,
  }) {
    final effectiveSalt =
        (salt == null || salt.isEmpty) ? generateSalt() : salt;
    final effectiveRounds = rounds < 1 ? 1 : rounds;
    final digest = _computeDigestHex(
      password: password,
      salt: effectiveSalt,
      rounds: effectiveRounds,
    );
    return '$_schemeVersion\$$effectiveSalt\$$effectiveRounds\$$digest';
  }

  /// Verifies [password] against [storedHash] using constant-time comparison.
  static bool verifyPassword(String password, String storedHash) {
    if (password.isEmpty || storedHash.isEmpty) return false;
    final parts = storedHash.split('\$');
    if (parts.length != 4 || parts[0] != _schemeVersion) {
      return false;
    }
    final salt = parts[1];
    final rounds = int.tryParse(parts[2]);
    final expectedHex = parts[3];
    if (salt.isEmpty || rounds == null || rounds < 1 || expectedHex.length != 64) {
      return false;
    }

    final actualHex = _computeDigestHex(
      password: password,
      salt: salt,
      rounds: rounds,
    );
    return _constantTimeEquals(actualHex, expectedHex);
  }

  static String _computeDigestHex({
    required String password,
    required String salt,
    required int rounds,
  }) {
    final inputBytes = utf8.encode('$salt\u0000$password');
    final state = List<int>.generate(
      _stateWords,
      (index) => (0x9E3779B9 * (index + 1) + 0x517CC1B7) & 0xFFFFFFFF,
    );

    void absorb(List<int> bytes, int stepBias) {
      for (var i = 0; i < bytes.length; i++) {
        final lane = (i + stepBias) % _stateWords;
        final prev = state[(lane + _stateWords - 1) % _stateWords];
        final value = bytes[i] & 0xFF;
        var mixed = (state[lane] ^ ((value + 1) * 0x01000193) ^ _rotRight(prev, 7)) &
            0xFFFFFFFF;
        mixed = ((mixed * 0x85EBCA6B) & 0xFFFFFFFF) ^ _rotRight(mixed, 13);
        state[lane] = mixed & 0xFFFFFFFF;
      }

      // Cross-lane permutation
      for (var lane = 0; lane < _stateWords; lane++) {
        final a = state[lane];
        final b = state[(lane + 1) % _stateWords];
        final c = state[(lane + 3) % _stateWords];
        final next = (a + _rotRight(b ^ 0xC2B2AE35, 11) + (c * 0x27D4EB2F)) &
            0xFFFFFFFF;
        state[lane] = next ^ _rotRight(next, 16);
      }
    }

    absorb(inputBytes, 0);
    for (var round = 0; round < rounds; round++) {
      final roundBytes = <int>[
        round & 0xFF,
        (round >> 8) & 0xFF,
        ...inputBytes,
      ];
      absorb(roundBytes, round % _stateWords);
    }

    final hex = StringBuffer();
    for (final word in state) {
      hex.write((word & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0'));
    }
    return hex.toString();
  }

  static int _rotRight(int value, int shift) {
    final v = value & 0xFFFFFFFF;
    return ((v >> shift) | ((v << (32 - shift)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
