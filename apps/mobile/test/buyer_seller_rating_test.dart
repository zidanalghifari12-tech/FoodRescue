import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/mock_rating_repository.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/models/order_ui_mapper.dart';
import 'package:foodrescue/features/buyer/presentation/pages/order_confirmation_page.dart';
import 'package:foodrescue/features/buyer/presentation/widgets/seller_info_section.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/history/presentation/pages/transaction_history_page.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/presentation/widgets/product_card.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/rating/data/rating_manager.dart';
import 'package:foodrescue/features/rating/presentation/widgets/rating_bottom_sheet.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_reviews_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_store_profile_page.dart';

domain.OrderModel _buildOrder({
  required String id,
  required domain.UnifiedOrderStatus status,
  String buyerId = 'buyer_001',
  String buyerName = 'Parman Pratama',
  String sellerId = 'seller_001',
  String storeName = 'Toko Sayur Ibu Ida',
  String productId = 'prod_2',
  String productName = 'Sisa Sayuran & Kol',
}) {
  return domain.OrderModel(
    id: id,
    orderNumber: domain.OrderModel.formatOrderNumber(id),
    buyerId: buyerId,
    sellerId: sellerId,
    buyerName: buyerName,
    storeName: storeName,
    storeAddress: 'Pasar Tugu, Bandar Lampung',
    distanceKm: 2.0,
    items: [
      OrderItemModel(
        id: 'item_$id',
        orderId: id,
        productId: productId,
        productName: productName,
        unitPrice: 1000,
        quantity: 2,
        weightKg: 2,
        subtotal: 2000,
      ),
    ],
    payment: PaymentModel(
      id: 'pay_$id',
      orderId: id,
      subtotal: 2000,
      totalAmount: 2000,
      status: status == domain.UnifiedOrderStatus.completed
          ? PaymentStatus.paid
          : PaymentStatus.pending,
    ),
    pickup: PickupModel(
      orderId: id,
      pickupCode: id,
      qrPayload: '{"orderId":"$id"}',
      status: status == domain.UnifiedOrderStatus.completed
          ? PickupStatus.pickedUp
          : (status == domain.UnifiedOrderStatus.readyForPickup
              ? PickupStatus.readyForPickup
              : PickupStatus.scheduled),
    ),
    status: status,
    createdAt: DateTime(2026, 11, 27, 10, 0),
  );
}

