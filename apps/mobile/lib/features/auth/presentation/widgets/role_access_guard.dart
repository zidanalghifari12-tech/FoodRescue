import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

/// Guards role-specific pages against cross-role navigation and stale post-logout access.
///
/// Behavior:
/// - If authenticated with a different [UserRole], access is always blocked and
///   the user is directed back to their own role's home screen or login.
/// - If unauthenticated after an explicit logout (or when [requireAuth] is true),
///   access is blocked and the user must sign in again.
/// - When mounted directly in unauthenticated test previews without prior login
///   or logout and [requireAuth] is false, [child] renders normally.
class RoleAccessGuard extends StatelessWidget {
  final UserRole requiredRole;
  final Widget child;
  final bool requireAuth;
  final String? featureLabel;

  const RoleAccessGuard({
    super.key,
    required this.requiredRole,
    required this.child,
    this.requireAuth = false,
    this.featureLabel,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthManager(),
      builder: (context, _) {
        final auth = AuthManager();
        final isAuthenticated = auth.isAuthenticated;
        final currentRole = auth.currentRole;

        if (isAuthenticated && currentRole != null && currentRole != requiredRole) {
          return _BlockedAccessScaffold(
            title: 'Akses Ditolak',
            message: requiredRole == UserRole.seller
                ? 'Halaman ini khusus untuk akun Penjual. Akun Anda saat ini masuk sebagai Pembeli.'
                : 'Halaman ini khusus untuk akun Pembeli. Akun Anda saat ini masuk sebagai Penjual.',
            primaryButtonLabel: currentRole == UserRole.seller
                ? 'Kembali ke Dashboard Penjual'
                : 'Kembali ke Beranda Pembeli',
            onPrimaryPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) => currentRole == UserRole.seller
                      ? const SellerMainScreen()
                      : const BuyerHomeScreen(),
                ),
                (route) => false,
              );
            },
            secondaryButtonLabel: 'Keluar & Ganti Akun',
            onSecondaryPressed: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
          );
        }

        if (!isAuthenticated && (requireAuth || auth.wasExplicitlyLoggedOut)) {
          return _BlockedAccessScaffold(
            title: 'Sesi Berakhir',
            message: featureLabel != null
                ? 'Silakan masuk terlebih dahulu untuk mengakses $featureLabel.'
                : 'Sesi Anda telah berakhir. Silakan masuk kembali untuk melanjutkan.',
            primaryButtonLabel: 'Masuk ke Akun',
            onPrimaryPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (route) => false,
              );
            },
          );
        }

        return child;
      },
    );
  }
}

class _BlockedAccessScaffold extends StatelessWidget {
  final String title;
  final String message;
  final String primaryButtonLabel;
  final VoidCallback onPrimaryPressed;
  final String? secondaryButtonLabel;
  final VoidCallback? onSecondaryPressed;

  const _BlockedAccessScaffold({
    required this.title,
    required this.message,
    required this.primaryButtonLabel,
    required this.onPrimaryPressed,
    this.secondaryButtonLabel,
    this.onSecondaryPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: onPrimaryPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      primaryButtonLabel,
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (secondaryButtonLabel != null && onSecondaryPressed != null) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: onSecondaryPressed,
                    child: Text(
                      secondaryButtonLabel!,
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        color: Color(0xFFDC2626),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
