import 'dart:convert';
import 'dart:math';

import 'package:foodrescue/core/domain/models/order_model.dart';

/// Structured pickup QR payload excluding buyer personal data.
class PickupQrPayload {
  const PickupQrPayload({
    this.version = currentVersion,
    required this.orderId,
    required this.token,
  });

  static const int currentVersion = 1;

  final int version;
  final String orderId;
  final String token;

  String toJsonString() {
    return jsonEncode({
      'v': version,
      'orderId': OrderModel.normalizeId(orderId),
      'token': token.trim(),
    });
  }
}

/// Generates, encodes, and strictly parses FoodRescue pickup QR payloads
/// and single-use pickup tokens.
class PickupPayloadCodec {
  PickupPayloadCodec._();

  static const String _tokenAlphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  static final Random _secureRandom = _createRandom();

  static Random _createRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random();
    }
  }

  /// Generates a unique high-entropy verification token (`FRP-XXXX-XXXX`).
  static String generatePickupToken({Set<String>? existingTokens}) {
    while (true) {
      final first = List.generate(
        4,
        (_) => _tokenAlphabet[_secureRandom.nextInt(_tokenAlphabet.length)],
      ).join();
      final second = List.generate(
        4,
        (_) => _tokenAlphabet[_secureRandom.nextInt(_tokenAlphabet.length)],
      ).join();
      final candidate = 'FRP-$first-$second';
      if (existingTokens == null || !existingTokens.contains(candidate)) {
        return candidate;
      }
    }
  }

  static String encode({
    required String orderId,
    required String token,
    int version = PickupQrPayload.currentVersion,
  }) {
    return PickupQrPayload(
      version: version,
      orderId: OrderModel.normalizeId(orderId),
      token: token.trim(),
    ).toJsonString();
  }

  /// Strictly parses a structured JSON pickup QR payload.
  /// Rejects plain order IDs, malformed strings, unsupported versions, and empty fields.
  static PickupQrPayload? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || !trimmed.startsWith('{')) {
      return null;
    }

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final versionRaw = decoded['v'];
      final orderIdRaw = decoded['orderId'];
      final tokenRaw = decoded['token'];

      if (versionRaw is! int ||
          versionRaw < 1 ||
          versionRaw > PickupQrPayload.currentVersion) {
        return null;
      }
      if (orderIdRaw is! String || tokenRaw is! String) {
        return null;
      }

      final normalizedOrderId = OrderModel.normalizeId(orderIdRaw);
      final normalizedToken = tokenRaw.trim();

      if (normalizedOrderId.isEmpty || normalizedToken.length < 6) {
        return null;
      }

      return PickupQrPayload(
        version: versionRaw,
        orderId: normalizedOrderId,
        token: normalizedToken,
      );
    } catch (_) {
      return null;
    }
  }
}
