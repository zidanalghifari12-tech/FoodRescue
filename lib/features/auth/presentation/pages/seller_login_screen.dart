import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_otp_verification_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_register_screen.dart';
import 'package:foodrescue/features/auth/presentation/widgets/app_logo_header.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

class SellerLoginScreen extends StatefulWidget {
  const SellerLoginScreen({super.key});

  @override
  State<SellerLoginScreen> createState() => _SellerLoginScreenState();
}

class _SellerLoginScreenState extends State<SellerLoginScreen> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen(initialTabIndex: 0)),
      );
    }
  }

  void _navigateToRegister() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SellerRegisterScreen()),
    );
  }

  void _handleSendOtp() {
    if (_formKey.currentState?.validate() ?? false) {
      final rawNumber = _phoneController.text.trim();
      final cleanNumber = rawNumber.startsWith('0')
          ? rawNumber.substring(1)
          : rawNumber;
      final fullPhoneNumber = '+62 $cleanNumber';

      final existing = AuthManager().findAccount(fullPhoneNumber);
      if (existing == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nomor WhatsApp belum terdaftar sebagai Penjual. Silakan daftar toko terlebih dahulu.',
            ),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (existing.role == UserRole.buyer) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nomor WhatsApp ini terdaftar sebagai akun Pembeli. Silakan masuk melalui alur Pembeli.',
            ),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SellerOtpVerificationScreen(
            phoneNumber: fullPhoneNumber,
          ),
        ),
      );
    }
  }

  Future<void> _handleSocialLogin(String provider) async {
    final res = await AuthManager().loginWithGoogle(
      expectedRole: UserRole.seller,
    );
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SellerMainScreen()),
        (route) => false,
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.errorMessage ??
              'Simulasi: Masuk penjual dengan $provider belum tersedia untuk akun ini.',
          style: const TextStyle(fontFamily: AppTheme.bodyFontFamily),
        ),
        backgroundColor: const Color(0xFF64748B),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showEmailLoginDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Masuk dengan Email & Sandi',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontWeight: FontWeight.bold,
            color: AppTheme.neutralColor,
          ),
        ),
        content: const Text(
          'Anda dapat menggunakan menu masuk utama pada tab Masuk aplikasi untuk autentikasi menggunakan Email & Sandi.',
          style: TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            color: Color(0xFF64748B),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Tutup',
              style: TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const AuthScreen(initialTabIndex: 0),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Ke Form Masuk',
              style: TextStyle(fontFamily: AppTheme.headingFontFamily),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.neutralColor,
          ),
          onPressed: _handleBack,
        ),
        titleSpacing: 0,
        title: const Text(
          'Masuk Penjual',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.neutralColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo & Tagline Header
              const AppLogoHeader(
                logoHeight: 60,
                spacingAfterLogo: 8,
                spacingAfterTagline: 16,
              ),

              // Segmented Tab Masuk / Daftar
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Tab Masuk (selected)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Masuk',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),

                    // Tab Daftar (unselected)
                    Expanded(
                      child: GestureDetector(
                        onTap: _navigateToRegister,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          child: const Text(
                            'Daftar',
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Section Icon WhatsApp & Judul
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Color(0xFF047857),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Masuk via WhatsApp',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.neutralColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'Masukkan nomor WhatsApp terdaftar. Kami akan mengirimkan kode verifikasi 6–digit untuk melanjutkan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Card Putih Input WhatsApp
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Label: Nomor WhatsApp Aktif *
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: RichText(
                          text: const TextSpan(
                            text: 'Nomor WhatsApp Aktif',
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.neutralColor,
                            ),
                            children: [
                              TextSpan(
                                text: ' *',
                                style: TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Input Baris dengan Bendera +62
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            // Bendera Merah Putih
                            Container(
                              width: 22,
                              height: 15,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                  width: 0.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Container(color: const Color(0xFFEF4444)),
                                  ),
                                  Expanded(
                                    child: Container(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '+62',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 1,
                              height: 20,
                              color: const Color(0xFFCBD5E1),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 14,
                                  color: AppTheme.neutralColor,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '812–3456–7890',
                                  hintStyle: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    color: Color(0xFF94A3B8),
                                    fontSize: 13.5,
                                  ),
                                  filled: false,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 13),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                ),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.isEmpty) {
                                    return 'Nomor WhatsApp wajib diisi';
                                  }
                                  final digitsOnly =
                                      text.replaceAll(RegExp(r'[^0-9]'), '');
                                  if (digitsOnly.length < 8) {
                                    return 'Nomor WhatsApp minimal 8 digit angka';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Informasi Pengiriman OTP
                      Row(
                        children: const [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 15,
                            color: Color(0xFF047857),
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Kode OTP dikirim langsung lewat chat resmi Food Rescue',
                              style: TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Notice Box: Pastikan WhatsApp aktif di perangkat ini
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFF047857),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.check,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Pastikan WhatsApp aktif di perangkat ini',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.neutralColor,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Memudahkan verifikasi instan satu ketukan tanpa keluar aplikasi',
                                    style: TextStyle(
                                      fontFamily: AppTheme.bodyFontFamily,
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Tombol: Kirim Kode Verifikasi OTP ->
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _handleSendOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF047857),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Kirim Kode Verifikasi OTP',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Divider "atau masuk dengan alternatif"
              Row(
                children: [
                  const Expanded(
                    child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Text(
                      'atau masuk dengan alternatif',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 12,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Tombol Alternatif: Google & Email
              Row(
                children: [
                  // Google
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => _handleSocialLogin('Google'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEA4335),
                                shape: BoxShape.circle,
                              ),
                              child: const Text(
                                'G',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: AppTheme.headingFontFamily,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Google',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Email & Sandi
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: _showEmailLoginDialog,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.mail_outline_rounded,
                              color: Color(0xFF475569),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Email & Sandi',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Bottom Link "Sudah punya akun? Masuk Sekarang"
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Sudah punya akun? ',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Anda sudah berada di halaman Masuk Penjual',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text(
                      'Masuk Sekarang',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
