import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/buyer/presentation/pages/cart_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/checkout_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/order_confirmation_page.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/home/data/dummy_feed_data.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_order_completed_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';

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

  group('Phase 2: Checkout, Multi-Seller Splitting & Stock Rules', () {
    test('1 & 7. Buyer single-store checkout creates valid OrderModel/OrderItemModel, payment, and deducts stock',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final beforeProduct = await productRepo.getProductById('prod_2');
      expect(beforeProduct, isNotNull);
      final initialStock = beforeProduct!.maxStockKg; // 3 Kg

      final feedProduct = ProductUiMapper.toFeedProduct(beforeProduct);
      CartManager().addItem(feedProduct, 2);

      final result = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
        notes: 'Siapkan di depan toko',
        paymentMethod: PaymentMethod.codPickup,
        serviceFeePerOrder: 500,
      );

      expect(result.success, isTrue);
      expect(result.createdOrders.length, 1);

      final created = result.createdOrders.first;
      expect(created.buyerId, 'buyer_001');
      expect(created.sellerId, 'seller_001');
      expect(created.status, domain.UnifiedOrderStatus.pendingConfirmation);
      expect(created.items.length, 1);
      expect(created.items.first.productId, 'prod_2');
      expect(created.items.first.orderId, created.id);
      expect(created.items.first.quantity, 2);
      expect(created.payment.subtotal, 1000);
      expect(created.payment.serviceFee, 500);
      expect(created.payment.totalAmount, 1500);
      expect(created.payment.method, PaymentMethod.codPickup);
      expect(created.payment.status, PaymentStatus.pending);

      // Stock deducted in BOTH Buyer & Seller views
      final afterProduct = await productRepo.getProductById('prod_2');
      expect(afterProduct!.maxStockKg, initialStock - 2);
      expect(
        SellerProductManager().getProductById('prod_2')?.maxStockKg,
        initialStock - 2,
      );
      expect(
        DummyFeedData.products.firstWhere((p) => p.id == 'prod_2').maxStockKg,
        initialStock - 2,
      );
    });

    test('2 & 12. Multi-store cart splits checkout by sellerId with distinct unique orderNumbers',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final pSeller1 = await productRepo.getProductById('prod_2'); // seller_001
      final pSeller2 = await productRepo.getProductById('prod_3'); // seller_002
      final pSeller1Second =
          await productRepo.getProductById('prod_s1'); // seller_001
      expect(pSeller1, isNotNull);
      expect(pSeller2, isNotNull);
      expect(pSeller1Second, isNotNull);

      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1!), 1);
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller2!), 2);
      CartManager().addItem(ProductUiMapper.toFeedProduct(pSeller1Second!), 3);

      final result = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '16:00 WIB',
      );

      expect(result.success, isTrue);
      expect(result.createdOrders.length, 2);

      final sellerIds = result.createdOrders.map((o) => o.sellerId).toSet();
      expect(sellerIds, {'seller_001', 'seller_002'});

      final orderNumbers =
          result.createdOrders.map((o) => o.orderNumber).toSet();
      expect(orderNumbers.length, 2);

      final seller1Order =
          result.createdOrders.firstWhere((o) => o.sellerId == 'seller_001');
      final seller2Order =
          result.createdOrders.firstWhere((o) => o.sellerId == 'seller_002');
      expect(seller1Order.items.length, 2);
      expect(seller2Order.items.length, 1);

      expect((await productRepo.getProductById('prod_2'))!.maxStockKg, 2);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 5);
      expect((await productRepo.getProductById('prod_3'))!.maxStockKg, 10);
    });

    test('8. Checkout fails atomically if stock is insufficient and makes zero partial stock reductions',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final validProd = await productRepo.getProductById('prod_s1'); // 8 Kg
      final limitedProd = await productRepo.getProductById('prod_2'); // 3 Kg
      final beforeOrdersCount =
          (await RepositoryRegistry.instance.orderRepository.getAllOrders())
              .length;

      final result = await RepositoryRegistry.instance.orderLifecycleService
          .checkout(
        lines: [
          CheckoutLineInput(
            productId: validProd!.id,
            sellerId: validProd.sellerId,
            sellerName: validProd.sellerName,
            storeAddress: validProd.locationAddress,
            distanceKm: validProd.distanceKm,
            isOpen: validProd.isOpen,
            productName: validProd.name,
            unitPrice: validProd.price,
            quantity: 2,
            fallbackMaxStockKg: validProd.maxStockKg,
          ),
          CheckoutLineInput(
            productId: limitedProd!.id,
            sellerId: limitedProd.sellerId,
            sellerName: limitedProd.sellerName,
            storeAddress: limitedProd.locationAddress,
            distanceKm: limitedProd.distanceKm,
            isOpen: limitedProd.isOpen,
            productName: limitedProd.name,
            unitPrice: limitedProd.price,
            quantity: 99, // exceeds 3 Kg!
            fallbackMaxStockKg: limitedProd.maxStockKg,
          ),
        ],
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, contains('tidak mencukupi'));

      // Neither product lost any stock!
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 8);
      expect((await productRepo.getProductById('prod_2'))!.maxStockKg, 3);
      expect(
        (await RepositoryRegistry.instance.orderRepository.getAllOrders())
            .length,
        beforeOrdersCount,
      );
    });

    test('10. Idempotent checkout prevents duplicate orders on repeated calls',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final prod = (await productRepo.getProductById('prod_2'))!;
      final beforeOrdersCount = (await orderRepo.getAllOrders()).length;

      final lines = [
        CheckoutLineInput(
          productId: prod.id,
          sellerId: prod.sellerId,
          sellerName: prod.sellerName,
          storeAddress: prod.locationAddress,
          distanceKm: prod.distanceKm,
          isOpen: prod.isOpen,
          productName: prod.name,
          unitPrice: prod.price,
          quantity: 2,
          fallbackMaxStockKg: prod.maxStockKg,
        ),
      ];

      final first = await RepositoryRegistry.instance.orderLifecycleService
          .checkout(
        lines: lines,
        pickupSchedule: 'Hari ini',
        pickupTime: '10:00 WIB',
        idempotencyKey: 'same_checkout_tap',
      );
      final replay = await RepositoryRegistry.instance.orderLifecycleService
          .checkout(
        lines: lines,
        pickupSchedule: 'Hari ini',
        pickupTime: '10:00 WIB',
        idempotencyKey: 'same_checkout_tap',
      );

      expect(first.success, isTrue);
      expect(replay.success, isTrue);
      expect(replay.wasIdempotentReplay, isTrue);
      expect(replay.createdOrders.single.id, first.createdOrders.single.id);
      expect((await orderRepo.getAllOrders()).length, beforeOrdersCount + 1);
      // Stock only deducted once (3 - 2 = 1)
      expect((await productRepo.getProductById('prod_2'))!.maxStockKg, 1);
    });
  });

  group('Phase 2: Seller Routing, Status Transitions, Cancellation & Guards', () {
    test('3 & 6. Order appears ONLY on matching Seller and stays synced across status updates',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final bakeryProduct =
          (await productRepo.getProductById('prod_3'))!; // seller_002

      CartManager().addItem(ProductUiMapper.toFeedProduct(bakeryProduct), 2);
      final checkout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '16:00 WIB',
      );
      final order = checkout.createdOrders.single;

      // Active seller is seller_001 by default -> must NOT see seller_002's order!
      expect(SellerTransactionManager().getOrderById(order.id), isNull);
      expect(
        SellerTransactionManager().incomingOrders.any((o) => o.id == order.id),
        isFalse,
      );

      // Login as seller_002 -> MUST see this incoming order
      await AuthManager().loginWithEmailOrPhone(
        identifier: 'dagobakery@gmail.com',
        password: 'password123',
      );
      expect(SellerTransactionManager().getOrderById(order.id), isNotNull);
      expect(
        SellerTransactionManager().incomingOrders.any((o) => o.id == order.id),
        isTrue,
      );

      // Full status sync: pendingConfirmation -> processing -> readyForPickup -> completed
      expect(SellerTransactionManager().acceptOrder(order.id), isTrue);
      expect(
        OrderManager().getOrder(order.orderNumber)?.orderStatus,
        OrderStatus.processing,
      );

      expect(SellerTransactionManager().markReadyForPickup(order.id), isTrue);
      expect(
        OrderManager().getOrder(order.orderNumber)?.orderStatus,
        OrderStatus.readyForPickup,
      );

      expect(SellerTransactionManager().confirmPickup(order.id), isTrue);
      expect(
        OrderManager().getOrder(order.orderNumber)?.orderStatus,
        OrderStatus.completed,
      );
    });

    test('4, 5, 9 & 11. Cancellation restores stock once; terminal orders cannot be re-processed or picked up',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final prod = (await productRepo.getProductById('prod_s1'))!; // 8 Kg

      CartManager().addItem(ProductUiMapper.toFeedProduct(prod), 3);
      final checkout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '14:00 WIB',
      );
      final order = checkout.createdOrders.single;

      // Stock decreased 8 -> 5 Kg
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 5);

      // Seller rejects order -> cancelled & stock restored to 8 Kg
      expect(
        SellerTransactionManager()
            .cancelTransaction(order.id, reason: 'Stok habis mendadak'),
        isTrue,
      );
      expect(
        OrderManager().getOrder(order.orderNumber)?.orderStatus,
        OrderStatus.cancelled,
      );
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 8);

      // Duplicate cancellation must NOT double-restore stock (still 8 Kg)
      expect(OrderManager().cancelOrder(order.orderNumber), isFalse);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 8);

      // Cancelled order CANNOT be confirmed for pickup or re-processed
      expect(SellerTransactionManager().acceptOrder(order.id), isFalse);
      expect(SellerTransactionManager().confirmPickup(order.id), isFalse);
      expect(
        SellerTransactionManager()
            .validateManualCodeForOrder(
              manualCode: order.id,
              targetOrderId: order.id,
            )
            .isValid,
        isFalse,
      );

      // Completed order CANNOT be processed again or cancelled
      final prod2 = (await productRepo.getProductById('prod_s1'))!;
      CartManager().clearCart();
      CartManager().addItem(ProductUiMapper.toFeedProduct(prod2), 2);
      final secondCheckout = await OrderManager().checkoutCartItems(
        selectedItems: CartManager().items.where((i) => i.isSelected).toList(),
        pickupSchedule: 'Hari ini',
        pickupTime: '16:00 WIB',
      );
      final order2 = secondCheckout.createdOrders.single;
      SellerTransactionManager().confirmOrder(order2.id);
      expect(SellerTransactionManager().confirmPickup(order2.id), isTrue);

      expect(SellerTransactionManager().acceptOrder(order2.id), isFalse);
      expect(SellerTransactionManager().confirmPickup(order2.id), isFalse);
      expect(SellerTransactionManager().cancelTransaction(order2.id), isFalse);
      expect(OrderManager().cancelOrder(order2.orderNumber), isFalse);
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 6);
    });
  });

  group('Phase 2: End-to-End Widget Integration (Buyer -> Seller -> Buyer)', () {
    testWidgets(
        'Buyer Checkout from Cart -> Multiple incoming orders on SellerIncomingOrderPage -> Process -> Pickup -> Buyer sees Selesai',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final productRepo = RepositoryRegistry.instance.productRepository;
      final p1 = (await productRepo.getProductById('prod_s1'))!; // seller_001

      // Seed Cart with seller_001 item and checkout through UI (CartPage -> CheckoutPage -> OrderConfirmationPage)
      CartManager().addItem(ProductUiMapper.toFeedProduct(p1), 2);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CartPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Checkout Pesanan'));
      await tester.pumpAndSettle();

      expect(find.byType(CheckoutPage), findsOneWidget);
      await tester.tap(find.text('Buat Pesanan'));
      await tester.pumpAndSettle();

      expect(find.byType(OrderConfirmationPage), findsOneWidget);
      expect(find.text('MENUNGGU KONFIRMASI'), findsWidgets);

      // Stock must have dropped from 8 -> 6 Kg
      expect((await productRepo.getProductById('prod_s1'))!.maxStockKg, 6);

      // Find the newly created order for seller_001 (alongside existing PK-240321 so there are 2 incoming orders!)
      final incomingOrders = SellerTransactionManager().incomingOrders;
      expect(incomingOrders.length, 2);
      final buyerCheckoutOrder =
          incomingOrders.firstWhere((o) => o.buyerName == 'Parman Pratama');

      // Open SellerIncomingOrderPage -> supports both incoming orders simultaneously
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('seller_incoming_app'),
          theme: AppTheme.lightTheme,
          home: const SellerIncomingOrderPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 pesanan baru masuk'), findsOneWidget);
      expect(find.text(buyerCheckoutOrder.id), findsOneWidget);
      expect(find.text('PK-240321'), findsOneWidget);

      // Tap "Proses" on the newly arrived Buyer order (first card)
      await tester.tap(find.widgetWithText(OutlinedButton, 'Proses').first);
      await tester.pumpAndSettle();

      // Verify status transitioned to processing on Buyer side!
      expect(
        OrderManager().getOrder(buyerCheckoutOrder.id)?.orderStatus,
        OrderStatus.processing,
      );

      // Seller opens Riwayat Transaksi -> filter 'Diproses' -> tap 'Siap Diambil'
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('seller_history_app'),
          theme: AppTheme.lightTheme,
          home: const SellerTransactionHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Diproses').first);
      await tester.pumpAndSettle();
      expect(find.text(buyerCheckoutOrder.id), findsOneWidget);

      await tester.tap(find.text('Siap Diambil'));
      await tester.pumpAndSettle();

      expect(
        OrderManager().getOrder(buyerCheckoutOrder.id)?.orderStatus,
        OrderStatus.readyForPickup,
      );

      final readyOrder =
          SellerTransactionManager().getOrderById(buyerCheckoutOrder.id)!;

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('seller_pickup_app'),
          theme: AppTheme.lightTheme,
          home: SellerPickupConfirmationPage(order: readyOrder),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masukkan kode secara manual'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), readyOrder.pickupToken);
      await tester.pump();
      await tester.tap(find.text('Verifikasi & Selesai'));
      await tester.pumpAndSettle();

      expect(find.byType(SellerOrderCompletedPage), findsOneWidget);
      expect(find.textContaining('Hari ini, '), findsOneWidget);

      // Verify Buyer OrderConfirmationPage shows SELESAI for the same order!
      final buyerCompletedOrder =
          OrderManager().getOrder(buyerCheckoutOrder.id)!;
      expect(buyerCompletedOrder.orderStatus, OrderStatus.completed);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('buyer_confirm_app'),
          theme: AppTheme.lightTheme,
          home: OrderConfirmationPage(order: buyerCompletedOrder),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Selesai'), findsOneWidget);
      expect(find.text('SELESAI'), findsWidgets);
    });
  });
}
