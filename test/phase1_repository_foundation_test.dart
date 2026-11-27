import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/models/cart_item_model.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/home/data/dummy_feed_data.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';

void main() {
  setUp(() async {
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    OrderManager().resetToDefault();
    SellerProductManager().resetToDefault();
    SellerTransactionManager().reset();
  });

  group('Phase 1: Seed Data & Relational Integrity', () {
    test('Seed data has at least 2 buyers and 2 sellers with zero ID conflicts',
        () async {
      final authRepo = RepositoryRegistry.instance.authRepository;
      final productRepo = RepositoryRegistry.instance.productRepository;
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final chatRepo = RepositoryRegistry.instance.chatRepository;

      final users = await authRepo.getUsers();
      final buyers = users.where((u) => u.role == UserRole.buyer).toList();
      final sellers = users.where((u) => u.role == UserRole.seller).toList();

      expect(buyers.length, greaterThanOrEqualTo(2));
      expect(sellers.length, greaterThanOrEqualTo(2));

      // Unique user IDs
      expect(users.map((u) => u.id).toSet().length, users.length);

      // Unique product IDs
      final products = await productRepo.getAllProducts();
      expect(products.map((p) => p.id).toSet().length, products.length);
      expect(products.length, greaterThanOrEqualTo(6));

      // Unique order IDs (specifically verifying PK-240318 conflict is resolved)
      final orders = await orderRepo.getAllOrders();
      final normalizedOrderIds =
          orders.map((o) => domain.OrderModel.normalizeId(o.id)).toList();
      expect(normalizedOrderIds.toSet().length, orders.length);

      final pk240318Orders =
          orders.where((o) => o.id == 'PK-240318').toList();
      expect(pk240318Orders.length, 1);
      expect(pk240318Orders.first.buyerId, 'buyer_001');
      expect(pk240318Orders.first.sellerId, 'seller_001');
      expect(
        pk240318Orders.first.status,
        domain.UnifiedOrderStatus.readyForPickup,
      );

      // Distinct order IDs for Nadia Putri historical & incoming orders
      expect(await orderRepo.getOrderById('PK-240315'), isNotNull);
      expect(await orderRepo.getOrderById('PK-240321'), isNotNull);

      // Unique chat thread IDs
      final buyerChats =
          await chatRepo.getThreadsForBuyer(MockSeedData.defaultBuyerId);
      final sellerChats =
          await chatRepo.getThreadsForSeller(MockSeedData.defaultSellerId);
      final allThreads = {...buyerChats, ...sellerChats};
      expect(allThreads.map((c) => c.id).toSet().length, allThreads.length);
    });

    test('All product and order foreign key relations are valid', () async {
      final authRepo = RepositoryRegistry.instance.authRepository;
      final productRepo = RepositoryRegistry.instance.productRepository;
      final orderRepo = RepositoryRegistry.instance.orderRepository;

      final users = await authRepo.getUsers();
      final buyerIds =
          users.where((u) => u.role == UserRole.buyer).map((u) => u.id).toSet();
      final sellerIds = users
          .where((u) => u.role == UserRole.seller)
          .map((u) => u.id)
          .toSet();

      final products = await productRepo.getAllProducts();
      final productById = {for (final p in products) p.id: p};

      for (final product in products) {
        expect(product.sellerId, isNotEmpty);
        expect(
          sellerIds.contains(product.sellerId),
          isTrue,
          reason: 'Product ${product.id} references unknown seller ${product.sellerId}',
        );
      }

      final orders = await orderRepo.getAllOrders();
      expect(orders.length, greaterThanOrEqualTo(3));

      for (final order in orders) {
        expect(order.id, isNotEmpty);
        expect(buyerIds.contains(order.buyerId), isTrue);
        expect(sellerIds.contains(order.sellerId), isTrue);
        expect(order.items, isNotEmpty);
        expect(order.payment.orderId, order.id);
        expect(order.pickup.orderId, order.id);

        for (final item in order.items) {
          expect(item.orderId, order.id);
          final product = productById[item.productId];
          expect(
            product,
            isNotNull,
            reason: 'Order ${order.id} item references unknown product ${item.productId}',
          );
          expect(
            product!.sellerId,
            order.sellerId,
            reason:
                'Order ${order.id} item product ${product.id} belongs to ${product.sellerId}, expected ${order.sellerId}',
          );
        }
      }
    });

    test('Domain models support JSON serialization and deserialization', () {
      const user = UserModel(
        id: 'buyer_test',
        role: UserRole.buyer,
        name: 'Tes Buyer',
        phoneNumber: '0811111111',
        email: 'tes@foodrescue.id',
      );
      expect(UserModel.fromJson(user.toJson()).id, user.id);
      expect(UserModel.fromJson(user.toJson()).role, UserRole.buyer);

      const product = ProductModel(
        id: 'prod_json',
        sellerId: 'seller_001',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Sayur Kol JSON',
        category: 'Sayur & Buah',
        stockLabel: '4 Kg',
        price: 1000,
        distanceKm: 1.5,
        status: 'Tersedia',
        maxStockKg: 4,
      );
      final parsedProduct = ProductModel.fromJson(product.toJson());
      expect(parsedProduct.sellerId, 'seller_001');
      expect(parsedProduct.maxStockKg, 4);

      const item = OrderItemModel(
        id: 'item_1',
        orderId: 'PK-990011',
        productId: 'prod_json',
        productName: 'Sayur Kol JSON',
        unitPrice: 1000,
        quantity: 2,
        weightKg: 2,
        subtotal: 2000,
      );
      const payment = PaymentModel(
        id: 'pay_1',
        orderId: 'PK-990011',
        subtotal: 2000,
        totalAmount: 2000,
      );
      const pickup = PickupModel(
        orderId: 'PK-990011',
        pickupCode: 'PK-990011',
        qrPayload: 'PK-990011',
      );
      final order = domain.OrderModel(
        id: 'PK-990011',
        orderNumber: '#PK-990011',
        buyerId: 'buyer_test',
        sellerId: 'seller_001',
        buyerName: 'Tes Buyer',
        storeName: 'Toko Sayur Ibu Ida',
        storeAddress: 'Bandar Lampung',
        items: const [item],
        payment: payment,
        pickup: pickup,
        status: domain.UnifiedOrderStatus.pendingConfirmation,
        createdAt: DateTime(2026, 3, 21, 10, 0),
      );
      final parsedOrder = domain.OrderModel.fromJson(order.toJson());
      expect(parsedOrder.id, 'PK-990011');
      expect(parsedOrder.items.single.productId, 'prod_json');
      expect(parsedOrder.payment.totalAmount, 2000);
      expect(parsedOrder.pickup.pickupCode, 'PK-990011');

      const message = ChatMessageModel(
        id: 'm_1',
        threadId: 't_1',
        senderId: 'buyer_test',
        senderRole: UserRole.buyer,
        text: 'Halo',
        timestampLabel: '10:00',
      );
      const thread = ChatThreadModel(
        id: 't_1',
        buyerId: 'buyer_test',
        sellerId: 'seller_001',
        buyerName: 'Tes Buyer',
        storeName: 'Toko Sayur Ibu Ida',
        lastMessage: 'Halo',
        lastMessageTimeLabel: '10:00',
        messages: [message],
      );
      final parsedThread = ChatThreadModel.fromJson(thread.toJson());
      expect(parsedThread.messages.single.text, 'Halo');
    });
  });

  group('Phase 1: Shared Product Source (Buyer <-> Seller)', () {
    test('Buyer and Seller read shared products from the same repository',
        () async {
      final productRepo = RepositoryRegistry.instance.productRepository;
      final sellerProducts = SellerProductManager().products;
      final buyerCatalog = DummyFeedData.products;
      final repoSellerProducts =
          await productRepo.getSellerProducts('seller_001');

      expect(sellerProducts.length, repoSellerProducts.length);
      expect(
        buyerCatalog.any((p) => p.id == 'prod_2'),
        isTrue,
      );
      expect(
        sellerProducts.any((p) => p.id == 'prod_2'),
        isTrue,
      );
    });

    test('Seller product add/edit/stock/toggle/delete immediately update Buyer catalog',
        () async {
      final sellerManager = SellerProductManager();

      // 1. Add product from Seller side
      const addedProduct = FeedProduct(
        id: 'prod_shared_new',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Kulit Singkong Segar Harian',
        category: 'Sayur & Buah',
        stock: 'Sisa 9 Kg',
        price: 700,
        priceUnit: '/Kg',
        distanceKm: 2.8,
        status: 'Tersedia',
        maxStockKg: 9,
        placeholderIcon: Icons.eco_rounded,
        placeholderColor: Color(0xFFDCFCE7),
      );
      sellerManager.addProduct(addedProduct);

      expect(
        DummyFeedData.products.any(
          (p) =>
              p.id == 'prod_shared_new' &&
              p.name == 'Kulit Singkong Segar Harian',
        ),
        isTrue,
      );

      // 2. Edit product from Seller side
      sellerManager.updateProduct(
        addedProduct.copyWith(name: 'Kulit Singkong Fermentasi Super', price: 900),
      );
      final updatedInBuyer = DummyFeedData.products
          .firstWhere((p) => p.id == 'prod_shared_new');
      expect(updatedInBuyer.name, 'Kulit Singkong Fermentasi Super');
      expect(updatedInBuyer.price, 900);

      // 3. Deactivate hides from Buyer catalog; reactivating restores visibility
      sellerManager.toggleActiveStatus('prod_shared_new');
      expect(
        DummyFeedData.products.any((p) => p.id == 'prod_shared_new'),
        isFalse,
      );
      sellerManager.toggleActiveStatus('prod_shared_new');
      expect(
        DummyFeedData.products.any((p) => p.id == 'prod_shared_new'),
        isTrue,
      );

      // 4. Setting stock to 0 marks Stok Habis and removes from active Buyer catalog
      sellerManager.updateStock('prod_shared_new', 0);
      expect(
        DummyFeedData.products.any((p) => p.id == 'prod_shared_new'),
        isFalse,
      );

      // 5. Deleting removes from repository completely
      sellerManager.deleteProduct('prod_shared_new');
      expect(
        await RepositoryRegistry.instance.productRepository
            .getProductById('prod_shared_new'),
        isNull,
      );
    });

    testWidgets('BuyerHomeScreen reactively displays new product added by Seller',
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
          home: const BuyerHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ampas Singkong Basah Baru'), findsNothing);

      SellerProductManager().addProduct(
        const FeedProduct(
          id: 'prod_live_widget',
          sellerName: 'Toko Sayur Ibu Ida',
          name: 'Ampas Singkong Basah Baru',
          category: 'Sayur & Buah',
          stock: 'Sisa 7 Kg',
          price: 600,
          priceUnit: '/Kg',
          distanceKm: 1.4,
          status: 'Tersedia',
          maxStockKg: 7,
          placeholderIcon: Icons.eco_rounded,
          placeholderColor: Color(0xFFDCFCE7),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ampas Singkong Basah Baru'), findsOneWidget);
    });
  });

  group('Phase 1: Shared Order Repository & Deduplication', () {
    test('Orders created by Buyer are immediately readable by Seller and stay synced',
        () async {
      final orderManager = OrderManager();
      final sellerTxManager = SellerTransactionManager();
      final orderRepo = RepositoryRegistry.instance.orderRepository;

      final productDomain = await RepositoryRegistry.instance.productRepository
          .getProductById('prod_2');
      expect(productDomain, isNotNull);
      final feedProduct = ProductUiMapper.toFeedProduct(productDomain!);

      final createdOrder = OrderModel(
        orderNumber: '#PK-901234',
        items: [CartItem(product: feedProduct, quantity: 3)],
        storeName: feedProduct.sellerName,
        storeAddress: feedProduct.locationAddress,
        distanceKm: feedProduct.distanceKm,
        pickupSchedule: 'Hari ini',
        pickupTime: 'Hari ini, 17:00 WIB',
        notes: 'Mohon siapkan karung bersih',
        subtotal: 1500,
        fee: 0,
        total: 1500,
        createdAt: DateTime(2026, 3, 21, 14, 0),
        orderStatus: OrderStatus.pendingConfirmation,
      );

      // Buyer places order
      orderManager.addOrder(createdOrder);

      // Seller immediately reads order from incoming orders and repository
      final sellerIncoming = sellerTxManager.incomingOrders
          .where((o) => o.id == 'PK-901234')
          .toList();
      expect(sellerIncoming.length, 1);
      expect(sellerIncoming.first.buyerName, 'Parman Pratama');
      expect(sellerIncoming.first.status,
          SellerTransactionStatus.menungguKonfirmasi);

      final domainStored = await orderRepo.getOrderById('PK-901234');
      expect(domainStored, isNotNull);
      expect(domainStored!.buyerId, 'buyer_001');
      expect(domainStored.sellerId, 'seller_001');
      expect(domainStored.items.single.productId, 'prod_2');

      // Seller confirms order -> Buyer sees status change to readyForPickup
      sellerTxManager.confirmOrder('PK-901234');
      expect(
        orderManager.getOrder('#PK-901234')?.orderStatus,
        OrderStatus.readyForPickup,
      );

      // Seller completes pickup -> Buyer sees completed status
      sellerTxManager.confirmPickup('PK-901234');
      expect(
        orderManager.getOrder('#PK-901234')?.orderStatus,
        OrderStatus.completed,
      );
    });

    test('OrderRepository prevents duplicate orders with matching IDs',
        () async {
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final beforeCount = (await orderRepo.getAllOrders()).length;

      final firstOrder = domain.OrderModel(
        id: 'PK-888777',
        orderNumber: '#PK-888777',
        buyerId: 'buyer_001',
        sellerId: 'seller_001',
        buyerName: 'Parman Pratama',
        storeName: 'Toko Sayur Ibu Ida',
        storeAddress: 'Jl. Pajajaran No. 45, Bandar Lampung',
        items: const [
          OrderItemModel(
            id: 'item_888777',
            orderId: 'PK-888777',
            productId: 'prod_2',
            productName: 'Sisa Sayuran Hijau & Kol Supermarket',
            unitPrice: 500,
            quantity: 2,
            weightKg: 2,
            subtotal: 1000,
          ),
        ],
        payment: const PaymentModel(
          id: 'pay_888777',
          orderId: 'PK-888777',
          subtotal: 1000,
          totalAmount: 1000,
        ),
        pickup: const PickupModel(
          orderId: 'PK-888777',
          pickupCode: 'PK-888777',
          qrPayload: 'PK-888777',
        ),
        status: domain.UnifiedOrderStatus.pendingConfirmation,
        createdAt: DateTime(2026, 3, 21, 12, 0),
      );

      await orderRepo.createOrder(firstOrder);
      // Submit again with '#' prefix
      await orderRepo.createOrder(
        firstOrder.copyWith(id: '#PK-888777', orderNumber: 'PK-888777'),
      );

      final all = await orderRepo.getAllOrders();
      expect(all.length, beforeCount + 1);
      expect(
        all.where((o) => domain.OrderModel.normalizeId(o.id) == 'PK-888777').length,
        1,
      );
    });

    test('Buyer cancellation updates Seller order status reactively', () {
      final orderManager = OrderManager();
      final sellerTxManager = SellerTransactionManager();

      expect(
        sellerTxManager.getOrderById('PK-240318')?.status,
        SellerTransactionStatus.menungguPengambilan,
      );

      orderManager.cancelOrder('#PK-240318');

      expect(
        sellerTxManager.getOrderById('PK-240318')?.status,
        SellerTransactionStatus.dibatalkan,
      );
    });
  });

  group('Phase 1: ChatRepository Shared Threading', () {
    test('Buyer message sent via ChatRepository is visible to Seller', () async {
      final chatRepo = RepositoryRegistry.instance.chatRepository;
      await chatRepo.sendMessage(
        threadId: 'chat_001',
        senderId: 'buyer_001',
        senderRole: UserRole.buyer,
        text: 'Saya sedang menuju toko ya Bu',
      );

      final sellerThreads = await chatRepo.getThreadsForSeller('seller_001');
      final thread = sellerThreads.firstWhere((t) => t.id == 'chat_001');
      expect(thread.lastMessage, 'Saya sedang menuju toko ya Bu');
      expect(thread.messages.last.senderId, 'buyer_001');
    });
  });
}
