import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/chat/presentation/pages/store_chat_page.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_detail_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';

void main() {
  setUp(() async {
    await RepositoryRegistry.instance.resetAll();
    SellerProfileManager().resetToDefault();
    SellerTransactionManager().reset();
    SellerChatManager().reset();
  });

  group('SellerTransactionManager Unit Tests', () {
    test('Initial baseline values match screenshot', () {
      final manager = SellerTransactionManager();
      expect(manager.transactions.length, 7);
      expect(manager.waitingPickupCount, 3);
      expect(manager.completedCount, 3);
      expect(manager.cancelledCount, 1);
      expect(manager.totalRescuedKg, 20);
      expect(manager.totalNetIncome, 100000);
      expect(manager.formattedTotalNetIncome, 'Rp 100.000');
    });

    test('Filtering by status works correctly', () {
      final manager = SellerTransactionManager();

      final pending = manager.getFiltered('Perlu Diambil');
      expect(pending.length, 3);
      for (final t in pending) {
        expect(t.status, SellerTransactionStatus.menungguPengambilan);
      }

      final completed = manager.getFiltered('Selesai');
      expect(completed.length, 3);
      for (final t in completed) {
        expect(t.status, SellerTransactionStatus.selesai);
      }

      final cancelled = manager.getFiltered('Dibatalkan');
      expect(cancelled.length, 1);
      expect(cancelled.first.status, SellerTransactionStatus.dibatalkan);
    });

    test('confirmPickup marks order as completed and updates stats', () {
      final manager = SellerTransactionManager();
      var notified = false;
      manager.addListener(() => notified = true);

      // Confirm PK-240319 (3 Kg, Rp 3.000)
      manager.confirmPickup('PK-240319');

      expect(notified, true);
      expect(manager.waitingPickupCount, 2);
      expect(manager.completedCount, 4);
      expect(manager.totalRescuedKg, 23);
      expect(manager.totalNetIncome, 103000);
      expect(manager.formattedTotalNetIncome, 'Rp 103.000');

      final updated = manager.transactions.firstWhere((t) => t.id == 'PK-240319');
      expect(updated.status, SellerTransactionStatus.selesai);
    });

    test('cancelTransaction updates status and notifies listeners', () {
      final manager = SellerTransactionManager();
      manager.cancelTransaction('PK-240320', reason: 'Stok pakan rusak');

      final cancelled = manager.transactions.firstWhere((t) => t.id == 'PK-240320');
      expect(cancelled.status, SellerTransactionStatus.dibatalkan);
      expect(cancelled.notes, 'Stok pakan rusak');
    });
  });

  group('SellerTransactionHistoryPage Widget Tests', () {
    testWidgets('Renders header, summary banner, filters, and transaction cards',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('AREA PAKAN'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);

      // Summary Banner
      expect(find.text('Dampak Lingkungan Toko'), findsOneWidget);
      expect(find.text('Scan PIN / QR'), findsOneWidget);
      expect(find.text('Pangan Diselamatkan'), findsOneWidget);
      expect(find.text('20 Kilogram'), findsOneWidget);
      expect(find.text('Pendapatan Bersih'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsOneWidget);
      expect(find.text('+18% Minggu ini'), findsOneWidget);

      // Filters
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Perlu Diambil'), findsOneWidget);
      expect(find.text('Selesai'), findsWidgets);
      expect(find.text('Dibatalkan'), findsWidgets);

      // Transactions
      expect(find.text('PK-240319'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Chat Pembeli'), findsWidgets);
      expect(find.text('Konfirmasi Diambil'), findsWidgets);
      expect(find.text('PK-240318'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      expect(find.text('Rincian Nota'), findsWidgets);

      // Tip Card
      expect(find.text('Tips Penjual Cepat'), findsOneWidget);
    });

    testWidgets('Tapping Scan PIN / QR opens placeholder dialog',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Scan PIN / QR'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fitur Scan PIN/QR'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fitur Scan PIN/QR'), findsNothing);
    });

    testWidgets('Filtering transactions updates the list immediately',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Perlu Diambil'
      await tester.tap(find.text('Perlu Diambil'));
      await tester.pumpAndSettle();

      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsNothing);

      // Tap 'Dibatalkan' (scroll if needed in horizontal list)
      final dibatalkanFilter = find.widgetWithText(InkWell, 'Dibatalkan');
      await tester.ensureVisible(dibatalkanFilter);
      await tester.tap(dibatalkanFilter);
      await tester.pumpAndSettle();

      expect(find.text('Doni Pratama'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsNothing);
    });

    testWidgets('Confirm pickup dialog completes order and updates summary stats',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially 20 Kilogram
      expect(find.text('20 Kilogram'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsOneWidget);

      // Tap first "Konfirmasi Diambil"
      await tester.tap(find.text('Konfirmasi Diambil').first);
      await tester.pumpAndSettle();

      // Opens SellerPickupConfirmationPage
      expect(find.byType(SellerPickupConfirmationPage), findsOneWidget);
      expect(find.text('Konfirmasi Pengambilan'), findsOneWidget);
      expect(find.textContaining('Rina Wulandari'), findsOneWidget);

      // Tap Masukkan kode secara manual
      await tester.tap(find.text('Masukkan kode secara manual'));
      await tester.pumpAndSettle();

      expect(find.text('Masukkan Kode Pengambilan'), findsOneWidget);
      expect(find.text('Verifikasi & Selesai'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'FRP-2403-19B8');
      await tester.pump();

      // Tap Verifikasi & Selesai
      await tester.tap(find.text('Verifikasi & Selesai'));
      await tester.pumpAndSettle();

      // Navigated to completed page
      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);

      // Pop back to transaction history
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // Status should now be updated and stats incremented
      expect(find.text('23 Kilogram'), findsOneWidget);
      expect(find.text('Rp 103.000'), findsOneWidget);
    });

    testWidgets('Tapping Rincian Nota shows modal bottom sheet with receipt info',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Rincian Nota on the completed card
      await tester.tap(find.text('Rincian Nota').first);
      await tester.pumpAndSettle();

      expect(find.text('Rincian Nota Transaksi'), findsOneWidget);
      expect(find.text('Total Pembayaran'), findsOneWidget);

      // Close modal
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      expect(find.text('Rincian Nota Transaksi'), findsNothing);
    });

    testWidgets('Tapping Chat Pembeli navigates to SellerChatDetailPage',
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
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chat Pembeli').first);
      await tester.pumpAndSettle();

      expect(find.byType(SellerChatDetailPage), findsOneWidget);
      expect(find.byType(StoreChatPage), findsNothing);
      expect(find.text('Rina Wulandari'), findsWidgets);
    });
  });

  group('SellerMainScreen Tab Integration Tests with Riwayat', () {
    testWidgets('Bottom navigation tabs switch between Produk, Riwayat, and Toko Saya',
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

      // Default lands on Toko Saya without Dashboard Penjual section
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Dashboard Penjual'), findsNothing);

      // Tap Riwayat tab in bottom nav
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      // Now on SellerTransactionHistoryPage
      expect(find.text('Dampak Lingkungan Toko'), findsOneWidget);
      expect(find.text('Pangan Diselamatkan'), findsOneWidget);

      // Tap Produk tab in bottom nav
      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();

      // Now on SellerProductsPage
      expect(find.text('Ada sisa untuk sore?'), findsOneWidget);

      // Tap Toko Saya tab in bottom nav
      await tester.tap(find.text('Toko Saya'));
      await tester.pumpAndSettle();

      // Back on Toko Saya
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Dashboard Penjual'), findsNothing);
    });
  });
}
