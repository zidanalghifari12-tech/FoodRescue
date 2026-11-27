import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_login_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_otp_verification_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_register_screen.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_store_profile_page.dart';

void main() {
  setUp(() {
    SellerProfileManager().resetToDefault();
  });

  testWidgets('RoleSelection navigates to SellerRegisterScreen when Penjual selected',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AuthScreen(initialTabIndex: 1),
      ),
    );
    await tester.pumpAndSettle();

    // Select Penjual
    expect(find.text('Penjual'), findsOneWidget);
    await tester.tap(find.text('Penjual'));
    await tester.pumpAndSettle();

    // Tap Daftar Sebagai Penjual
    expect(find.text('Daftar Sebagai Penjual'), findsOneWidget);
    await tester.tap(find.text('Daftar Sebagai Penjual'));
    await tester.pumpAndSettle();

    // Verifies SellerRegisterScreen is open
    expect(find.text('Pendaftaran Akun Penjual'), findsOneWidget);
    expect(find.textContaining('Nama Toko'), findsOneWidget);
  });

  testWidgets('SellerRegisterScreen validates inputs and navigates to Success Screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SellerRegisterScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Daftar Sekarang without inputs -> triggers validation
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Nama toko wajib diisi'), findsOneWidget);
    expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
    expect(find.text('Alamat toko wajib diisi'), findsOneWidget);
    expect(find.text('Nomor WhatsApp wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

    // Fill form
    final textFields = find.byType(TextFormField);
    await tester.enterText(textFields.at(0), 'Toko Berkah');
    await tester.enterText(textFields.at(1), 'Budi Santoso');
    await tester.enterText(textFields.at(2), 'Jl. Merdeka No. 10');
    await tester.enterText(textFields.at(3), '081299988877');
    await tester.enterText(textFields.at(4), 'budi@gmail.com');
    await tester.enterText(textFields.at(5), 'password123');
    await tester.enterText(textFields.at(6), 'password123');

    // Agree to terms checkbox
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    // Tap Daftar Sekarang -> moves to SellerRegisterSuccessScreen
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Akun berhasil dibuat!'), findsOneWidget);
    expect(find.text('Lanjut ke Dashboard Penjual'), findsOneWidget);
  });

  testWidgets('SellerLoginScreen sends OTP and navigates to SellerOtpVerificationScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SellerLoginScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk via WhatsApp'), findsOneWidget);

    // Enter phone
    await tester.enterText(find.byType(TextFormField), '81234567890');
    await tester.pumpAndSettle();

    // Tap Kirim Kode Verifikasi OTP
    await tester.tap(find.text('Kirim Kode Verifikasi OTP'));
    await tester.pumpAndSettle();

    // Now on SellerOtpVerificationScreen
    expect(find.text('Verifikasi WhatsApp'), findsOneWidget);
    expect(find.text('+62 81234567890'), findsOneWidget);
    expect(find.text('Verifikasi & Masuk'), findsOneWidget);
  });

  testWidgets('SellerOtpVerificationScreen completes verification to SellerMainScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SellerOtpVerificationScreen(phoneNumber: '+62 812–3456–7890'),
      ),
    );
    await tester.pumpAndSettle();

    // Initial 3 boxes filled ('7', '4', '2')
    // Fill remaining 3 boxes
    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(6));

    await tester.enterText(textFields.at(3), '5');
    await tester.enterText(textFields.at(4), '8');
    await tester.enterText(textFields.at(5), '9');
    await tester.pumpAndSettle();

    // Tap Verifikasi & Masuk
    await tester.tap(find.text('Verifikasi & Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    // Should navigate to SellerMainScreen (landing on clean Toko Saya without Dashboard Penjual)
    expect(find.byType(SellerStoreProfilePage), findsOneWidget);
    expect(find.text('Pengaturan Operasional'), findsOneWidget);
    expect(find.text('Dashboard Penjual'), findsNothing);
    expect(find.text('Aksi Cepat'), findsNothing);
  });
}
