import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';

/// Shared simulated Change Password modal for both Buyer and Seller accounts.
Future<void> showChangePasswordDialog(BuildContext context) {
  final oldController = TextEditingController();
  final newController = TextEditingController();
  final confirmController = TextEditingController();
  final requiresOld = AuthManager().currentUserHasPassword;
  String? inlineError;

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Ubah Kata Sandi',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontWeight: FontWeight.bold,
            color: AppTheme.neutralColor,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                requiresOld
                    ? 'Masukkan kata sandi saat ini dan kata sandi baru minimal 8 karakter.'
                    : 'Akun Anda belum memiliki kata sandi. Atur kata sandi baru minimal 8 karakter.',
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              if (requiresOld) ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('change_old_password_field'),
                  controller: oldController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata Sandi Saat Ini',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                key: const Key('change_new_password_field'),
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata Sandi Baru (min. 8 karakter)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('change_confirm_password_field'),
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Ulangi Kata Sandi Baru',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (inlineError != null) ...[
                const SizedBox(height: 8),
                Text(
                  inlineError!,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            key: const Key('change_password_submit_button'),
            onPressed: () async {
              final oldPass = oldController.text;
              final newPass = newController.text;
              final confirmPass = confirmController.text;

              if (requiresOld && oldPass.isEmpty) {
                setDialogState(() {
                  inlineError = 'Kata sandi saat ini wajib diisi.';
                });
                return;
              }
              if (newPass.length < 8) {
                setDialogState(() {
                  inlineError = 'Kata sandi baru minimal 8 karakter.';
                });
                return;
              }
              if (newPass != confirmPass) {
                setDialogState(() {
                  inlineError = 'Konfirmasi kata sandi tidak cocok.';
                });
                return;
              }

              final res = await AuthManager().changePassword(
                oldPassword: oldPass,
                newPassword: newPass,
              );
              if (!ctx.mounted) return;
              if (!res.success) {
                setDialogState(() {
                  inlineError = res.errorMessage ?? 'Gagal mengubah kata sandi.';
                });
                return;
              }
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Kata sandi berhasil diperbarui!'),
                  backgroundColor: Color(0xFF047857),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Simpan',
              style: TextStyle(fontFamily: AppTheme.headingFontFamily),
            ),
          ),
        ],
      ),
    ),
  );
}
