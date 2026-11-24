/// Layanan verifikasi OTP simulasi (mock) terpisah agar nantinya
/// mudah digantikan dengan integrasi API / WhatsApp Business API nyata.
class MockOtpService {
  MockOtpService._();

  static const String defaultMockOtp = '742589';

  /// Memvalidasi kode OTP yang diinput pengguna.
  /// Menerima OTP mock default '742589' atau 6 digit angka sembarang untuk pengujian.
  static Future<bool> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) async {
    // Simulasi jeda network
    await Future.delayed(const Duration(milliseconds: 600));

    final trimmed = otpCode.trim();
    if (trimmed.length != 6) {
      return false;
    }

    // Kode harus berupa 6 angka
    final isNumeric = RegExp(r'^[0-9]{6}$').hasMatch(trimmed);
    return isNumeric;
  }

  /// Simulasi pengiriman ulang kode OTP
  static Future<bool> resendOtp(String phoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }
}
