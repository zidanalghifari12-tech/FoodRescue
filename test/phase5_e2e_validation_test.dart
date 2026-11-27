import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/mock_auth_repository.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/pickup_payload.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain_user;
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/core/notifications/app_notification_manager.dart';
import 'package:foodrescue/core/session/session_storage.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart' as ui_auth;
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/buyer/presentation/pages/cart_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/checkout_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/order_confirmation_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/product_detail_page.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/chat/presentation/pages/store_chat_page.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/history/presentation/pages/order_qr_page.dart';
import 'package:foodrescue/features/history/presentation/pages/transaction_history_page.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_dashboard_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_qr_scanner_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  setUp(() async {
    RepositoryRegistry.instance.configure(
      authRepository: MockAuthRepository(sessionStorage: InMemorySessionStorage()),
    );
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    OrderManager().resetToDefault();
    SellerProductManager().resetToDefault();
    SellerTransactionManager().reset();
    ChatManager().reset();
    SellerChatManager().reset();
    AppNotificationManager().reset();
  });

  group('Phase 5: Buyer End-to-End Validation', () {
    testWidgets(
      'Full 13-step Buyer journey: register -> login -> list -> detail -> cart -> checkout -> order -> history -> chat -> QR -> seller pickup -> completed',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final productRepo = RepositoryRegistry.instance.productRepository;
        final orderRepo = RepositoryRegistry.instance.orderRepository;
        final initialProduct = await productRepo.getProductById('prod_2');
        expect(initialProduct, isNotNull);
        final initialStock = initialProduct!.maxStockKg;

        // 1. Register new Buyer account
        final regRes = await AuthManager().registerBuyer(
          name: 'Andi Peternak Baru',
          phone: '085700011122',
          email: 'andi.baru@peternak.id',
          password: 'password123',
          authMethod: ui_auth.AuthMethod.emailPassword,
        );
        expect(regRes.success, isTrue);
        final newBuyerId = regRes.user!.id;

        // Logout then log back in as newly registered Buyer
        await AuthManager().logout();
        expect(AuthManager().isAuthenticated, isFalse);

        // 2. Login Buyer
        final loginRes = await AuthManager().loginWithEmailOrPhone(
          identifier: 'andi.baru@peternak.id',
          password: 'password123',
        );
        expect(loginRes.success, isTrue);
        expect(AuthManager().isBuyer, isTrue);
        // Fresh buyer starts with empty cart, zero orders, zero threads (no leakage!)
        expect(CartManager().items, isEmpty);
        expect(OrderManager().orders, isEmpty);
        expect(ChatManager().conversations, isEmpty);

        // 3. Browse Product List on BuyerHomeScreen
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_buyer_home'),
            theme: AppTheme.lightTheme,
            home: const BuyerHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('buyer_dashboard_summary_card')), findsNothing);
        expect(find.text('AP'), findsOneWidget);
        expect(find.text('Sisa Sayuran Hijau & Kol Supermarket'), findsOneWidget);

        // 4. Open Product Detail
        await tester.tap(find.text('Sisa Sayuran Hijau & Kol Supermarket'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailPage), findsOneWidget);

        // Increment qty from 1 -> 2 Kg, tap Pesan / Ambil -> Konfirmasi -> CartPage
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pump();
        await tester.tap(find.text('Pesan / Ambil'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Konfirmasi'));
        await tester.pumpAndSettle();

        // 5. Verify CartPage has 1 item (only Andi's item, not buyer_001 defaults)
        expect(find.byType(CartPage), findsOneWidget);
        expect(CartManager().items.length, 1);
        expect(CartManager().items.single.quantity, 2);

        // Clear floating cart-added SnackBar so bottom Checkout button is unobscured
        ScaffoldMessenger.of(tester.element(find.byType(CartPage)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // 6. Checkout -> Buat Pesanan -> Order Created & OrderConfirmationPage
        await tester.tap(find.text('Checkout Pesanan'));
        await tester.pumpAndSettle();
        expect(find.byType(CheckoutPage), findsOneWidget);

        await tester.tap(find.text('Buat Pesanan'));
        await tester.pumpAndSettle();
        expect(find.byType(OrderConfirmationPage), findsOneWidget);
        expect(find.text('MENUNGGU KONFIRMASI'), findsWidgets);

        // 7. Verify OrderModel created and stock deducted in ProductRepository
        final buyerOrders = OrderManager().orders;
        expect(buyerOrders.length, 1);
        final createdOrder = buyerOrders.single;
        final domainOrder = orderRepo.getOrderByIdSync(createdOrder.orderNumber)!;
        expect(domainOrder.buyerId, newBuyerId);
        expect(domainOrder.sellerId, 'seller_001');
        expect(domainOrder.status, domain.UnifiedOrderStatus.pendingConfirmation);
        expect((await productRepo.getProductById('prod_2'))!.maxStockKg, initialStock - 2);

        // 8 & 9. TransactionHistoryPage shows Andi's order -> open OrderConfirmationPage
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_buyer_history'),
            theme: AppTheme.lightTheme,
            home: const TransactionHistoryPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sisa Sayuran Hijau & Kol Supermarket'), findsWidgets);

        await tester.tap(find.text('Sisa Sayuran Hijau & Kol Supermarket').first);
        await tester.pumpAndSettle();
        expect(find.byType(OrderConfirmationPage), findsOneWidget);
        expect(find.text(createdOrder.orderNumber), findsWidgets);

        // 10. Chat Toko from order confirmation & verify thread persisted
        await tester.tap(find.text('Chat Toko'));
        await tester.pumpAndSettle();
        expect(find.byType(StoreChatPage), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Tulis pesan...'),
          'Halo Bu Ida, pesanan baru atas nama Andi saya ambil sore ini.',
        );
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pumpAndSettle();

        expect(
          find.text('Halo Bu Ida, pesanan baru atas nama Andi saya ambil sore ini.'),
          findsOneWidget,
        );
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // 11. Open QR Pickup page while still pending -> QR must be gated!
        await tester.tap(find.text('Lihat QR Pesanan'));
        await tester.pumpAndSettle();
        expect(find.byType(OrderQrPage), findsOneWidget);
        expect(find.byType(QrImageView), findsNothing);

        // Seller logs in, accepts, and marks ready for pickup in shared repository context
        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'tokosayur.ida@gmail.com',
          password: 'password123',
        );
        expect(SellerTransactionManager().acceptOrder(domainOrder.id), isTrue);
        expect(SellerTransactionManager().markReadyForPickup(domainOrder.id), isTrue);

        // Buyer returns & views active QR -> QrImageView now rendered with valid payload
        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'andi.baru@peternak.id',
          password: 'password123',
        );
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_buyer_qr_ready'),
            theme: AppTheme.lightTheme,
            home: OrderQrPage(order: OrderManager().getOrder(domainOrder.id)!),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(QrImageView), findsOneWidget);

        // 12 & 13. Seller validates scanned QR & confirms pickup -> Buyer sees Completed & Paid
        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'tokosayur.ida@gmail.com',
          password: 'password123',
        );
        final sellerReady = SellerTransactionManager().getOrderById(domainOrder.id)!;
        final qrValidation = SellerTransactionManager().validateQrForOrder(
          qrCode: sellerReady.qrPayload,
          targetOrderId: sellerReady.id,
        );
        expect(qrValidation.isValid, isTrue);
        expect(
          SellerTransactionManager().confirmPickup(
            sellerReady.id,
            verificationToken: sellerReady.pickupToken,
          ),
          isTrue,
        );

        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'andi.baru@peternak.id',
          password: 'password123',
        );
        final buyerCompleted = OrderManager().getOrder(domainOrder.id)!;
        expect(buyerCompleted.orderStatus, OrderStatus.completed);
        expect(buyerCompleted.isTokenUsed, isTrue);

        final syncedRepoOrder = orderRepo.getOrderByIdSync(domainOrder.id)!;
        expect(syncedRepoOrder.payment.status, PaymentStatus.paid);
        expect(syncedRepoOrder.pickup.status, PickupStatus.pickedUp);
      },
    );
  });

  group('Phase 5: Seller End-to-End Validation', () {
    testWidgets(
      'Full 13-step Seller journey: register -> login -> dashboard -> product add -> incoming order -> process -> ready -> QR scanner -> confirm pickup -> history -> Buyer sync',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Register new Seller
        final sellerReg = await AuthManager().registerSeller(
          storeName: 'Kebun Pakan Nusantara',
          ownerName: 'Pak Budiarjo',
          storeAddress: 'Jl. Antasari No. 88, Bandung',
          phone: '085811122233',
          email: 'kebun.nusantara@toko.id',
          password: 'password123',
        );
        expect(sellerReg.success, isTrue);
        final newSellerId = sellerReg.user!.id;

        // 2. Logout & Login as new Seller
        await AuthManager().logout();
        final sellerLogin = await AuthManager().loginWithEmailOrPhone(
          identifier: 'kebun.nusantara@toko.id',
          password: 'password123',
        );
        expect(sellerLogin.success, isTrue);
        expect(AuthManager().isSeller, isTrue);

        // 3. Open SellerMainScreen & SellerDashboardPage -> starts cleanly at 0 metrics (zero leakage)
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_main'),
            theme: AppTheme.lightTheme,
            home: const SellerMainScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kebun Pakan Nusantara'), findsOneWidget);
        expect(find.text('Pengaturan Operasional'), findsOneWidget);
        expect(find.text('Pengaturan Akun'), findsOneWidget);
        expect(find.text('Keluar Akun'), findsOneWidget);
        expect(find.text('Dashboard Penjual'), findsNothing);
        expect(find.text('Upload Surplus'), findsNothing);
        expect(SellerProductManager().totalCount, 0);
        expect(SellerTransactionManager().transactions, isEmpty);
        expect(SellerTransactionManager().totalRescuedKg, 0);
        expect(SellerTransactionManager().totalNetIncome, 0);

        // Standalone SellerDashboardPage still reports zero live metrics for new Seller
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_dashboard_standalone'),
            theme: AppTheme.lightTheme,
            home: const SellerDashboardPage(showAppBar: true),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SellerDashboardPage), findsOneWidget);
        expect(find.text('0 Item'), findsOneWidget);

        // Return to SellerMainScreen and verify empty history + Bandung area
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_main_after_dash'),
            theme: AppTheme.lightTheme,
            home: const SellerMainScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Check empty history does NOT show fake '+18% Minggu ini'
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(find.byType(SellerTransactionHistoryPage), findsOneWidget);
        expect(find.text('+18% Minggu ini'), findsNothing);
        expect(find.text('Belum ada transaksi selesai'), findsOneWidget);
        expect(find.text('Bandung'), findsOneWidget);

        // 4. Add surplus product via AddEditProductPage
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        expect(find.byType(AddEditProductPage), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).first,
          'Ampas Singkong Fermentasi Segar',
        );
        await tester.ensureVisible(find.text('Simpan & Publikasikan Produk Surplus'));
        await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
        await tester.pumpAndSettle();

        expect(SellerProductManager().totalCount, 1);
        final createdProduct = SellerProductManager().products.single;
        expect(createdProduct.name, 'Ampas Singkong Fermentasi Segar');
        // Must use new Seller's profile storeName & address, NEVER hardcoded Ibu Ida!
        expect(createdProduct.sellerName, 'Kebun Pakan Nusantara');
        expect(createdProduct.locationAddress, 'Jl. Antasari No. 88, Bandung');

        // 5. Buyer (buyer_001) orders 2 units of new Seller's product
        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'parmanpratama01@gmail.com',
          password: 'password123',
        );
        CartManager().clearCart();
        CartManager().addItem(createdProduct, 2);
        final checkout = await OrderManager().checkoutCartItems(
          selectedItems: CartManager().items,
          pickupSchedule: 'Hari ini',
          pickupTime: '17:00 WIB',
        );
        expect(checkout.success, isTrue);
        final domainOrder = checkout.createdOrders.single;
        expect(domainOrder.sellerId, newSellerId);

        // 6. New Seller sees incoming order in SellerIncomingOrderPage
        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'kebun.nusantara@toko.id',
          password: 'password123',
        );
        expect(SellerTransactionManager().incomingCount, 1);

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_incoming'),
            theme: AppTheme.lightTheme,
            home: const SellerIncomingOrderPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(domainOrder.id), findsOneWidget);

        // 7. Process incoming order -> processing (single incoming order button is 'Proses Pesanan')
        await tester.tap(find.widgetWithText(OutlinedButton, 'Proses Pesanan'));
        await tester.pumpAndSettle();
        expect(OrderManager().getOrder(domainOrder.id)?.orderStatus, OrderStatus.processing);

        // 8. Mark ready for pickup -> readyForPickup
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_history_ready'),
            theme: AppTheme.lightTheme,
            home: const SellerTransactionHistoryPage(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Diproses').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Siap Diambil'));
        await tester.pumpAndSettle();
        expect(OrderManager().getOrder(domainOrder.id)?.orderStatus, OrderStatus.readyForPickup);

        // 9. Open SellerPickupConfirmationPage -> Mulai Pindai QR -> SellerQrScannerPage
        final readyTx = SellerTransactionManager().getOrderById(domainOrder.id)!;
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('phase5_seller_pickup_confirm'),
            theme: AppTheme.lightTheme,
            home: SellerPickupConfirmationPage(order: readyTx),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mulai Pindai QR'));
        await tester.pumpAndSettle();
        expect(find.byType(SellerQrScannerPage), findsOneWidget);

        // 10 & 11. Verify QR token + confirm pickup -> SellerOrderCompletedPage
        final scannedQr = SellerTransactionManager().validateQrForOrder(
          qrCode: readyTx.qrPayload,
          targetOrderId: readyTx.id,
        );
        expect(scannedQr.isValid, isTrue);

        await tester.tap(find.text('Masukkan kode secara manual'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), readyTx.pickupToken);
        await tester.pump();
        await tester.tap(find.text('Verifikasi Kode'));
        await tester.pumpAndSettle();
        expect(find.text('TERVERIFIKASI'), findsOneWidget);

        await tester.tap(find.text('Konfirmasi Pesanan Diambil'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Konfirmasi Selesai'));
        await tester.pumpAndSettle();
        expect(find.byType(SellerOrderCompletedPage), findsOneWidget);

        // 12 & 13. Check Seller history & stats + verify Buyer status synced to completed
        expect(SellerTransactionManager().completedCount, 1);
        expect(SellerTransactionManager().totalRescuedKg, 2);
        expect(SellerTransactionManager().totalNetIncome, readyTx.totalPrice);

        await AuthManager().logout();
        await AuthManager().loginWithEmailOrPhone(
          identifier: 'parmanpratama01@gmail.com',
          password: 'password123',
        );
        expect(OrderManager().getOrder(domainOrder.id)?.orderStatus, OrderStatus.completed);
      },
    );
  });

  group('Phase 5: Negative & Security Scenarios (16 Cases)', () {
    test('Cases 1-3: Unregistered login, duplicate email register, duplicate phone register rejected', () async {
      final authRepo = RepositoryRegistry.instance.authRepository;
      final beforeCount = (await authRepo.getUsers()).length;

      // 1. Unregistered email login
      final unregistered = await AuthManager().loginWithEmailOrPhone(
        identifier: 'tidak.ada@mail.com',
        password: 'password123',
      );
      expect(unregistered.success, isFalse);
      expect((await authRepo.getUsers()).length, beforeCount);

      // 2. Duplicate email registration (even across case)
      final dupEmail = await AuthManager().registerBuyer(
        name: 'Duplikat Email',
        phone: '089912345670',
        email: 'PARMANPRATAMA01@GMAIL.COM',
        password: 'password123',
        authMethod: ui_auth.AuthMethod.emailPassword,
      );
      expect(dupEmail.success, isFalse);

      // 3. Duplicate phone registration (even across role Seller/Buyer)
      final dupPhone = await AuthManager().registerSeller(
        storeName: 'Toko Duplikat Phone',
        ownerName: 'Pemilik',
        storeAddress: 'Jl. Test No 1, Metro',
        phone: '+62 812-3456-7890', // matches seller_001 normalized phone
        email: 'unik.baru@toko.id',
        password: 'password123',
      );
      expect(dupPhone.success, isFalse);
    });

    testWidgets('Case 4: Buyer cannot access Seller page', (tester) async {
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
          home: const SellerDashboardPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.text('Kembali ke Beranda Pembeli'), findsOneWidget);
    });

    test('Case 5: Seller cannot view or mutate other Seller orders or products', () async {
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'dagobakery@gmail.com', // seller_002
        password: 'password123',
      );

      // Seller_002 must not see seller_001's orders or products
      expect(SellerTransactionManager().getOrderById('PK-240321'), isNull);
      expect(SellerTransactionManager().getOrderById('PK-240318'), isNull);
      expect(SellerProductManager().getProductById('prod_s1'), isNull);

      // Seller_002 cannot mutate seller_001's orders
      expect(SellerTransactionManager().acceptOrder('PK-240321'), isFalse);
      expect(SellerTransactionManager().markReadyForPickup('PK-240321'), isFalse);
      expect(SellerTransactionManager().cancelTransaction('PK-240318'), isFalse);
      expect(
        RepositoryRegistry.instance.orderRepository
            .getOrderByIdSync('PK-240321')!
            .status,
        domain.UnifiedOrderStatus.pendingConfirmation,
      );

      // Seller_002 cannot mutate seller_001's product stock/status/deletion
      final prodBefore =
          RepositoryRegistry.instance.productRepository.getProductByIdSync('prod_s1')!;
      SellerProductManager().updateStock('prod_s1', 99);
      SellerProductManager().toggleActiveStatus('prod_s1');
      expect(SellerProductManager().duplicateProduct('prod_s1'), isNull);
      SellerProductManager().deleteProduct('prod_s1');

      final prodAfter =
          RepositoryRegistry.instance.productRepository.getProductByIdSync('prod_s1')!;
      expect(prodAfter.maxStockKg, prodBefore.maxStockKg);
      expect(prodAfter.status, prodBefore.status);
    });

    test('Cases 6-8: Insufficient stock checkout fails atomically; cancel restores stock once & guards ownership', () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final prod = (await productRepo.getProductById('prod_s1'))!; // 8 Kg
      final initialStock = prod.maxStockKg;

      // 6. Insufficient stock checkout fails atomically
      final failCheckout = await RepositoryRegistry.instance.orderLifecycleService.checkout(
        lines: [
          CheckoutLineInput(
            productId: prod.id,
            sellerId: prod.sellerId,
            sellerName: prod.sellerName,
            storeAddress: prod.locationAddress,
            distanceKm: prod.distanceKm,
            isOpen: prod.isOpen,
            productName: prod.name,
            unitPrice: prod.price,
            quantity: initialStock + 10,
            fallbackMaxStockKg: prod.maxStockKg,
          ),
        ],
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
      );
      expect(failCheckout.success, isFalse);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, initialStock);

      // Create valid order as buyer_001 (deducts 3 Kg)
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      CartManager().clearCart();
      CartManager().addItem(ProductUiMapper.toFeedProduct(prod), 3);
      final okCheckout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items,
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
      );
      expect(okCheckout.success, isTrue);
      final order = okCheckout.createdOrders.single;
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, initialStock - 3);

      // Another buyer (buyer_002) cannot cancel buyer_001's order
      await AuthManager().logout();
      await AuthManager().loginWithWhatsApp(
        phoneNumber: '081298765432', // buyer_002
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(OrderManager().cancelOrder(order.orderNumber), isFalse);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, initialStock - 3);

      // 7 & 8. Owner cancels -> stock restored ONCE; repeat cancel does NOT restore again
      await AuthManager().logout();
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      expect(OrderManager().cancelOrder(order.orderNumber), isTrue);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, initialStock);
      expect(OrderManager().cancelOrder(order.orderNumber), isFalse);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, initialStock);
    });

    test('Cases 9-13: QR negative validation (invalid format, wrong token, other seller QR, non-ready status, already used)', () async {
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );
      final manager = SellerTransactionManager();
      final readyOrder = manager.getOrderById('PK-240318')!;
      final pendingOrder = manager.getOrderById('PK-240321')!;
      final seller2OrderDomain =
          RepositoryRegistry.instance.orderRepository.getOrderByIdSync('PK-240322')!;

      // 9. Invalid format
      expect(
        manager.validateQrForOrder(qrCode: 'invalid-plain-string', targetOrderId: readyOrder.id).type,
        QrValidationType.invalidFormat,
      );

      // 10. Wrong token
      final forged = PickupPayloadCodec.encode(orderId: readyOrder.id, token: 'FRP-9999-XXXX');
      expect(
        manager.validateQrForOrder(qrCode: forged, targetOrderId: readyOrder.id).type,
        QrValidationType.invalidToken,
      );

      // 11. Other seller's QR
      expect(
        manager.validateQrForOrder(
          qrCode: seller2OrderDomain.pickup.qrPayload,
          targetOrderId: seller2OrderDomain.id,
        ).type,
        QrValidationType.unauthorizedSeller,
      );

      // 12. Not ready for pickup (pendingConfirmation & processing)
      expect(
        manager.validateQrForOrder(
          qrCode: pendingOrder.qrPayload,
          targetOrderId: pendingOrder.id,
        ).type,
        QrValidationType.invalidStatus,
      );

      // 13. Complete once, then already-used QR replay rejected
      expect(
        manager.confirmPickup(readyOrder.id, verificationToken: readyOrder.pickupToken),
        isTrue,
      );
      expect(
        manager.validateQrForOrder(
          qrCode: readyOrder.qrPayload,
          targetOrderId: readyOrder.id,
        ).type,
        QrValidationType.alreadyCompleted,
      );
    });

    test('Cases 14-16: Empty chat, invalid/logged-out chat session, and logout-then-switch account isolation', () async {
      final chatRepo = RepositoryRegistry.instance.chatRepository;
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      final initialThreadCount = ChatManager().getThreadById('chat_001')!.messages.length;

      // 14. Empty/whitespace message ignored
      final emptyRes = await ChatManager().sendMessage(threadId: 'chat_001', text: '    ');
      expect(emptyRes, isNull);
      expect(ChatManager().getThreadById('chat_001')!.messages.length, initialThreadCount);

      // Invalid/nonexistent threadId directly on ChatRepository throws instead of fabricating thread
      expect(
        () => chatRepo.sendMessage(
          threadId: 'nonexistent_thread_999',
          senderId: 'buyer_001',
          senderRole: domain_user.UserRole.buyer,
          text: 'Should fail',
        ),
        throwsStateError,
      );

      // 15. Sending chat message on invalidated / logged-out session is blocked
      await AuthManager().logout();
      expect(AuthManager().wasExplicitlyLoggedOut, isTrue);
      final loggedOutBuyerSend = await ChatManager().sendMessage(
        threadId: 'chat_001',
        text: 'Pesan saat sesi logout',
      );
      expect(loggedOutBuyerSend, isNull);
      await SellerChatManager().sendMessage('chat_001', 'Balasan saat sesi logout');
      expect(
        chatRepo.getThreadByIdSync('chat_001')!.messages.length,
        initialThreadCount,
      );

      // 16. Login with different account after logout has zero data leakage
      await AuthManager().loginWithWhatsApp(
        phoneNumber: '081298765432', // buyer_002
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(AuthManager().currentUser?.id, 'buyer_002');
      expect(UserProfileManager().profile.name, 'Rina Wulandari');
      expect(CartManager().items, isEmpty);
      expect(ChatManager().getThreadById('chat_001'), isNull);
    });
  });

  group('Phase 5: Data Consistency Audit & Session Lifecycle Validation', () {
    test('All 12 repository/UI state metrics stay consistent across Buyer & Seller operations without fake stats', () async {
      final authRepo = RepositoryRegistry.instance.authRepository;
      final productRepo = RepositoryRegistry.instance.productRepository;
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final chatRepo = RepositoryRegistry.instance.chatRepository;

      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );

      // Check initial counts match repository directly
      expect(
        OrderManager().orders.length,
        orderRepo.getBuyerOrdersSync('buyer_001').length,
      );
      expect(
        ChatManager().totalUnreadCount,
        chatRepo.getThreadsForBuyerSync('buyer_001').fold<int>(
              0,
              (s, t) => s + t.unreadCountFor(domain_user.UserRole.buyer),
            ),
      );
      expect(
        AppNotificationManager().unreadCountForRole(domain_user.UserRole.buyer),
        lessThanOrEqualTo(
          AppNotificationManager().notificationsForRole(domain_user.UserRole.buyer).length,
        ),
      );

      // Perform multi-mutation flow and verify every single entity stays aligned
      final targetProd = (await productRepo.getProductById('prod_2'))!;
      final stockBefore = targetProd.maxStockKg;
      CartManager().clearCart();
      CartManager().addItem(ProductUiMapper.toFeedProduct(targetProd), 2);
      expect(CartManager().selectedTotalCost, targetProd.price * 2);

      final res = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items,
        pickupSchedule: 'Hari ini',
        pickupTime: '15:00 WIB',
      );
      expect(res.success, isTrue);
      final order = res.createdOrders.single;

      expect((await productRepo.getProductById('prod_2'))!.maxStockKg, stockBefore - 2);
      expect(order.items.single.quantity, 2);
      expect(order.payment.status, PaymentStatus.pending);
      expect(order.pickup.status, PickupStatus.scheduled);
      expect(order.status, domain.UnifiedOrderStatus.pendingConfirmation);

      // Switch to Seller_001 -> check dashboard & chat & notification consistency
      await AuthManager().logout();
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );

      final expectedSellerOrders = orderRepo.getSellerOrdersSync('seller_001');
      expect(SellerTransactionManager().allOrders.length, expectedSellerOrders.length);
      expect(
        SellerProductManager().totalCount,
        productRepo.getSellerProductsSync('seller_001').length,
      );
      expect(
        SellerChatManager().totalCount,
        chatRepo.getThreadsForSellerSync('seller_001').length,
      );
      expect(
        SellerChatManager().unreadCount,
        chatRepo.getThreadsForSellerSync('seller_001').fold<int>(
              0,
              (s, t) => s + t.unreadCountFor(domain_user.UserRole.seller),
            ),
      );

      // Inactive / closed products cannot be added to Cart or checked out
      SellerProductManager().toggleActiveStatus('prod_s1');
      await AuthManager().logout();
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      final inactiveFeed = ProductUiMapper.toFeedProduct(
        (await productRepo.getProductById('prod_s1'))!,
      );
      CartManager().clearCart();
      CartManager().addItem(inactiveFeed, 1);
      expect(CartManager().items, isEmpty);
      expect(authRepo.getCurrentUserSync()?.id, 'buyer_001');
    });

    test('Session lifecycle across FileSessionStorage restart and Buyer<->Buyer cart isolation', () async {
      final tempDir = await Directory.systemTemp.createTemp('foodrescue_phase5_session_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final sessionFile = File('${tempDir.path}${Platform.pathSeparator}session.json');

      RepositoryRegistry.instance.configure(
        authRepository: MockAuthRepository(sessionStorage: FileSessionStorage(file: sessionFile)),
      );
      await RepositoryRegistry.instance.resetAll();
      AuthManager().resetToDefault();

      // Buyer 1 logs in and puts item in Cart
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'parmanpratama01@gmail.com',
        password: 'password123',
      );
      CartManager().clearCart();
      final prod2 =
          (await RepositoryRegistry.instance.productRepository.getProductById('prod_2'))!;
      CartManager().addItem(ProductUiMapper.toFeedProduct(prod2), 1);
      expect(CartManager().items.length, 1);

      // Simulated app close & cold reopen restores Buyer 1
      RepositoryRegistry.instance.configure(
        authRepository: MockAuthRepository(sessionStorage: FileSessionStorage(file: sessionFile)),
      );
      final restored = await AuthManager().restoreSession();
      expect(restored, isTrue);
      expect(AuthManager().currentUser?.id, 'buyer_001');

      // Explicit logout wipes session file AND transient cart
      await AuthManager().logout();
      expect(await sessionFile.exists(), isFalse);
      expect(CartManager().items, isEmpty);

      // Buyer 2 logs in -> Cart must remain isolated (0 items from Buyer 1)
      await AuthManager().loginWithWhatsApp(
        phoneNumber: '081298765432',
        expectedRole: ui_auth.UserRole.buyer,
      );
      expect(AuthManager().currentUser?.id, 'buyer_002');
      expect(CartManager().items, isEmpty);
      expect(
        OrderManager().orders.every((o) => o.orderNumber != 'PK-240318'),
        isTrue,
      );
    });
  });
}
