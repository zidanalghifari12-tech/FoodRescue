import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/mock_auth_repository.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/notifications/app_notification_manager.dart';
import 'package:foodrescue/core/security/password_hasher.dart';
import 'package:foodrescue/core/session/session_storage.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart' as ui_auth;
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_register_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_whatsapp_login_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_login_screen.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/profile/presentation/pages/buyer_profile_page.dart';
import 'package:foodrescue/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_dashboard_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_store_profile_page.dart';
import 'package:foodrescue/features/splash/presentation/splash_screen.dart';

void main() {
  setUp(() async {
    RepositoryRegistry.instance.configure(
      authRepository: MockAuthRepository(sessionStorage: InMemorySessionStorage()),
    );
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    AppNotificationManager().reset();
  });

  group('Phase 4: Credential Hashing & Authentication Security', () {
    test('PasswordHasher generates distinct salted hashes and verifies in constant time', () {
      final hash1 = PasswordHasher.hashPassword('rahasia123');
      final hash2 = PasswordHasher.hashPassword('rahasia123');

      expect(hash1, isNot(equals('rahasia123')));
      expect(hash1, isNot(equals(hash2)));
      expect(hash1.startsWith('fr-hash256-v1\$'), isTrue);
      expect(PasswordHasher.verifyPassword('rahasia123', hash1), isTrue);
      expect(PasswordHasher.verifyPassword('rahasia123', hash2), isTrue);
      expect(PasswordHasher.verifyPassword('salahpassword', hash1), isFalse);
      expect(PasswordHasher.verifyPassword('', hash1), isFalse);
    });

    test('Login rejects unregistered accounts and wrong passwords without auto-creating users', () async {
      final repo = RepositoryRegistry.instance.authRepository as MockAuthRepository;
      final beforeUsers = (await repo.getUsers()).length;

      final missingResult = await AuthManager().loginWithEmailOrPhone(
        identifier: 'belumdaftar@gmail.com',
        password: 'password123',
      );
      expect(missingResult.success, isFalse);
      expect(AuthManager().isAuthenticated, isFalse);
      expect((await repo.getUsers()).length, beforeUsers);

      final wrongPassResult = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'wrongpassword',
      );
      expect(wrongPassResult.success, isFalse);
      expect(AuthManager().isAuthenticated, isFalse);
    });

    test('Valid Buyer & Seller logins authenticate strictly under respective roles', () async {
      final buyerRes = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      expect(buyerRes.success, isTrue);
      expect(AuthManager().isBuyer, isTrue);
      expect(AuthManager().isSeller, isFalse);

      await AuthManager().logout();

      final sellerRes = await AuthManager().loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );
      expect(sellerRes.success, isTrue);
      expect(AuthManager().isSeller, isTrue);
      expect(AuthManager().isBuyer, isFalse);
    });

    test('Registration stores salted hash and rejects duplicate email or phone', () async {
      final repo = RepositoryRegistry.instance.authRepository as MockAuthRepository;

      final registered = await AuthManager().registerBuyer(
        name: 'Tono Peternak',
        phone: '08190001122',
        email: 'tono@peternak.id',
        password: 'passwordbaru9',
        authMethod: ui_auth.AuthMethod.emailPassword,
      );
      expect(registered.success, isTrue);

      final storedHash = repo.debugGetPasswordHash(registered.user!.id);
      expect(storedHash, isNotNull);
      expect(storedHash, isNot('passwordbaru9'));
      expect(PasswordHasher.verifyPassword('passwordbaru9', storedHash!), isTrue);

      // Duplicate email rejected
      final dupEmail = await AuthManager().registerBuyer(
        name: 'Duplikat Email',
        phone: '08190009999',
        email: 'tono@peternak.id',
        password: 'passwordbaru9',
        authMethod: ui_auth.AuthMethod.emailPassword,
      );
      expect(dupEmail.success, isFalse);

      // Duplicate phone across Seller rejected
      final dupPhone = await AuthManager().registerSeller(
        storeName: 'Toko Duplikat',
        ownerName: 'Pemilik',
        storeAddress: 'Jl. Test',
        phone: '08190001122',
        email: 'baru@toko.id',
        password: 'passwordbaru9',
      );
      expect(dupPhone.success, isFalse);
    });

    test('WhatsApp OTP login rejects unregistered numbers and cross-role logins', () async {
      final unknown = await AuthManager().loginWithWhatsApp(
        phoneNumber: '089999999999',
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(unknown.success, isFalse);

      final crossRole = await AuthManager().loginWithWhatsApp(
        phoneNumber: '081234567890', // seller_001
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(crossRole.success, isFalse);

      final validBuyerWa = await AuthManager().loginWithWhatsApp(
        phoneNumber: '08123456789',
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(validBuyerWa.success, isTrue);
      expect(AuthManager().isBuyer, isTrue);
    });

    test('Simulated Google login logs in Google Buyer and blocks cross-role Seller Google attempt', () async {
      final buyerGoogle = await AuthManager().loginWithGoogle(
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(buyerGoogle.success, isTrue);
      expect(buyerGoogle.user?.email, 'ahmad.fauzi@gmail.com');
      expect(AuthManager().isBuyer, isTrue);

      await AuthManager().logout();

      final sellerGoogleCross = await AuthManager().loginWithGoogle(
        expectedRole: ui_auth.UserRole.seller,
        email: 'ahmad.fauzi@gmail.com',
      );
      expect(sellerGoogleCross.success, isFalse);
    });

    test('Reset Password and Change Password update hashed credentials properly', () async {
      // Reset password via AuthManager
      final resetRes = await AuthManager().resetPassword(
        identifier: 'parmanpratama01@gmail.com',
        newPassword: 'resetpassword99',
      );
      expect(resetRes.success, isTrue);

      final oldLogin = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      expect(oldLogin.success, isFalse);

      final newLogin = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'resetpassword99',
      );
      expect(newLogin.success, isTrue);

      // Change password rejects wrong old password
      final wrongChange = await AuthManager().changePassword(
        oldPassword: 'salah',
        newPassword: 'changedpass88',
      );
      expect(wrongChange.success, isFalse);

      final okChange = await AuthManager().changePassword(
        oldPassword: 'resetpassword99',
        newPassword: 'changedpass88',
      );
      expect(okChange.success, isTrue);

      await AuthManager().logout();
      final finalLogin = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'changedpass88',
      );
      expect(finalLogin.success, isTrue);
    });
  });

  group('Phase 4: Local Session Storage & Role Access Guards', () {
    test('FileSessionStorage persists only non-sensitive metadata and clears on logout', () async {
      final tempDir = await Directory.systemTemp.createTemp('foodrescue_session_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final sessionFile = File('${tempDir.path}${Platform.pathSeparator}session.json');

      final repo1 = MockAuthRepository(
        sessionStorage: FileSessionStorage(file: sessionFile),
      );
      RepositoryRegistry.instance.configure(authRepository: repo1);

      final loggedIn = await repo1.loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );
      expect(loggedIn, isNotNull);
      expect(await sessionFile.exists(), isTrue);

      final rawJson = await sessionFile.readAsString();
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      expect(decoded['userId'], 'seller_001');
      expect(decoded['role'], 'seller');
      expect(decoded['authMethod'], 'emailPassword');
      expect(decoded.containsKey('password'), isFalse);
      expect(decoded.containsKey('passwordHash'), isFalse);
      expect(rawJson.contains('password123'), isFalse);

      // Simulate restart with fresh MockAuthRepository reading same FileSessionStorage
      final repo2 = MockAuthRepository(
        sessionStorage: FileSessionStorage(file: sessionFile),
      );
      RepositoryRegistry.instance.configure(authRepository: repo2);

      final restored = await AuthManager().restoreSession();
      expect(restored, isTrue);
      expect(AuthManager().isAuthenticated, isTrue);
      expect(AuthManager().isSeller, isTrue);
      expect(AuthManager().currentUser?.id, 'seller_001');

      await AuthManager().logout();
      expect(AuthManager().isAuthenticated, isFalse);
      expect(await sessionFile.exists(), isFalse);
    });

    testWidgets('SplashScreen restores active Buyer session automatically', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );

      // Simulate cold start where runtime memory cleared _currentUserId but storage retained session:
      final repo = RepositoryRegistry.instance.authRepository;
      expect(await repo.getSavedSession(), isNotNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byType(BuyerHomeScreen), findsOneWidget);
    });

    testWidgets('RoleAccessGuard blocks Buyer from SellerMainScreen and blocks Seller from BuyerHomeScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.text('Kembali ke Beranda Pembeli'), findsOneWidget);

      await AuthManager().logout();
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BuyerHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.text('Kembali ke Dashboard Penjual'), findsOneWidget);
    });

    testWidgets('Logout blocks stale post-logout render via RoleAccessGuard', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BuyerProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Parman Pratama'), findsOneWidget);

      await AuthManager().logout();
      await tester.pumpAndSettle();

      expect(find.text('Sesi Berakhir'), findsOneWidget);
      expect(find.text('Masuk ke Akun'), findsOneWidget);
    });
  });

  group('Phase 4: Profile Sync, Dashboard Metrics & Unified Notifications', () {
    testWidgets('Buyer profile syncs on account switch and EditProfilePage updates AuthRepository & HomeHeader', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithWhatsApp(
        phoneNumber: '081298765432', // buyer_002: Rina Wulandari
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(UserProfileManager().profile.name, 'Rina Wulandari');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(builder: (_) => const EditProfilePage()),
                  ),
                  child: const Text('Buka Edit Profil'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Edit Profil'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('edit_name_field')), 'Rina Updated');
      await tester.ensureVisible(find.text('Bandar Lampung'));
      await tester.tap(find.text('Bandar Lampung'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Metro'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('edit_save_button')));
      await tester.tap(find.byKey(const Key('edit_save_button')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(UserProfileManager().profile.name, 'Rina Updated');
      expect(UserProfileManager().profile.location, 'Metro');
      expect(
        RepositoryRegistry.instance.authRepository
            .findUserByIdSync('buyer_002')
            ?.location,
        'Metro',
      );

      // Logout, login as buyer_001 -> must NOT inherit Rina's edits
      await AuthManager().logout();
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      expect(UserProfileManager().profile.name, 'Parman Pratama');
      expect(UserProfileManager().profile.location, 'Bandar Lampung');

      // Switch back to buyer_002 -> Rina's updates remain persisted in AuthRepository
      await AuthManager().logout();
      await AuthManager().loginWithWhatsApp(
        phoneNumber: '081298765432',
        expectedRole: ui_auth.UserRole.buyer,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BuyerHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('buyer_dashboard_summary_card')), findsNothing);
      expect(find.text('Metro'), findsOneWidget);
      expect(find.text('RU'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_header_profile_avatar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('buyer_profile_order_summary')), findsNothing);
      expect(find.text('Rina Updated'), findsOneWidget);
    });

    testWidgets('Seller switching and SellerDashboardPage metrics + integration work cleanly', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'dagobakery@gmail.com', // seller_002
        password: 'password123',
      );

      expect(SellerProfileManager().profile.storeName, 'Dago Bakery & Pastry');
      expect(SellerProfileManager().profile.ownerName, 'Pak Dago');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SellerStoreProfilePage), findsOneWidget);
      expect(find.text('Dago Bakery & Pastry'), findsOneWidget);
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Pengaturan Akun'), findsOneWidget);
      expect(find.text('Keluar Akun'), findsOneWidget);
      expect(find.text('Dashboard Penjual'), findsNothing);
      expect(find.byKey(const Key('seller_live_metrics_card')), findsNothing);

      // Standalone SellerDashboardPage still computes live repository metrics cleanly
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SellerDashboardPage(showAppBar: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SellerDashboardPage), findsOneWidget);
      expect(find.text('Ringkasan Dashboard Penjual'), findsOneWidget);
      expect(
        find.text('${SellerProductManager().totalCount} Item'),
        findsOneWidget,
      );
      expect(
        find.text('${SellerChatManager().unreadCount} Pesan'),
        findsOneWidget,
      );
    });

    testWidgets('Notifications reflect live repository state and clear unread count on markAllAsRead', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );

      final initialBuyerUnread =
          AppNotificationManager().unreadCountForRole(domain.UserRole.buyer);
      expect(initialBuyerUnread, greaterThan(0));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BuyerHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('buyer_notification_badge')), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_header_notification_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mark_all_notifications_read')), findsOneWidget);
      await tester.tap(find.byKey(const Key('mark_all_notifications_read')));
      await tester.pumpAndSettle();

      expect(
        AppNotificationManager().unreadCountForRole(domain.UserRole.buyer),
        0,
      );
    });

    testWidgets('LoginForm Google button, Forgot Password dialog, and BuyerRegisterScreen duplicate validation work', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 0. Simulated Google Login from AuthScreen navigates to BuyerHomeScreen
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AuthScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Lanjutkan dengan Google'));
      await tester.tap(find.text('Lanjutkan dengan Google'));
      await tester.pumpAndSettle();
      expect(find.text('Simulasi Masuk Google'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.byType(BuyerHomeScreen), findsOneWidget);
      expect(AuthManager().currentUser?.email, 'ahmad.fauzi@gmail.com');
      await AuthManager().logout();

      // 1. Forgot Password modal resets credential cleanly
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('forgot_password_app'),
          theme: AppTheme.lightTheme,
          home: const AuthScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lupa Kata Sandi?'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('forgot_identifier_field')),
        'parmanpratama01@gmail.com',
      );
      await tester.enterText(
        find.byKey(const Key('forgot_new_password_field')),
        'sandibaru2026',
      );
      await tester.enterText(
        find.byKey(const Key('forgot_confirm_password_field')),
        'sandibaru2026',
      );
      await tester.tap(find.byKey(const Key('forgot_submit_button')));
      await tester.pumpAndSettle();

      final checkNew = await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'sandibaru2026',
      );
      expect(checkNew.success, isTrue);
      await AuthManager().logout();

      // 2. Duplicate email on BuyerRegisterScreen blocks navigation
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('buyer_register_app'),
          theme: AppTheme.lightTheme,
          home: const BuyerRegisterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap Anda'),
        'Akun Duplikat',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh@gmail.com'),
        'parmanpratama01@gmail.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minimal 8 karakter'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ulangi Kata Sandi'),
        'password123',
      );
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      final regSubmit = find.widgetWithText(ElevatedButton, 'Daftar Sekarang');
      await tester.ensureVisible(regSubmit);
      await tester.tap(regSubmit);
      await tester.pumpAndSettle();

      expect(find.byType(BuyerRegisterScreen), findsOneWidget);
      expect(find.textContaining('sudah terdaftar'), findsWidgets);

      // 3. Unregistered phone rejected cleanly on WA Login screens
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('buyer_wa_login_app'),
          theme: AppTheme.lightTheme,
          home: const BuyerWhatsappLoginScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '89911223344');
      await tester.ensureVisible(find.text('Kirim Kode Verifikasi OTP'));
      await tester.tap(find.text('Kirim Kode Verifikasi OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(BuyerWhatsappLoginScreen), findsOneWidget);
      expect(find.textContaining('belum terdaftar'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('seller_wa_login_app'),
          theme: AppTheme.lightTheme,
          home: const SellerLoginScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '89911223344');
      await tester.ensureVisible(find.text('Kirim Kode Verifikasi OTP'));
      await tester.tap(find.text('Kirim Kode Verifikasi OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SellerLoginScreen), findsOneWidget);
      expect(find.textContaining('belum terdaftar'), findsOneWidget);
    });
  });
}
