import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_edit_profile_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_store_profile_page.dart';

void main() {
  setUp(() {
    SellerProfileManager().resetToDefault();
  });

  group('Seller Toko Saya & Edit Profile Feature Tests', () {
    testWidgets('Toko Saya renders all elements matching design screenshot',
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
          home: const SellerStoreProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('AREA PAKAN'), findsOneWidget);
      expect(find.text('Bandar Lampung'), findsWidgets);
      expect(find.text('Buka'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Hero Profile Card
      expect(find.text('Toko Aktif'), findsOneWidget);
      expect(find.text('Toko Sayur Ibu Ida'), findsOneWidget);
      expect(find.text('Pemilik: Ibu Ida'), findsOneWidget);
      expect(find.text('Sayur & Buah'), findsWidgets);
      expect(find.text('Edit Profil & Informasi Toko'), findsOneWidget);

      // Operational Settings
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Jam Pengambilan Pakan'), findsOneWidget);
      expect(find.text('Setiap Hari, 16.00 – 21.00 WIB'), findsOneWidget);
      expect(find.text('Alamat & Lokasi Toko'), findsOneWidget);
      expect(find.text('Pin Map Aktif'), findsOneWidget);
      expect(find.textContaining('Bandar Lampung'), findsWidgets);

      // Notification Switch
      expect(find.text('Notifikasi & Preferensi'), findsOneWidget);
      expect(find.text('Notifikasi Pesanan Masuk'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // Security Section
      expect(find.text('Ganti Kata Sandi & PIN Keamanan'), findsOneWidget);
      expect(find.text('PIN 6–digit untuk verifikasi pencairan dana'),
          findsOneWidget);
    });

    testWidgets('Store status Buka/Tutup toggle updates manager and UI',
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
          home: const SellerStoreProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.isOpen, isTrue);
      expect(find.text('Buka'), findsOneWidget);

      // Tap toggle to Tutup
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.isOpen, isFalse);
      expect(find.text('Tutup'), findsOneWidget);
      expect(find.text('Toko telah ditutup sementara'), findsOneWidget);

      // Tap toggle back to Buka
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.isOpen, isTrue);
      expect(find.text('Buka'), findsOneWidget);
    });

    testWidgets('Order notification toggle updates SellerProfileManager',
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
          home: const SellerStoreProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.orderNotificationEnabled, isTrue);

      // Tap switch
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.orderNotificationEnabled, isFalse);

      // Tap switch again
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(SellerProfileManager().profile.orderNotificationEnabled, isTrue);
    });

    testWidgets('Security tile opens security info dialog and closes',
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
          home: const SellerStoreProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Ganti Kata Sandi & PIN Keamanan'),
        200,
      );
      await tester.tap(find.text('Ganti Kata Sandi & PIN Keamanan'));
      await tester.pumpAndSettle();

      expect(find.text('Keamanan Akun'), findsOneWidget);
      expect(find.text('Tutup'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      expect(find.text('Keamanan Akun'), findsNothing);
    });

    testWidgets(
        'Flow: Edit Profil & Informasi Toko saves updates and reflects on Toko Saya',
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
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure on Toko Saya
      expect(find.text('Toko Sayur Ibu Ida'), findsOneWidget);

      // Tap Edit Profil button
      await tester.tap(find.text('Edit Profil & Informasi Toko'));
      await tester.pumpAndSettle();

      // On SellerEditProfilePage
      expect(find.byType(SellerEditProfilePage), findsOneWidget);
      expect(find.text('Lengkapi Profil Toko'), findsOneWidget);
      expect(find.text('Kelengkapan profil'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Tambah foto sampul'), findsOneWidget);
      expect(find.text('Identitas Toko'), findsOneWidget);
      expect(find.text('Pemilik & Kontak'), findsOneWidget);
      expect(find.text('Lokasi Toko'), findsOneWidget);
      expect(find.text('Operasional'), findsOneWidget);

      // Find store name text field and change value
      final storeNameField = find.widgetWithText(TextFormField, 'Toko Sayur Ibu Ida');
      expect(storeNameField, findsOneWidget);
      await tester.enterText(storeNameField, 'Toko Sayur Organik Berkah');
      await tester.pumpAndSettle();

      // Drag to reveal address field
      await tester.drag(
          find.byType(SellerEditProfilePage), const Offset(0, -400));
      await tester.pumpAndSettle();

      final addressField = find.byKey(const Key('seller_address_field'));
      await tester.enterText(addressField, 'Jl. Raden Intan No. 88');
      await tester.pumpAndSettle();

      // Drag to reveal save button and tap
      await tester.drag(
          find.byType(SellerEditProfilePage), const Offset(0, -400));
      await tester.pumpAndSettle();

      final saveButton = find.byKey(const Key('seller_save_profile_button'));
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Should be back on Toko Saya with updated store name & address
      expect(find.byType(SellerEditProfilePage), findsNothing);
      expect(find.text('Toko Sayur Organik Berkah'), findsOneWidget);
      expect(find.textContaining('Jl. Raden Intan No. 88'), findsWidgets);

      // Verify manager holds updated data
      expect(SellerProfileManager().profile.storeName,
          'Toko Sayur Organik Berkah');
      expect(SellerProfileManager().profile.storeAddress,
          'Jl. Raden Intan No. 88');
    });

    testWidgets('Operational hours settings tile also navigates to edit page',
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
          home: const SellerStoreProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jam Pengambilan Pakan'));
      await tester.pumpAndSettle();

      expect(find.byType(SellerEditProfilePage), findsOneWidget);
      expect(find.text('Lengkapi Profil Toko'), findsOneWidget);

      // Back navigation
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(SellerEditProfilePage), findsNothing);
      expect(find.byType(SellerStoreProfilePage), findsOneWidget);
    });
  });
}
