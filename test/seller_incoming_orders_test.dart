import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';

void main() {
  setUp(() {
    SellerProfileManager().resetToDefault();
    SellerTransactionManager().reset();
  });

  group('SellerIncomingOrder Flow Widget Tests', () {
    testWidgets('Notification icon on SellerMainScreen opens SellerIncomingOrderPage',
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

      // Tap notification bell icon
      final bellFinder = find.byTooltip('Pesanan Masuk');
      expect(bellFinder, findsOneWidget);
      await tester.tap(bellFinder);
      await tester.pumpAndSettle();

      // Verified SellerIncomingOrderPage is open
      expect(find.byType(SellerIncomingOrderPage), findsOneWidget);
      expect(find.text('Pesanan Masuk'), findsOneWidget);
      expect(find.text('Pesanan baru masuk'), findsOneWidget);
      expect(find.text('MENUNGGU KONFIRMASI'), findsOneWidget);
      expect(find.text('PK-240321'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      expect(find.text('Ambil di toko'), findsOneWidget);
    });

    testWidgets('Tolak Pesanan shows dialog and cancels order upon confirmation',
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
          home: const SellerIncomingOrderPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Tolak Pesanan
      await tester.tap(find.text('Tolak Pesanan'));
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.text('Tolak Pesanan?'), findsOneWidget);

      // Confirm Tolak
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tolak'));
      await tester.pumpAndSettle();

      // Back to previous screen
      expect(find.text('Tolak Pesanan?'), findsNothing);
    });

    testWidgets('Full flow: Konfirmasi Pesanan -> Scan/Manual QR -> Pesanan Selesai',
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
          home: const SellerIncomingOrderPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. On SellerIncomingOrderPage, tap Konfirmasi Pesanan
      expect(find.text('Konfirmasi Pesanan'), findsOneWidget);
      await tester.tap(find.text('Konfirmasi Pesanan'));
      await tester.pumpAndSettle();

      // 2. Now on SellerPickupConfirmationPage (Idle mode)
      expect(find.byType(SellerPickupConfirmationPage), findsOneWidget);
      expect(find.text('Konfirmasi Pengambilan'), findsOneWidget);
      expect(find.text('Verifikasi sebelum serah terima'), findsOneWidget);
      expect(find.text('Pindai QR pelanggan'), findsOneWidget);
      expect(find.text('Kamera aktif'), findsOneWidget);
      expect(find.text('Mulai Pindai QR'), findsOneWidget);
      expect(find.text('Masukkan kode secara manual'), findsOneWidget);

      // 3. Tap Mulai Pindai QR -> switches to Active Camera mode
      await tester.tap(find.text('Mulai Pindai QR'));
      await tester.pumpAndSettle();

      expect(find.text('Pindai QR code pelanggan'), findsOneWidget);
      expect(find.text('Pemindai QR'), findsOneWidget);
      expect(find.text('SIAP MEMINDAI'), findsOneWidget);
      expect(find.text('Nyalakan senter'), findsOneWidget);
      expect(find.text('Konfirmasi Pesanan Diambil'), findsOneWidget);

      // Toggle flashlight
      await tester.tap(find.text('Nyalakan senter'));
      await tester.pumpAndSettle();
      expect(find.text('Matikan senter'), findsOneWidget);

      // Verify via manual code input in scanner page
      await tester.tap(find.text('Masukkan kode secara manual'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan Kode Pengambilan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'FRP-2403-21D2');
      await tester.pump();
      await tester.tap(find.text('Verifikasi Kode'));
      await tester.pumpAndSettle();

      // 4. Tap Konfirmasi Pesanan Diambil
      await tester.tap(find.text('Konfirmasi Pesanan Diambil'));
      await tester.pumpAndSettle();

      // Dialog confirmation
      expect(find.text('Konfirmasi Pesanan Diambil'), findsWidgets);
      expect(find.text('Konfirmasi Selesai'), findsOneWidget);
      await tester.tap(find.text('Konfirmasi Selesai'));
      await tester.pumpAndSettle();

      // 5. Now on SellerOrderCompletedPage
      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);
      expect(find.text('Pesanan Selesai'), findsOneWidget);
      expect(find.text('Pesanan berhasil diselesaikan'), findsOneWidget);
      expect(find.text('Ringkasan pesanan'), findsOneWidget);
      expect(find.text('SELESAI'), findsOneWidget);
      expect(find.text('PK-240321'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      expect(find.text('Selesai pada'), findsOneWidget);
      expect(find.textContaining('Hari ini, '), findsOneWidget);
      expect(find.text('Semua beres! Pesanan baru akan muncul di halaman ini.'),
          findsOneWidget);
      expect(find.text('Lihat Pesanan Masuk'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
    });

    testWidgets('Manual code input completes order and navigates to Pesanan Selesai',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final manager = SellerTransactionManager();
      final incoming = manager.defaultIncomingOrder;
      manager.confirmOrder(incoming.id);
      final order = manager.getOrderById(incoming.id)!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerPickupConfirmationPage(order: order),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Masukkan kode secara manual
      await tester.tap(find.text('Masukkan kode secara manual'));
      await tester.pumpAndSettle();

      expect(find.text('Masukkan Kode Pengambilan'), findsOneWidget);
      expect(find.text('Verifikasi & Selesai'), findsOneWidget);

      await tester.enterText(find.byType(TextField), order.pickupToken);
      await tester.pump();

      // Tap Verifikasi & Selesai
      await tester.tap(find.text('Verifikasi & Selesai'));
      await tester.pumpAndSettle();

      // Navigates to completed page
      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);
      expect(find.text('Pesanan berhasil diselesaikan'), findsOneWidget);
    });
  });
}
