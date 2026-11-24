import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/widgets/app_logo_header.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

class SellerRegisterSuccessScreen extends StatelessWidget {
  const SellerRegisterSuccessScreen({super.key});

  void _navigateToDashboard(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SellerMainScreen()),
      (route) => false,
    );
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const AuthScreen(initialTabIndex: 0),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo & Tagline Header
              const AppLogoHeader(
                logoHeight: 60,
                spacingAfterLogo: 8,
                spacingAfterTagline: 32,
              ),

              const Spacer(flex: 1),

              // Two-tone Checkmark Sukses
              Center(
                child: Container(
                  width: 108,
                  height: 108,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      color: Color(0xFF047857),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Judul Sukses
              Center(
                child: Text(
                  'Akun berhasil dibuat!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontFamily: AppTheme.headingFontFamily,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                        fontSize: 22,
                      ),
                ),
              ),
              const SizedBox(height: 10),

              // Deskripsi Sukses
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Selamat bergabung di Food Rescue. Akun penjual Anda sudah siap digunakan.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFamily: AppTheme.bodyFontFamily,
                          color: const Color(0xFF64748B),
                          height: 1.45,
                          fontSize: 13.5,
                        ),
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Tombol Utama: Lanjut ke Dashboard Penjual ->
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _navigateToDashboard(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF047857),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        'Lanjut ke Dashboard Penjual',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Tombol Sekunder: Kembali ke Menu Masuk
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () => _navigateToLogin(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: const Text(
                    'Kembali ke Menu Masuk',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
