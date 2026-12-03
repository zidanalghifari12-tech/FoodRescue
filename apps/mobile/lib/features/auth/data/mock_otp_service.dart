import 'dart:async';

/// Abstraksi layanan OTP untuk memudahkan integrasi dengan
/// WhatsApp Business API resmi / penyedia OTP pihak ketiga di masa mendatang.
abstract class OtpService {
  Future<bool> sendOtp(String phoneNumber);
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  });
  Future<bool> resendOtp(String phoneNumber);
}

/// Implementasi default / mock untuk simulasi OTP aplikasi FoodRescue.
class DefaultOtpService implements OtpService {
  static const String defaultMockOtp = '742589';
  static const String invalidMockOtp = '000000';

  @override
  Future<bool> sendOtp(String phoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  @override
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final trimmed = otpCode.trim();
    if (trimmed.length != 6) {
      return false;
    }

    if (trimmed == invalidMockOtp || trimmed == '999999') {
      return false;
    }

    final isNumeric = RegExp(r'^[0-9]{6}$').hasMatch(trimmed);
    return isNumeric;
  }

  @override
  Future<bool> resendOtp(String phoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }
}

/// Facade statis MockOtpService untuk kemudahan akses dan backward-compatibility.
class MockOtpService {
  static final OtpService _service = DefaultOtpService();

  static const String defaultMockOtp = DefaultOtpService.defaultMockOtp;
  static const String invalidMockOtp = DefaultOtpService.invalidMockOtp;

  static Future<bool> sendOtp(String phoneNumber) =>
      _service.sendOtp(phoneNumber);

  static Future<bool> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) =>
      _service.verifyOtp(phoneNumber: phoneNumber, otpCode: otpCode);

  static Future<bool> resendOtp(String phoneNumber) =>
      _service.resendOtp(phoneNumber);
}
