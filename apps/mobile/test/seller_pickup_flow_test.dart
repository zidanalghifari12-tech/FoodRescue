import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_dashboard_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_qr_scanner_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';

void main() {
  setUp(() {
    SellerProfileManager().resetToDefault();
    SellerTransactionManager().reset();
  });

  group('Seller Order Pickup & QR Scanner Verification Tests', () {
    // Skenario 1 & 2: Tombol 'Konfirmasi Diambil' membuka SellerPickupConfirmationPage dengan detail lengkap
    testWidgets(
        '1 & 2. Konfirmasi Diambil opens SellerPickupConfirmationPage with matching order details',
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

      // Pilih transaksi menunggu pengambilan (Rina Wulandari, PK-240319)
      expect(find.text('PK-240319'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);

      final konfirmasiBtn = find.widgetWithText(ElevatedButton, 'Konfirmasi Diambil').first;
      await tester.ensureVisible(konfirmasiBtn);
      await tester.tap(konfirmasiBtn);
      await tester.pumpAndSettle();

      // Membuka SellerPickupConfirmationPage
      expect(find.byType(SellerPickupConfirmationPage), findsOneWidget);
      expect(find.text('Konfirmasi Pengambilan'), findsOneWidget);

      // Verifikasi detail pesanan yang ditampilkan cocok dengan PK-240319
      expect(find.text('PK-240319'), findsWidgets);
      expect(find.text('Sayuran Sayur Hijau'), findsOneWidget);
      expect(find.text('Total Pengambilan 3Kg • Rina Wulandari'), findsOneWidget);
      expect(find.text('Rp 3.000'), findsOneWidget);
      expect(find.text('Mulai Pindai QR'), findsOneWidget);
      expect(find.text('Masukkan kode secara manual'), findsOneWidget);
    });

    // Skenario 1 (dari Dashboard): Tombol 'Konfirmasi Diambil' di Dashboard membuka SellerPickupConfirmationPage
    testWidgets(
        '1b. Dashboard Konfirmasi Diambil opens SellerPickupConfirmationPage',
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
          home: Scaffold(
            body: SellerDashboardPage(
              onAddProductTap: () {},
              onOrdersTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bagian 'Pesanan Menunggu Pengambilan' di Dashboard
      expect(find.text('Pesanan Menunggu Pengambilan'), findsOneWidget);
      final konfirmasiDashboardBtn = find.widgetWithText(ElevatedButton, 'Konfirmasi Diambil').first;
      await tester.ensureVisible(konfirmasiDashboardBtn);
      await tester.tap(konfirmasiDashboardBtn);
      await tester.pumpAndSettle();

      expect(find.byType(SellerPickupConfirmationPage), findsOneWidget);
    });

    // Skenario 3, 4, 5: 'Mulai Pindai QR' membuka SellerQrScannerPage dengan order data yang benar & errorBuilder fallback
    testWidgets(
        '3, 4, 5. Mulai Pindai QR opens SellerQrScannerPage with order data and graceful camera fallback',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetOrder = SellerTransactionManager()
          .transactions
          .firstWhere((t) => t.status == SellerTransactionStatus.menungguPengambilan);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerPickupConfirmationPage(order: targetOrder),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai Pindai QR'));
      await tester.pumpAndSettle();

      // Membuka SellerQrScannerPage
      expect(find.byType(SellerQrScannerPage), findsOneWidget);
      expect(find.text('Pemindai QR'), findsOneWidget);
      expect(find.text('Pindai QR code pelanggan'), findsOneWidget);

      // Verifikasi data pesanan target yang diterima SellerQrScannerPage
      expect(find.text('Total Pengambilan ${targetOrder.weightKg}Kg • ${targetOrder.buyerName}'),
          findsOneWidget);
      expect(find.text(targetOrder.productName), findsOneWidget);
      expect(find.text(targetOrder.formattedPrice), findsOneWidget);
      expect(find.text(targetOrder.id), findsWidgets);

      // Skenario 5: MobileScanner terpasang dengan controller & errorBuilder
      expect(find.byType(MobileScanner), findsOneWidget);
    });

    // Skenario 6, 7, 8: Unit test validasi QR Code
    test('6, 7, 8. QR Code validation logic test', () {
      final manager = SellerTransactionManager();
      const targetId = 'PK-240319'; // Rina Wulandari (menungguPengambilan)
      final targetOrder = manager.getOrderById(targetId)!;
      final otherOrder = manager.getOrderById('PK-240320')!;

      // 6. Valid QR matching target order (structured JSON payload)
      final validResult = manager.validateQrForOrder(
        qrCode: targetOrder.qrPayload,
        targetOrderId: targetId,
      );
      expect(validResult.isValid, isTrue);
      expect(validResult.message, 'QR Berhasil Diverifikasi');
      expect(validResult.type, QrValidationType.valid);

      // Bare order ID without structured token payload MUST be rejected
      final bareIdResult = manager.validateQrForOrder(
        qrCode: '#PK-240319',
        targetOrderId: targetId,
      );
      expect(bareIdResult.isValid, isFalse);
      expect(bareIdResult.type, QrValidationType.invalidFormat);

      // 7. Invalid QR (empty or malformed)
      final emptyResult = manager.validateQrForOrder(
        qrCode: '   ',
        targetOrderId: targetId,
      );
      expect(emptyResult.isValid, isFalse);
      expect(emptyResult.message, contains('QR Tidak Valid'));
      expect(emptyResult.type, QrValidationType.invalidFormat);

      // 8. QR belonging to another order
      final otherOrderResult = manager.validateQrForOrder(
        qrCode: otherOrder.qrPayload, // Budi Santoso's order
        targetOrderId: targetId,
      );
      expect(otherOrderResult.isValid, isFalse);
      expect(otherOrderResult.type, QrValidationType.mismatchedOrder);
      expect(otherOrderResult.message, contains('milik pesanan lain'));
      expect(otherOrderResult.message, contains('PK-240320'));
    });

    // Skenario 9 & 10: Unit test validasi kode manual
    test('9 & 10. Manual code validation logic test', () {
      final manager = SellerTransactionManager();
      const targetId = 'PK-240319';
      final targetOrder = manager.getOrderById(targetId)!;
      final otherOrder = manager.getOrderById('PK-240320')!;

      // 9. Valid manual code (pickupToken)
      final validManual = manager.validateManualCodeForOrder(
        manualCode: targetOrder.pickupToken,
        targetOrderId: targetId,
      );
      expect(validManual.isValid, isTrue);
      expect(validManual.message, 'Kode Berhasil Diverifikasi');
      expect(validManual.type, QrValidationType.valid);

      // 10. Empty manual code
      final emptyManual = manager.validateManualCodeForOrder(
        manualCode: '',
        targetOrderId: targetId,
      );
      expect(emptyManual.isValid, isFalse);
      expect(emptyManual.type, QrValidationType.invalidFormat);

      // 10b. Manual code from another order
      final otherManual = manager.validateManualCodeForOrder(
        manualCode: otherOrder.pickupToken,
        targetOrderId: targetId,
      );
      expect(otherManual.isValid, isFalse);
      expect(otherManual.type, QrValidationType.mismatchedOrder);
      expect(otherManual.message, contains('milik pesanan lain'));
    });

    // Skenario 11: Tombol 'Konfirmasi Pesanan Diambil' nonaktif sebelum verifikasi
    testWidgets(
        '11. Konfirmasi Pesanan Diambil button is disabled prior to verification',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final targetOrder = SellerTransactionManager()
          .transactions
          .firstWhere((t) => t.status == SellerTransactionStatus.menungguPengambilan);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerQrScannerPage(order: targetOrder),
        ),
      );
      await tester.pumpAndSettle();

      // Tombol ada di layar
      final btnFinder = find.widgetWithText(ElevatedButton, 'Konfirmasi Pesanan Diambil');
      expect(btnFinder, findsOneWidget);

      final button = tester.widget<ElevatedButton>(btnFinder);
      // Sebelum QR / kode diverifikasi, onPressed harus null (disabled)
      expect(button.onPressed, isNull);

      // Mengetuk tombol disabled tidak memunculkan dialog konfirmasi
      await tester.tap(btnFinder);
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Selesai'), findsNothing);
    });

    // Skenario 6, 9, 12, 14: Verifikasi valid mengaktifkan tombol, konfirmasi menyelesaikan pesanan secara sinkron
    testWidgets(
        '6, 9, 12, 14. Verification enables confirmation button, completes order, and synchronizes state',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final manager = SellerTransactionManager();
      final initialRescued = manager.totalRescuedKg; // 20
      final initialIncome = manager.totalNetIncome; // 100000

      final targetOrder = manager.transactions
          .firstWhere((t) => t.status == SellerTransactionStatus.menungguPengambilan);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerQrScannerPage(
            order: targetOrder,
            autoVerifyForTest: true, // Skenario 6: simulasi verifikasi sukses
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Banner verifikasi sukses muncul
      expect(find.text('QR Berhasil Diverifikasi'), findsOneWidget);
      expect(find.text('TERVERIFIKASI'), findsOneWidget);

      // Skenario 11 check: Sekarang tombol aktif
      final btnFinder = find.widgetWithText(ElevatedButton, 'Konfirmasi Pesanan Diambil');
      final button = tester.widget<ElevatedButton>(btnFinder);
      expect(button.onPressed, isNotNull);

      // Skenario 12: Konfirmasi pesanan diambil
      await tester.tap(btnFinder);
      await tester.pumpAndSettle();

      // Dialog konfirmasi serah terima muncul
      expect(find.text('Konfirmasi Pesanan Diambil'), findsWidgets);
      expect(find.text('Konfirmasi Selesai'), findsOneWidget);

      await tester.tap(find.text('Konfirmasi Selesai'));
      await tester.pumpAndSettle();

      // Navigasi ke SellerOrderCompletedPage
      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);
      expect(find.text('Pesanan Selesai'), findsOneWidget);
      expect(find.text('Pesanan berhasil diselesaikan'), findsOneWidget);
      expect(find.text(targetOrder.id), findsOneWidget);
      expect(find.text('SELESAI'), findsOneWidget);

      // Skenario 14: Status tersinkronisasi di SellerTransactionManager
      final updatedOrder = manager.getOrderById(targetOrder.id);
      expect(updatedOrder?.status, SellerTransactionStatus.selesai);
      expect(manager.totalRescuedKg, initialRescued + targetOrder.weightKg);
      expect(manager.totalNetIncome, initialIncome + targetOrder.totalPrice);
    });

    // Skenario 13: Pencegahan konfirmasi ganda
    test('13. Completed order cannot be re-confirmed (prevent double completion)', () {
      final manager = SellerTransactionManager();
      final completedOrder = manager.transactions
          .firstWhere((t) => t.status == SellerTransactionStatus.selesai);

      // Coba validasi QR pada pesanan yang sudah selesai
      final result = manager.validateQrForOrder(
        qrCode: completedOrder.qrPayload,
        targetOrderId: completedOrder.id,
      );
      expect(result.isValid, isFalse);
      expect(result.type, QrValidationType.alreadyCompleted);
      expect(result.message, contains('sudah selesai'));

      // Coba validasi kode manual pada pesanan yang sudah selesai
      final manualResult = manager.validateManualCodeForOrder(
        manualCode: completedOrder.pickupToken,
        targetOrderId: completedOrder.id,
      );
      expect(manualResult.isValid, isFalse);
      expect(manualResult.type, QrValidationType.alreadyCompleted);

      // Coba panggil confirmPickup lagi pada pesanan yang sudah selesai
      final currentKg = manager.totalRescuedKg;
      final currentIncome = manager.totalNetIncome;
      manager.confirmPickup(completedOrder.id);

      // Nilai stats tidak boleh bertambah ganda
      expect(manager.totalRescuedKg, currentKg);
      expect(manager.totalNetIncome, currentIncome);
    });
  });
}
