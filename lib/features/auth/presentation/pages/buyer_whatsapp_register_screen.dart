import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_otp_verification_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_register_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_whatsapp_login_screen.dart';
import 'package:foodrescue/features/auth/presentation/widgets/app_logo_header.dart';

class BuyerWhatsappRegisterScreen extends StatefulWidget {
  const BuyerWhatsappRegisterScreen({super.key});

  @override
  State<BuyerWhatsappRegisterScreen> createState() =>
      _BuyerWhatsappRegisterScreenState();
}

class _BuyerWhatsappRegisterScreenState
    extends State<BuyerWhatsappRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();

  bool _agreedToTerms = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen(initialTabIndex: 1)),
      );
    }
  }

  void _navigateToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const BuyerWhatsappLoginScreen()),
    );
  }

  void _switchToEmailRegister() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const BuyerRegisterScreen()),
    );
  }

  void _handleRegister() async {
    setState(() {
      _showTermsError = !_agreedToTerms;
    });

    final isFormValid = _formKey.currentState?.validate() ?? false;

    if (isFormValid && _agreedToTerms) {
      final rawNumber = _whatsappController.text.trim();
      final cleanNumber = rawNumber.startsWith('0')
          ? rawNumber.substring(1)
          : rawNumber;
      final fullPhoneNumber = '+62 $cleanNumber';

      // Cek apakah nomor sudah terdaftar (Penjual maupun Pembeli)
      final existingAccount = AuthManager().findAccount(fullPhoneNumber);
      if (existingAccount != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existingAccount.role == UserRole.seller
                  ? 'Nomor WhatsApp ini sudah terdaftar sebagai Penjual. Gunakan nomor lain untuk akun Pembeli.'
                  : 'Nomor WhatsApp ini sudah terdaftar. Silakan masuk dengan WhatsApp.',
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Simpan data pendaftaran akun role buyer ke AuthManager
      final res = await AuthManager().registerBuyer(
        name: _nameController.text.trim(),
        phone: fullPhoneNumber,
        email: _emailController.text.trim().isNotEmpty
            ? _emailController.text.trim()
            : null,
        authMethod: AuthMethod.whatsappOtp,
      );

      if (!mounted) return;

      if (!res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.errorMessage ?? 'Gagal mendaftar via WhatsApp.',
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Lanjut ke verifikasi OTP WhatsApp
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BuyerOtpVerificationScreen(
            phoneNumber: fullPhoneNumber,
          ),
        ),
      );
    }
  }

  Widget _buildFieldLabel(String label, {bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.neutralColor,
          ),
          children: isRequired
              ? const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ]
              : null,
        ),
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
          'Daftar Akun Pembeli',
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
                    // Tab Masuk (unselected)
                    Expanded(
                      child: GestureDetector(
                        onTap: _navigateToLogin,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          alignment: Alignment.center,
                          child: const Text(
                            'Masuk',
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

                    // Tab Daftar (selected)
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
                          'Daftar',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Judul & Deskripsi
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
                      Icons.person_add_alt_1_outlined,
                      color: Color(0xFF047857),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Daftar via WhatsApp',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.neutralColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'Buat akun pembeli cepat dengan verifikasi OTP WhatsApp tanpa perlu kata sandi.',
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

              // Form Registrasi Pembeli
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
                      // Nama Lengkap
                      _buildFieldLabel('Nama Lengkap Anda'),
                      TextFormField(
                        controller: _nameController,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 14,
                          color: AppTheme.neutralColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Contoh: Parman Pratama',
                          hintStyle: const TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            color: Color(0xFF94A3B8),
                            fontSize: 13.5,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            color: Color(0xFF94A3B8),
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama lengkap wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Nomor WhatsApp Aktif
                      _buildFieldLabel('Nomor WhatsApp Aktif'),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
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
                                    child: Container(
                                        color: const Color(0xFFEF4444)),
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
                                controller: _whatsappController,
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
                      const SizedBox(height: 14),

                      // Email (Opsional)
                      _buildFieldLabel('Email (Opsional)', isRequired: false),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 14,
                          color: AppTheme.neutralColor,
                        ),
                        decoration: InputDecoration(
                          hintText: 'nama@email.com',
                          hintStyle: const TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            color: Color(0xFF94A3B8),
                            fontSize: 13.5,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                          prefixIcon: const Icon(
                            Icons.mail_outline_rounded,
                            color: Color(0xFF94A3B8),
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (value) {
                          if (value != null && value.trim().isNotEmpty) {
                            if (!value.contains('@') || !value.contains('.')) {
                              return 'Format email tidak valid';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Syarat & Ketentuan Checkbox
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _agreedToTerms,
                              activeColor: AppTheme.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _agreedToTerms = val ?? false;
                                  if (_agreedToTerms) {
                                    _showTermsError = false;
                                  }
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi FoodRescue sebagai Pembeli.',
                              style: TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 12,
                                color: _showTermsError
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF64748B),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_showTermsError) ...[
                        const SizedBox(height: 4),
                        const Padding(
                          padding: EdgeInsets.only(left: 32.0),
                          child: Text(
                            'Anda harus menyetujui syarat & ketentuan',
                            style: TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 11.5,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // Tombol Minta OTP & Lanjut
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _handleRegister,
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
                              Text(
                                'Kirim Kode OTP WhatsApp',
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
              const SizedBox(height: 18),

              // Opsi beralih ke registrasi email
              Center(
                child: TextButton.icon(
                  onPressed: _switchToEmailRegister,
                  icon: const Icon(
                    Icons.mail_outline_rounded,
                    size: 16,
                    color: Color(0xFF047857),
                  ),
                  label: const Text(
                    'Daftar menggunakan Email & Kata Sandi',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Link Kembali ke Masuk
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
                    onTap: _navigateToLogin,
                    child: const Text(
                      'Masuk via WhatsApp',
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
