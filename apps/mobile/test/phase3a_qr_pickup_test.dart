import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/pickup_payload.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/history/presentation/pages/order_qr_page.dart';
import 'package:foodrescue/features/history/presentation/widgets/dynamic_qr_code.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_qr_scanner_page.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  setUp(() async {
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    CartManager().clearCart();
    OrderManager().resetToDefault();
    SellerProductManager().resetToDefault();
    SellerProfileManager().resetToDefault();
    SellerTransactionManager().reset();
  });

  group('Phase 3A: Structured QR Payload & Token Security', () {
    test('1 & 2. Checkout generates unique non-personal structured JSON payloads and tokens',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final pSeller1 = await productRepo.getProductById('prod_2');
      final pSeller1Second = await productRepo.getProductById('prod_s1');
      expect(pSeller1, isNotNull);
      expect(pSeller1Second, isNotNull);

      // Checkout order #1
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1!), 1);
      final firstCheckout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
        notes: 'Ambil di kasir',
      );
      expect(firstCheckout.success, isTrue);
      final order1 = firstCheckout.createdOrders.first;

      // Checkout order #2
      CartManager().clearCart();
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1Second!), 1);
      final secondCheckout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '15:00 WIB',
      );
      expect(secondCheckout.success, isTrue);
      final order2 = secondCheckout.createdOrders.first;

      // Unique tokens & QR payloads per order
      expect(order1.pickup.pickupToken, startsWith('FRP-'));
      expect(order2.pickup.pickupToken, startsWith('FRP-'));
      expect(order1.pickup.pickupToken, isNot(order2.pickup.pickupToken));
      expect(order1.pickup.qrPayload, isNot(order2.pickup.qrPayload));
      expect(order1.pickup.isTokenUsed, isFalse);

      // Verify JSON schema and absence of buyer personal data
      final decoded1 = jsonDecode(order1.pickup.qrPayload) as Map<String, dynamic>;
      expect(decoded1['v'], PickupQrPayload.currentVersion);
      expect(decoded1['orderId'], order1.id);
      expect(decoded1['token'], order1.pickup.pickupToken);
      expect(decoded1.keys.toSet(), equals({'v', 'orderId', 'token'}));

      final payloadLower = order1.pickup.qrPayload.toLowerCase();
      expect(payloadLower, isNot(contains('parman')));
      expect(payloadLower, isNot(contains('gmail')));
      expect(payloadLower, isNot(contains('812')));
    });

    test('3. Strict PickupPayloadCodec rejects plain IDs, empty, malformed, and bad schemas', () {
      expect(PickupPayloadCodec.tryParse(''), isNull);
      expect(PickupPayloadCodec.tryParse('   '), isNull);
      expect(PickupPayloadCodec.tryParse('PK-240318'), isNull);
      expect(PickupPayloadCodec.tryParse('#PK-240318'), isNull);
      expect(PickupPayloadCodec.tryParse('{invalid-json'), isNull);
      expect(PickupPayloadCodec.tryParse('["PK-240318"]'), isNull);
      expect(
        PickupPayloadCodec.tryParse(
          '{"v":99,"orderId":"PK-240318","token":"FRP-2403-18A7"}',
        ),
        isNull,
      );
      expect(
        PickupPayloadCodec.tryParse(
          '{"v":1,"orderId":"PK-240318","token":"123"}',
        ),
        isNull,
      );
      expect(
        PickupPayloadCodec.tryParse(
          '{"v":1,"orderId":"","token":"FRP-2403-18A7"}',
        ),
        isNull,
      );

      final parsed = PickupPayloadCodec.tryParse(
        '{"v":1,"orderId":"#PK-240318","token":"FRP-2403-18A7"}',
      );
      expect(parsed, isNotNull);
      expect(parsed!.version, 1);
      expect(parsed.orderId, 'PK-240318');
      expect(parsed.token, 'FRP-2403-18A7');
    });

    test('4. Shared deterministic fixture PK-240318 is ready for two-device emulator/phone pickup test', () {
      final repoOrder = RepositoryRegistry.instance.orderRepository
          .getOrderByIdSync('PK-240318');
      final buyerOrder = OrderManager().getOrder('PK-240318');
      final sellerOrder = SellerTransactionManager().getOrderById('PK-240318');

      expect(repoOrder, isNotNull);
      expect(buyerOrder, isNotNull);
      expect(sellerOrder, isNotNull);

      expect(repoOrder!.buyerId, 'buyer_001');
      expect(repoOrder.sellerId, 'seller_001');
      expect(repoOrder.status, domain.UnifiedOrderStatus.readyForPickup);
      expect(repoOrder.pickup.pickupToken, 'FRP-2403-18A7');
      expect(repoOrder.pickup.isTokenUsed, isFalse);

      final parsed = PickupPayloadCodec.tryParse(buyerOrder!.qrPayload);
      expect(parsed, isNotNull);
      expect(parsed!.orderId, 'PK-240318');
      expect(parsed.token, 'FRP-2403-18A7');
      expect(sellerOrder!.qrPayload, buyerOrder.qrPayload);
      expect(sellerOrder.pickupToken, 'FRP-2403-18A7');
    });
  });

  group('Phase 3A: Buyer OrderQrPage Status Gating', () {
    testWidgets('5. OrderQrPage renders QrImageView ONLY when readyForPickup',
        (WidgetTester tester) async {
      final manager = SellerTransactionManager();
      final pendingSellerOrder = manager.getOrderById('PK-240321')!;
      final pendingBuyerOrder = OrderManager().getOrder('PK-240321')!;

      // A. Pending confirmation -> QR locked
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OrderQrPage(order: pendingBuyerOrder),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('QR BELUM AKTIF'), findsOneWidget);
      expect(find.byType(DynamicQrCode), findsNothing);
      expect(find.byType(QrImageView), findsNothing);

      // B. Processing -> QR still locked
      manager.acceptOrder(pendingSellerOrder.id);
      await tester.pumpAndSettle();
      expect(find.text('QR BELUM AKTIF'), findsOneWidget);
      expect(find.byType(DynamicQrCode), findsNothing);
      expect(find.byType(QrImageView), findsNothing);

      // C. Ready for pickup -> Scannable QrImageView + copyable Token
      manager.markReadyForPickup(pendingSellerOrder.id);
      await tester.pumpAndSettle();
      expect(find.byType(DynamicQrCode), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Token: ${pendingBuyerOrder.pickupToken}'), findsOneWidget);

      // D. Completed -> QR deactivated
      manager.confirmPickup(
        pendingSellerOrder.id,
        verificationToken: pendingBuyerOrder.pickupToken,
      );
      await tester.pumpAndSettle();
      expect(find.text('QR TIDAK AKTIF'), findsOneWidget);
      expect(find.byType(DynamicQrCode), findsNothing);
      expect(find.byType(QrImageView), findsNothing);

      // E. Cancelled -> QR deactivated
      final pSeller1 = await RepositoryRegistry.instance.productRepository
          .getProductById('prod_2');
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1!), 1);
      final checkoutRes = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '17:00 WIB',
      );
      final cancelDomainId = checkoutRes.createdOrders.first.id;
      final cancelTarget = OrderManager().getOrder(cancelDomainId)!;
      manager.cancelTransaction(cancelDomainId, reason: 'Dibatalkan uji coba');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OrderQrPage(order: cancelTarget),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('QR TIDAK AKTIF'), findsOneWidget);
      expect(find.byType(DynamicQrCode), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
    });
  });

  group('Phase 3A: Seller Validation, Ownership & Anti-Replay Enforcement', () {
    test('6-12. Validates valid QR and rejects all invalid/unauthorized/replay scenarios',
        () async {
      final manager = SellerTransactionManager();
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final lifecycle = RepositoryRegistry.instance.orderLifecycleService;

      final target = manager.getOrderById('PK-240319')!;
      final otherSameSeller = manager.getOrderById('PK-240320')!;
      final pendingOrder = manager.getOrderById('PK-240321')!;

      final pSeller1Cancel = await RepositoryRegistry.instance.productRepository
          .getProductById('prod_2');
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1Cancel!), 1);
      final cancelCheckout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '17:00 WIB',
      );
      final cancelledDomain = cancelCheckout.createdOrders.first;
      await lifecycle.cancelOrder(cancelledDomain.id, reason: 'Dibatalkan uji coba');
      final cancelledOrder = manager.getOrderById(cancelledDomain.id)!;
      CartManager().clearCart();

      // 7. Wrong order (PK-240320 QR scanned for PK-240319)
      final mismatchedRes = manager.validateQrForOrder(
        qrCode: otherSameSeller.qrPayload,
        targetOrderId: target.id,
      );
      expect(mismatchedRes.isValid, isFalse);
      expect(mismatchedRes.type, QrValidationType.mismatchedOrder);

      // 8. Wrong token inside valid JSON structure
      final forgedPayload = PickupPayloadCodec.encode(
        orderId: target.id,
        token: 'FRP-0000-FAKE',
      );
      final wrongTokenRes = manager.validateQrForOrder(
        qrCode: forgedPayload,
        targetOrderId: target.id,
      );
      expect(wrongTokenRes.isValid, isFalse);
      expect(wrongTokenRes.type, QrValidationType.invalidToken);
      expect(
        manager.confirmPickup(target.id, verificationToken: 'FRP-0000-FAKE'),
        isFalse,
      );

      // 9. Plain order ID and malformed payload rejected in BOTH QR & manual
      expect(
        manager.validateQrForOrder(qrCode: target.id, targetOrderId: target.id).type,
        QrValidationType.invalidFormat,
      );
      expect(
        manager
            .validateQrForOrder(qrCode: 'not-a-qr-json', targetOrderId: target.id)
            .type,
        QrValidationType.invalidFormat,
      );
      expect(
        manager
            .validateManualCodeForOrder(
              manualCode: target.id,
              targetOrderId: target.id,
            )
            .type,
        QrValidationType.invalidFormat,
      );

      // 10. Non-readyForPickup statuses (pendingConfirmation, processing, cancelled)
      expect(
        manager
            .validateQrForOrder(
              qrCode: pendingOrder.qrPayload,
              targetOrderId: pendingOrder.id,
            )
            .type,
        QrValidationType.invalidStatus,
      );
      expect(
        manager
            .validateQrForOrder(
              qrCode: cancelledOrder.qrPayload,
              targetOrderId: cancelledOrder.id,
            )
            .type,
        QrValidationType.invalidStatus,
      );
      expect(manager.confirmPickup(pendingOrder.id), isFalse);
      expect(manager.confirmPickup(cancelledOrder.id), isFalse);

      // Processing order also rejected even with its own valid token
      manager.acceptOrder(pendingOrder.id);
      final processingOrder = manager.getOrderById(pendingOrder.id)!;
      expect(
        manager
            .validateQrForOrder(
              qrCode: processingOrder.qrPayload,
              targetOrderId: processingOrder.id,
            )
            .type,
        QrValidationType.invalidStatus,
      );
      expect(manager.confirmPickup(processingOrder.id), isFalse);

      // 11. Wrong seller ownership (seller_002 order vs active seller_001)
      final pSeller2 =
          await RepositoryRegistry.instance.productRepository.getProductById('prod_3');
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller2!), 1);
      final seller2Checkout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '16:00 WIB',
      );
      final seller2Order = seller2Checkout.createdOrders.first;
      await lifecycle.acceptOrder(seller2Order.id);
      final markedReady = await lifecycle.markReadyForPickup(seller2Order.id);
      expect(markedReady, isTrue);
      final seller2Ready = orderRepo.getOrderByIdSync(seller2Order.id)!;
      expect(seller2Ready.sellerId, 'seller_002');
      expect(seller2Ready.status, domain.UnifiedOrderStatus.readyForPickup);

      final unauthorizedRes = lifecycle.validatePickupQr(
        rawPayload: seller2Ready.pickup.qrPayload,
        expectedOrderId: seller2Ready.id,
        currentSellerId: 'seller_001',
      );
      expect(unauthorizedRes.isValid, isFalse);
      expect(unauthorizedRes.status, PickupValidationStatus.unauthorizedSeller);
      expect(
        await lifecycle.completePickup(
          seller2Ready.id,
          expectedToken: seller2Ready.pickup.pickupToken,
          verifiedBySellerId: 'seller_001',
        ),
        isFalse,
      );
      expect(
        manager
            .validateQrForOrder(
              qrCode: seller2Ready.pickup.qrPayload,
              targetOrderId: seller2Ready.id,
            )
            .type,
        QrValidationType.unauthorizedSeller,
      );

      // 6. Happy path verification + completion updates timestamps, payment, and single-use flag
      final beforeRescuedKg = manager.totalRescuedKg;
      final beforeIncome = manager.totalNetIncome;
      final validRes = manager.validateQrForOrder(
        qrCode: target.qrPayload,
        targetOrderId: target.id,
      );
      expect(validRes.isValid, isTrue);
      expect(validRes.type, QrValidationType.valid);

      final verifiedTime = DateTime(2026, 11, 25, 16, 45);
      final confirmed = manager.confirmPickup(
        target.id,
        verificationToken: target.pickupToken,
        completedAt: verifiedTime,
      );
      expect(confirmed, isTrue);

      final updatedDomain = orderRepo.getOrderByIdSync(target.id)!;
      expect(updatedDomain.status, domain.UnifiedOrderStatus.completed);
      expect(updatedDomain.pickup.status, PickupStatus.pickedUp);
      expect(updatedDomain.pickup.verifiedAt, verifiedTime);
      expect(updatedDomain.pickup.verifiedBySellerId, 'seller_001');
      expect(updatedDomain.pickup.isTokenUsed, isTrue);
      expect(updatedDomain.pickup.tokenUsedAt, verifiedTime);
      expect(updatedDomain.payment.status, PaymentStatus.paid);

      // 12. Anti-replay & double-confirmation prevention
      expect(manager.totalRescuedKg, beforeRescuedKg + target.weightKg);
      expect(manager.totalNetIncome, beforeIncome + target.totalPrice);

      expect(
        manager
            .validateQrForOrder(
              qrCode: target.qrPayload,
              targetOrderId: target.id,
            )
            .type,
        QrValidationType.alreadyCompleted,
      );
      expect(
        manager
            .validateManualCodeForOrder(
              manualCode: target.pickupToken,
              targetOrderId: target.id,
            )
            .type,
        QrValidationType.alreadyCompleted,
      );
      expect(manager.confirmPickup(target.id), isFalse);
      expect(manager.totalRescuedKg, beforeRescuedKg + target.weightKg);
      expect(manager.totalNetIncome, beforeIncome + target.totalPrice);

      // Explicit tokenUsed guard when an uncompleted order carries an already-consumed token
      final tamperedOrder = seller2Ready.copyWith(
        id: 'PK-REPLAY01',
        orderNumber: '#PK-REPLAY01',
        sellerId: 'seller_001',
        pickup: seller2Ready.pickup.copyWith(
          orderId: 'PK-REPLAY01',
          pickupToken: 'FRP-USED-9999',
          qrPayload: PickupPayloadCodec.encode(
            orderId: 'PK-REPLAY01',
            token: 'FRP-USED-9999',
          ),
          isTokenUsed: true,
        ),
      );
      await orderRepo.createOrder(tamperedOrder);
      final replayRes = manager.validateQrForOrder(
        qrCode: tamperedOrder.pickup.qrPayload,
        targetOrderId: 'PK-REPLAY01',
      );
      expect(replayRes.isValid, isFalse);
      expect(replayRes.type, QrValidationType.tokenUsed);
    });
  });

  group('Phase 3A: SellerQrScannerPage Widget Verification', () {
    testWidgets(
        '13. Manual entry starts empty, rejects bare ID / bad token, verifies FRP token, and completes synchronously',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final target = SellerTransactionManager().getOrderById('PK-240318')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerQrScannerPage(order: target),
        ),
      );
      await tester.pumpAndSettle();

      // Open manual verification dialog
      await tester.tap(find.text('Masukkan kode secara manual'));
      await tester.pumpAndSettle();

      // TextField must NOT be pre-filled with order ID
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);

      // Entering bare order ID fails validation
      await tester.enterText(find.byType(TextField), target.id);
      await tester.pump();
      await tester.tap(find.text('Verifikasi Kode'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Masukkan token pickup'), findsOneWidget);

      // Entering valid pickup token succeeds
      await tester.enterText(find.byType(TextField), target.pickupToken);
      await tester.pump();
      await tester.tap(find.text('Verifikasi Kode'));
      await tester.pumpAndSettle();

      expect(find.text('TERVERIFIKASI'), findsOneWidget);

      // Confirm pickup
      await tester.tap(find.text('Konfirmasi Pesanan Diambil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi Selesai'));
      await tester.pumpAndSettle();

      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);
      expect(find.text('PK-240318'), findsOneWidget);

      // Both Buyer & Seller reflect completed status and used token
      final buyerCompleted = OrderManager().getOrder('PK-240318')!;
      expect(buyerCompleted.orderStatus, OrderStatus.completed);
      expect(buyerCompleted.isTokenUsed, isTrue);

      final repoCompleted = RepositoryRegistry.instance.orderRepository
          .getOrderByIdSync('PK-240318')!;
      expect(repoCompleted.status, domain.UnifiedOrderStatus.completed);
      expect(repoCompleted.pickup.isTokenUsed, isTrue);
      expect(repoCompleted.payment.status, PaymentStatus.paid);
    });
  });
}