void main() {
  Future<void> resetAllCleanForTest({
    String buyerEmail = 'parmanpratama01@gmail.com',
  }) async {
    RepositoryRegistry.instance.restoreDefaultMockRuntime();
    await RepositoryRegistry.instance.resetAll();
    CartManager().restoreDefaultSeedRuntime();
    AuthManager().resetToDefault();
    UserProfileManager().resetToDefault();
    SellerProfileManager().resetToDefault();
    ChatManager().reset();

    await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
      identifier: buyerEmail,
      password: 'password123',
    );
    final user = RepositoryRegistry.instance.authRepository.getCurrentUserSync();
    if (user != null) {
      if (user.role == domain.UserRole.seller) {
        SellerProfileManager().syncFromDomainUser(user);
      } else {
        UserProfileManager().syncFromDomainUser(user);
      }
    }
  }

  group('Domain & Repository & Manager Rating Rules (Rules 1–10)', () {
    test('RatingModel supports JSON serialization and deserialization cleanly', () {
      final now = DateTime(2026, 11, 27, 14, 30);
      final model = RatingModel(
        id: 'rat_1',
        orderId: '#PK-880011',
        productId: 'prod_2',
        sellerId: 'seller_001',
        buyerId: 'buyer_001',
        buyerName: 'Parman Pratama',
        productName: 'Sisa Sayuran & Kol',
        storeName: 'Toko Sayur Ibu Ida',
        rating: 5,
        review: 'Pakan segar dan bersih',
        createdAt: now,
      );

      final roundTrip = RatingModel.fromJson(model.toJson());
      expect(roundTrip.id, 'rat_1');
      expect(roundTrip.orderId, 'PK-880011');
      expect(roundTrip.sellerId, 'seller_001');
      expect(roundTrip.buyerId, 'buyer_001');
      expect(roundTrip.rating, 5);
      expect(roundTrip.review, 'Pakan segar dan bersih');
      expect(roundTrip.createdAt, now);
    });

    test(
      '1 & 8 & 10. Completed order allows rating (with optional empty review) and persists via repository',
      () async {
        await resetAllCleanForTest();
        final orderRepo = RepositoryRegistry.instance.orderRepository;
        final ratingRepo = RepositoryRegistry.instance.ratingRepository;

        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-RAT-COMP-1',
            status: domain.UnifiedOrderStatus.completed,
          ),
        );

        expect(RatingManager().canRateOrder('PK-RAT-COMP-1'), isTrue);

        // Submit rating with whitespace-only optional review (should be accepted & normalized to null)
        final res = await RatingManager().submitOrderRating(
          orderId: '#PK-RAT-COMP-1',
          rating: 4,
          review: '   ',
        );

        expect(res.success, isTrue);
        expect(res.rating, isNotNull);
        expect(res.rating!.rating, 4);
        expect(res.rating!.review, isNull);
        expect(res.rating!.hasReview, isFalse);

        final fetched =
            await ratingRepo.getRatingByOrderId('PK-RAT-COMP-1');
        expect(fetched, isNotNull);
        expect(fetched!.rating, 4);
        expect(RatingManager().hasRatingForOrder('PK-RAT-COMP-1'), isTrue);

        final summary = await ratingRepo.getSellerSummary('seller_001');
        expect(summary.reviewCount, 1);
        expect(summary.averageRating, 4.0);
      },
    );

    test(
      '2, 3, 4. Pending, processing, and readyForPickup orders cannot be rated at Manager & Repository level',
      () async {
        await resetAllCleanForTest();
        final orderRepo = RepositoryRegistry.instance.orderRepository;
        final ratingRepo = RepositoryRegistry.instance.ratingRepository;

        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-PEND-1',
            status: domain.UnifiedOrderStatus.pendingConfirmation,
          ),
        );
        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-PROC-1',
            status: domain.UnifiedOrderStatus.processing,
          ),
        );
        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-READY-1',
            status: domain.UnifiedOrderStatus.readyForPickup,
          ),
        );

        for (final id in ['PK-PEND-1', 'PK-PROC-1', 'PK-READY-1']) {
          expect(RatingManager().canRateOrder(id), isFalse);
          final res = await RatingManager().submitOrderRating(
            orderId: id,
            rating: 5,
            review: 'Mencoba rating dini',
          );
          expect(res.success, isFalse);

          await expectLater(
            ratingRepo.submitRating(
              RatingModel(
                id: '',
                orderId: id,
                productId: 'prod_2',
                sellerId: 'seller_001',
                buyerId: 'buyer_001',
                rating: 5,
                createdAt: DateTime.now(),
              ),
            ),
            throwsStateError,
          );
        }
      },
    );

    test('5. Duplicate rating for the same transaction is blocked', () async {
      await resetAllCleanForTest();
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final ratingRepo = RepositoryRegistry.instance.ratingRepository;

      await orderRepo.createOrder(
        _buildOrder(
          id: 'PK-DUP-1',
          status: domain.UnifiedOrderStatus.completed,
        ),
      );

      final first = await RatingManager().submitOrderRating(
        orderId: 'PK-DUP-1',
        rating: 5,
        review: 'Bagus',
      );
      expect(first.success, isTrue);
      expect(RatingManager().canRateOrder('PK-DUP-1'), isFalse);

      final second = await RatingManager().submitOrderRating(
        orderId: 'PK-DUP-1',
        rating: 1,
        review: 'Spaming rating',
      );
      expect(second.success, isFalse);

      await expectLater(
        ratingRepo.submitRating(
          RatingModel(
            id: '',
            orderId: 'PK-DUP-1',
            productId: 'prod_2',
            sellerId: 'seller_001',
            buyerId: 'buyer_001',
            rating: 2,
            createdAt: DateTime.now(),
          ),
        ),
        throwsStateError,
      );
    });

    test('6. Buyer cannot submit rating for another Buyer transaction', () async {
      await resetAllCleanForTest();
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final ratingRepo = RepositoryRegistry.instance.ratingRepository;

      // Order owned by buyer_001
      await orderRepo.createOrder(
        _buildOrder(
          id: 'PK-OWN-1',
          buyerId: 'buyer_001',
          buyerName: 'Parman Pratama',
          status: domain.UnifiedOrderStatus.completed,
        ),
      );

      // Switch active Buyer to buyer_003 (Nadia Putri)
      await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
        identifier: 'nadia.putri@gmail.com',
        password: 'password123',
      );

      expect(RatingManager().canRateOrder('PK-OWN-1'), isFalse);
      final res = await RatingManager().submitOrderRating(
        orderId: 'PK-OWN-1',
        rating: 5,
      );
      expect(res.success, isFalse);

      await expectLater(
        ratingRepo.submitRating(
          RatingModel(
            id: '',
            orderId: 'PK-OWN-1',
            productId: 'prod_2',
            sellerId: 'seller_001',
            buyerId: 'buyer_003',
            rating: 5,
            createdAt: DateTime.now(),
          ),
        ),
        throwsStateError,
      );
    });

    test('7. Rating strictly enforces 1 to 5 stars on Manager and Repository', () async {
      await resetAllCleanForTest();
      final orderRepo = RepositoryRegistry.instance.orderRepository;
      final ratingRepo = RepositoryRegistry.instance.ratingRepository;

      await orderRepo.createOrder(
        _buildOrder(
          id: 'PK-RANGE-1',
          status: domain.UnifiedOrderStatus.completed,
        ),
      );

      for (final invalid in [0, -2, 6, 10]) {
        final res = await RatingManager().submitOrderRating(
          orderId: 'PK-RANGE-1',
          rating: invalid,
        );
        expect(res.success, isFalse);

        await expectLater(
          ratingRepo.submitRating(
            RatingModel(
              id: '',
              orderId: 'PK-RANGE-1',
              productId: 'prod_2',
              sellerId: 'seller_001',
              buyerId: 'buyer_001',
              rating: invalid,
              createdAt: DateTime.now(),
            ),
          ),
          throwsRangeError,
        );
      }
    });

    test('9. Seller only sees ratings belonging to their own store', () async {
      await resetAllCleanForTest();
      final orderRepo = RepositoryRegistry.instance.orderRepository;

      await orderRepo.createOrder(
        _buildOrder(
          id: 'PK-S1-1',
          sellerId: 'seller_001',
          storeName: 'Toko Sayur Ibu Ida',
          status: domain.UnifiedOrderStatus.completed,
        ),
      );
      await orderRepo.createOrder(
        _buildOrder(
          id: 'PK-S8-1',
          sellerId: 'seller_008',
          storeName: 'Toko Sayur Pak Martini',
          status: domain.UnifiedOrderStatus.completed,
        ),
      );

      await RatingManager().submitOrderRating(
        orderId: 'PK-S1-1',
        rating: 5,
        review: 'Mantap Ibu Ida',
      );
      await RatingManager().submitOrderRating(
        orderId: 'PK-S8-1',
        rating: 3,
        review: 'Cukup baik Pak Martini',
      );

      // Login as seller_001
      await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
        identifier: 'tokosayur.ida@gmail.com',
        password: 'password123',
      );
      expect(RatingManager().activeSellerReviews, hasLength(1));
      expect(RatingManager().activeSellerReviews.first.sellerId, 'seller_001');
      expect(RatingManager().activeSellerReviews.first.review, 'Mantap Ibu Ida');
      expect(RatingManager().activeSellerSummary.averageRating, 5.0);

      // Switch to seller_008
      await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
        identifier: 'tokomartini@gmail.com',
        password: 'password123',
      );
      expect(RatingManager().activeSellerReviews, hasLength(1));
      expect(RatingManager().activeSellerReviews.first.sellerId, 'seller_008');
      expect(
        RatingManager().activeSellerReviews.first.review,
        'Cukup baik Pak Martini',
      );
      expect(RatingManager().activeSellerSummary.averageRating, 3.0);

      // Standalone MockRatingRepository keeps clean empty default state
      final standalone = MockRatingRepository();
      expect(standalone.getAllRatingsSync(), isEmpty);
      expect(standalone.getSellerSummarySync('seller_001').hasReviews, isFalse);
    });
  });

  group('Buyer & Seller Rating UI Integration Tests', () {
    testWidgets(
      'Buyer TransactionHistoryPage & OrderConfirmationPage show Beri Rating -> validate stars -> Lihat Rating',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetAllCleanForTest();
        final orderRepo = RepositoryRegistry.instance.orderRepository;

        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-UI-COMP',
            status: domain.UnifiedOrderStatus.completed,
            productName: 'Sayur Kol Segar UI',
          ),
        );
        await orderRepo.createOrder(
          _buildOrder(
            id: 'PK-UI-PROC',
            status: domain.UnifiedOrderStatus.processing,
            productName: 'Order Belum Selesai UI',
          ),
        );

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetAllCleanForTest();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TransactionHistoryPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Completed order PK-UI-COMP shows "Beri Rating"; processing PK-UI-PROC does NOT
        expect(find.byKey(const Key('rate_order_PK-UI-COMP')), findsOneWidget);
        expect(find.byKey(const Key('rate_order_PK-UI-PROC')), findsNothing);
        expect(find.byKey(const Key('view_rating_PK-UI-COMP')), findsNothing);

        // Open RatingBottomSheet
        await tester.tap(find.byKey(const Key('rate_order_PK-UI-COMP')));
        await tester.pumpAndSettle();
        expect(find.byType(RatingBottomSheet), findsOneWidget);
        expect(find.text('Beri Rating Penjual'), findsOneWidget);
        expect(find.text('Toko Sayur Ibu Ida'), findsWidgets);
        expect(find.text('Nanti Saja'), findsOneWidget);

        // Submitting without selecting stars triggers inline validation
        await tester.tap(find.byKey(const Key('submit_rating_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Pilih rating 1–5 bintang terlebih dahulu.'),
          findsOneWidget,
        );

        // Pick 5 stars + write optional review + submit
        await tester.tap(find.byKey(const Key('rating_star_5')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('rating_review_field')),
          'Sayuran segar dan penjual ramah!',
        );
        await tester.tap(find.byKey(const Key('submit_rating_button')));
        await tester.pumpAndSettle();

        expect(find.byType(RatingBottomSheet), findsNothing);
        expect(
          find.text('Terima kasih! Rating Anda berhasil dikirim.'),
          findsOneWidget,
        );

        // Button transitions to "Lihat Rating" for PK-UI-COMP, never allows re-rating
        expect(find.byKey(const Key('rate_order_PK-UI-COMP')), findsNothing);
        expect(find.byKey(const Key('view_rating_PK-UI-COMP')), findsOneWidget);

        // Tapping Lihat Rating displays read-only review
        await tester.tap(find.byKey(const Key('view_rating_PK-UI-COMP')));
        await tester.pumpAndSettle();
        expect(find.text('Rating & Ulasan Anda'), findsOneWidget);
        expect(find.text('Sayuran segar dan penjual ramah!'), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Tutup'));
        await tester.pumpAndSettle();

        // Verify OrderConfirmationPage for the same completed order also reflects "Lihat Rating"
        final domainOrder = orderRepo.getOrderByIdSync('PK-UI-COMP')!;
        final uiOrder = OrderUiMapper.toBuyerOrder(
          domainOrder,
          productRepository: RepositoryRegistry.instance.productRepository,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OrderConfirmationPage(order: uiOrder),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lihat Rating (5.0 ★)'), findsOneWidget);
      },
    );

    testWidgets(
      'Seller sees empty state initially, sees own reviews, and never sees another Seller reviews or fake 5.0',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetAllCleanForTest();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetAllCleanForTest();
        });

        // Login as Seller 1 before any reviews exist
        await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
          identifier: 'tokosayur.ida@gmail.com',
          password: 'password123',
        );
        SellerProfileManager().syncFromDomainUser(
          RepositoryRegistry.instance.authRepository.getActiveSellerSync(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SellerReviewsPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Belum ada ulasan dari pembeli.'), findsWidgets);
        expect(find.textContaining('5.0'), findsNothing);

        // Submit rating for Seller 1 from Buyer account
        await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
          identifier: 'parmanpratama01@gmail.com',
          password: 'password123',
        );
        await RepositoryRegistry.instance.orderRepository.createOrder(
          _buildOrder(
            id: 'PK-REV-SELLER1',
            sellerId: 'seller_001',
            storeName: 'Toko Sayur Ibu Ida',
            status: domain.UnifiedOrderStatus.completed,
          ),
        );
        await RatingManager().submitOrderRating(
          orderId: 'PK-REV-SELLER1',
          rating: 4,
          review: 'Stok sesuai deskripsi.',
        );

        // Login again as Seller 1 -> sees review on Toko Saya & SellerReviewsPage
        await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
          identifier: 'tokosayur.ida@gmail.com',
          password: 'password123',
        );
        SellerProfileManager().syncFromDomainUser(
          RepositoryRegistry.instance.authRepository.getActiveSellerSync(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SellerStoreProfilePage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ulasan Pembeli'), findsOneWidget);
        expect(find.text('4.0 (1 ulasan)'), findsOneWidget);
        expect(find.text('Stok sesuai deskripsi.'), findsOneWidget);

        // Navigate via "Lihat Semua" -> SellerReviewsPage
        await tester.ensureVisible(find.text('Lihat Semua'));
        await tester.tap(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        expect(find.byType(SellerReviewsPage), findsOneWidget);
        expect(find.text('Stok sesuai deskripsi.'), findsOneWidget);

        // Switch to Seller 8 -> MUST NOT see Seller 1 review!
        await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
          identifier: 'tokomartini@gmail.com',
          password: 'password123',
        );
        SellerProfileManager().syncFromDomainUser(
          RepositoryRegistry.instance.authRepository.getActiveSellerSync(),
        );
        await tester.pumpAndSettle();
        expect(find.text('Stok sesuai deskripsi.'), findsNothing);
        expect(find.text('Belum ada ulasan dari pembeli.'), findsWidgets);
      },
    );

    testWidgets(
      'SellerInfoSection & ProductCard show real rating only when reviews exist (no fake 5.0) and zero overflow at 360dp',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        await resetAllCleanForTest();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetAllCleanForTest();
        });

        const product = FeedProduct(
          id: 'prod_2',
          sellerId: 'seller_001',
          sellerName: 'Toko Sayur Ibu Ida',
          name: 'Sisa Sayuran & Kol',
          category: 'Sayur & Buah',
          stock: '3 Kg',
          price: 1000,
          distanceKm: 2.0,
          status: 'Tersedia',
          maxStockKg: 3,
          placeholderIcon: Icons.eco_rounded,
          placeholderColor: Color(0xFFDCFCE7),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Column(
                children: [
                  const SellerInfoSection(product: product),
                  SizedBox(
                    width: 160,
                    height: 274,
                    child: ProductCard(product: product),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Zero reviews -> NO rating text or default 5.0 shown
        expect(tester.takeException(), isNull);
        expect(find.textContaining('ulasan'), findsNothing);
        expect(find.textContaining('5.0'), findsNothing);

        // Submit completed order rating
        await RepositoryRegistry.instance.orderRepository.createOrder(
          _buildOrder(
            id: 'PK-CARD-RAT-1',
            sellerId: 'seller_001',
            status: domain.UnifiedOrderStatus.completed,
          ),
        );
        await RatingManager().submitOrderRating(
          orderId: 'PK-CARD-RAT-1',
          rating: 5,
        );
        await tester.pumpAndSettle();

        // Now real rating appears cleanly without overflow
        expect(tester.takeException(), isNull);
        expect(find.text('5.0 (1 ulasan)'), findsOneWidget);
        expect(find.text('5.0'), findsOneWidget);
      },
    );
  });
}
