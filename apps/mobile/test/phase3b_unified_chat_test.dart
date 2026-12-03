import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/presentation/pages/product_detail_page.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/chat/presentation/pages/chat_list_page.dart';
import 'package:foodrescue/features/chat/presentation/pages/store_chat_page.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_detail_page.dart';
import 'package:foodrescue/features/seller/presentation/widgets/seller_transaction_card.dart';

void main() {
  setUp(() async {
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    CartManager().clearCart();
    OrderManager().resetToDefault();
    SellerProductManager().resetToDefault();
    SellerProfileManager().resetToDefault();
    SellerTransactionManager().reset();
    ChatManager().reset();
    SellerChatManager().reset();
  });

  group('Phase 3B: Unified ChatRepository Threading, Unread & Isolation', () {
    test(
        '1-6 & 8-10. Shared Buyer-Seller thread exchanges messages, updates unread counts, markAsRead, and lastMessage',
        () async {
      final chatRepo = RepositoryRegistry.instance.chatRepository;
      final buyerChatManager = ChatManager();
      final sellerChatManager = SellerChatManager();

      // 1 & 2. Creating/resolving thread from ProductDetail context does not duplicate
      final t1 = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_s1',
      );
      final t2 = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_s1',
      );
      expect(t1.id, t2.id);

      // No artificial unread / totalCount on SellerChatManager
      expect(
        sellerChatManager.totalCount,
        chatRepo.getThreadsForSellerSync('seller_001').length,
      );
      final sellerInitialUnread = sellerChatManager.unreadCount;

      // 3 & 4 & 8 & 10. Buyer sends message -> Seller sees message, unread increments, lastMessage updates
      await buyerChatManager.sendMessage(
        threadId: t1.id,
        text: 'Halo Bu, apakah sayur kol 8kg masih segar sore ini?',
      );

      final sellerThread = sellerChatManager.getConversationById(t1.id);
      expect(sellerThread, isNotNull);
      expect(
        sellerThread!.lastMessage,
        'Halo Bu, apakah sayur kol 8kg masih segar sore ini?',
      );
      expect(sellerThread.messages.length, 1);
      expect(sellerThread.messages.last.isSeller, isFalse);
      expect(sellerThread.unreadCount, 1);
      expect(sellerChatManager.unreadCount, sellerInitialUnread + 1);
      expect(buyerChatManager.getThreadById(t1.id)!.unreadCountFor(UserRole.buyer), 0);

      // Empty whitespace message must be ignored
      await buyerChatManager.sendMessage(threadId: t1.id, text: '   ');
      expect(sellerChatManager.getConversationById(t1.id)!.messages.length, 1);

      // 9. Seller marks thread as read -> Seller unread count decreases back to initial
      sellerChatManager.markAsRead(t1.id);
      expect(sellerChatManager.getConversationById(t1.id)!.unreadCount, 0);
      expect(sellerChatManager.unreadCount, sellerInitialUnread);

      // 5 & 6 & 8 & 10. Seller replies -> Buyer sees reply & Buyer unread count increases by 1
      final buyerInitialUnread = buyerChatManager.totalUnreadCount;
      await sellerChatManager.sendMessage(
        t1.id,
        'Masih segar pak, siap diambil jam 17.00.',
      );

      final buyerThread = buyerChatManager.getThreadById(t1.id)!;
      expect(buyerThread.messages.length, 2);
      expect(buyerThread.messages[0].senderRole, UserRole.buyer);
      expect(buyerThread.messages[1].senderRole, UserRole.seller);
      expect(
        buyerThread.lastMessage,
        'Masih segar pak, siap diambil jam 17.00.',
      );
      expect(buyerThread.unreadCountFor(UserRole.buyer), 1);
      expect(buyerChatManager.totalUnreadCount, buyerInitialUnread + 1);
      expect(sellerChatManager.getConversationById(t1.id)!.unreadCount, 0);

      // Buyer marks read -> Buyer unread resets to 0
      buyerChatManager.markAsRead(t1.id);
      expect(
        buyerChatManager.getThreadById(t1.id)!.unreadCountFor(UserRole.buyer),
        0,
      );
      expect(buyerChatManager.totalUnreadCount, buyerInitialUnread);
    });

    test(
        '11-13. Threads stay strictly isolated per product, per order, and per authorized participant',
        () async {
      final chatRepo = RepositoryRegistry.instance.chatRepository;
      final buyerChatManager = ChatManager();

      // 11. Different products -> distinct threads, zero message leakage
      final prod1Thread = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_s1',
      );
      final prod2Thread = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_s2',
      );
      expect(prod1Thread.id, isNot(prod2Thread.id));

      await buyerChatManager.sendMessage(
        threadId: prod1Thread.id,
        text: 'Tanya Sayuran Hijau & Kol',
      );
      await buyerChatManager.sendMessage(
        threadId: prod2Thread.id,
        text: 'Tanya Wortel & Tomat',
      );

      expect(
        chatRepo.getThreadByIdSync(prod1Thread.id)!.messages.map((m) => m.text),
        ['Tanya Sayuran Hijau & Kol'],
      );
      expect(
        chatRepo.getThreadByIdSync(prod2Thread.id)!.messages.map((m) => m.text),
        ['Tanya Wortel & Tomat'],
      );

      // 12. Different orders -> distinct threads, zero message leakage
      final orderAThread = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_2',
        relatedOrderId: 'PK-990001',
      );
      final orderBThread = buyerChatManager.resolveOrCreateThread(
        sellerId: 'seller_001',
        storeName: 'Toko Sayur Ibu Ida',
        relatedProductId: 'prod_2',
        relatedOrderId: 'PK-990002',
      );
      expect(orderAThread.id, isNot(orderBThread.id));
      expect(orderAThread.id, isNot('chat_001'));

      await buyerChatManager.sendMessage(
        threadId: orderAThread.id,
        text: 'Pesan untuk order 1',
      );
      await buyerChatManager.sendMessage(
        threadId: orderBThread.id,
        text: 'Pesan untuk order 2',
      );

      expect(
        chatRepo.getThreadByIdSync(orderAThread.id)!.messages.single.text,
        'Pesan untuk order 1',
      );
      expect(
        chatRepo.getThreadByIdSync(orderBThread.id)!.messages.single.text,
        'Pesan untuk order 2',
      );

      // 13. Participant authorization: unrelated buyer/seller cannot read or send into chat_001
      expect(
        chatRepo.getThreadByIdSync('chat_001', requesterId: 'buyer_002'),
        isNull,
      );
      expect(
        chatRepo.getThreadByIdSync('chat_001', requesterId: 'seller_002'),
        isNull,
      );
      expect(
        chatRepo.getThreadByIdSync('chat_001', requesterId: 'buyer_001'),
        isNotNull,
      );
      expect(
        chatRepo.getThreadByIdSync('chat_001', requesterId: 'seller_001'),
        isNotNull,
      );

      expect(
        () => chatRepo.sendMessage(
          threadId: 'chat_001',
          senderId: 'buyer_002',
          senderRole: UserRole.buyer,
          text: 'Mencoba akses tanpa izin',
        ),
        throwsStateError,
      );
      expect(
        () => chatRepo.sendMessage(
          threadId: 'chat_001',
          senderId: 'seller_002',
          senderRole: UserRole.seller,
          text: 'Mencoba balas tanpa izin',
        ),
        throwsStateError,
      );
    });
  });

  group('Phase 3B: Buyer & Seller Chat Widget Integration', () {
    testWidgets(
        '7 & 14. ProductDetailPage Chat Toko opens StoreChatPage with relatedProductId, persists messages after close & reopen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final prod3 = await RepositoryRegistry.instance.productRepository
          .getProductById('prod_3');
      expect(prod3, isNotNull);
      final feedProduct = ProductUiMapper.toFeedProduct(prod3!);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProductDetailPage(product: feedProduct),
        ),
      );
      await tester.pumpAndSettle();

      // Open Chat Toko bottom sheet & tap Mulai Percakapan
      await tester.tap(find.text('Chat Toko'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai Percakapan'));
      await tester.pumpAndSettle();

      // StoreChatPage opens for Dago Bakery & Pastry with empty state & product context
      expect(find.byType(StoreChatPage), findsOneWidget);
      expect(find.text('Dago Bakery & Pastry'), findsOneWidget);
      expect(find.text('Roti Gandum & Kulit Bakery Afkir'), findsOneWidget);
      expect(
        find.text('Belum ada pesan dengan Dago Bakery & Pastry'),
        findsOneWidget,
      );

      // Send message
      await tester.enterText(
        find.widgetWithText(TextField, 'Tulis pesan...'),
        'Halo Pak Dago, roti afkir masih 2 kantong?',
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Halo Pak Dago, roti afkir masih 2 kantong?'),
        findsOneWidget,
      );

      // Close StoreChatPage back to ProductDetailPage
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(StoreChatPage), findsNothing);
      expect(find.byType(ProductDetailPage), findsOneWidget);

      // Reopen via ChatListPage -> same thread & persisted message remain
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dago Bakery & Pastry'), findsOneWidget);
      expect(
        find.text('Halo Pak Dago, roti afkir masih 2 kantong?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Dago Bakery & Pastry'));
      await tester.pumpAndSettle();

      expect(find.byType(StoreChatPage), findsOneWidget);
      expect(
        find.text('Halo Pak Dago, roti afkir masih 2 kantong?'),
        findsOneWidget,
      );
    });

    testWidgets(
        '15. SellerTransactionCard Chat Pembeli opens SellerChatDetailPage (not StoreChatPage) and Seller reply syncs to Buyer',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tx = SellerTransactionManager().getOrderById('PK-240318')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SellerTransactionCard(transaction: tx),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chat Pembeli'));
      await tester.pumpAndSettle();

      // Must open SellerChatDetailPage, NOT StoreChatPage
      expect(find.byType(SellerChatDetailPage), findsOneWidget);
      expect(find.byType(StoreChatPage), findsNothing);
      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Pesanan #PK-240318 Siap Diambil'), findsOneWidget);
      expect(
        find.text('Halo Bu, sisa sayuran kol untuk pesanan #PK-240318 ready?'),
        findsOneWidget,
      );

      // Seller sends reply
      await tester.enterText(
        find.widgetWithText(TextField, 'Tulis pesan...'),
        'Silakan langsung ambil ke toko ya Pak Parman.',
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();

      expect(
        find.text('Silakan langsung ambil ke toko ya Pak Parman.'),
        findsOneWidget,
      );

      // Buyer opens same order thread in StoreChatPage and sees Seller reply
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StoreChatPage(
            storeName: 'Toko Sayur Ibu Ida',
            order: OrderManager().getOrder('PK-240318'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Silakan langsung ambil ke toko ya Pak Parman.'),
        findsOneWidget,
      );
    });
  });
}
