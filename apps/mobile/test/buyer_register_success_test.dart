import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/buyer_register_success_screen.dart';
import 'package:foodrescue/features/auth/presentation/pages/seller_register_success_screen.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final fonts = {
      AppTheme.headingFontFamily:
          'assets/fonts/plus_jakarta_sans/PlusJakartaSans-VariableFont_wght.ttf',
      AppTheme.bodyFontFamily:
          'assets/fonts/inter/Inter-VariableFont_opsz,wght.ttf',
    };
    for (final entry in fonts.entries) {
      final file = File(entry.value);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        final loader = FontLoader(entry.key);
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
      }
    }
  });

  Future<void> resetTestState() async {
    RepositoryRegistry.instance.restoreDefaultMockRuntime();
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    UserProfileManager().resetToDefault();
    ChatManager().reset();
  }

  group('BuyerRegisterSuccessScreen Unified Layout Tests', () {
    testWidgets(
      'Displays Seller-matched clean layout without removed card on narrow and short Android viewports',
      (WidgetTester tester) async {
        for (final size in [const Size(360, 640), const Size(320, 568)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          await resetTestState();

          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const BuyerRegisterSuccessScreen(),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Misi Pangan Berkelanjutan'), findsOneWidget);
          expect(find.text('Akun berhasil dibuat!'), findsOneWidget);
          expect(
            find.text(
              'Selamat bergabung di Food Rescue. Akun pembeli Anda sudah siap digunakan.',
            ),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(ElevatedButton, 'Lanjut ke Beranda'),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(OutlinedButton, 'Kembali ke Menu Masuk'),
            findsOneWidget,
          );

          // Removed old Buyer components must NOT exist
          expect(find.text('Mau lanjut ke mana?'), findsNothing);
          expect(
            find.text('Pilih langkah berikutnya untuk mulai menggunakan akun.'),
            findsNothing,
          );
          expect(find.text('Langsung ke Beranda'), findsNothing);
          expect(find.text('Lanjut ke Dashboard Penjual'), findsNothing);
        }
      },
    );

    testWidgets(
      'Primary CTA "Lanjut ke Beranda" navigates to BuyerHomeScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetTestState();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'parmanpratama01@gmail.com',
          password: 'password123',
        );

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetTestState();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerRegisterSuccessScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final cta = find.widgetWithText(ElevatedButton, 'Lanjut ke Beranda');
        await tester.ensureVisible(cta);
        await tester.tap(cta);
        await tester.pumpAndSettle();

        expect(find.byType(BuyerHomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Secondary CTA "Kembali ke Menu Masuk" navigates to AuthScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetTestState();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetTestState();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerRegisterSuccessScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final backBtn =
            find.widgetWithText(OutlinedButton, 'Kembali ke Menu Masuk');
        await tester.ensureVisible(backBtn);
        await tester.tap(backBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AuthScreen), findsOneWidget);
      },
    );

    testWidgets(
      'SellerRegisterSuccessScreen remains completely unchanged',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetTestState();

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SellerRegisterSuccessScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Akun berhasil dibuat!'), findsOneWidget);
        expect(
          find.text(
            'Selamat bergabung di Food Rescue. Akun penjual Anda sudah siap digunakan.',
          ),
          findsOneWidget,
        );
        expect(find.text('Lanjut ke Dashboard Penjual'), findsOneWidget);
        expect(find.text('Kembali ke Menu Masuk'), findsOneWidget);
      },
    );
  });
}
