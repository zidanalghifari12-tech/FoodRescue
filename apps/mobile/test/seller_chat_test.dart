import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_detail_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_list_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

void main() {
  setUp(() async {
    await RepositoryRegistry.instance.resetAll();
    AuthManager().resetToDefault();
    SellerChatManager().reset();
    SellerProfileManager().resetToDefault();
  });

  group('Seller Chat Feature Widget Tests', () {
    testWidgets('Daftar Chat renders header, search bar, filters, and chat items',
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
          home: const SellerChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('AREA PAKAN'), findsOneWidget);
      expect(find.text('Bandar Lampung'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Search bar
      expect(find.text('Cari chat atau nama pembeli...'), findsOneWidget);

      // Filter chips with real repository-derived counts (3 total, 2 unread, 3 active orders)
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Belum Dibaca'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Pesanan Baru'), findsOneWidget);
      expect(find.text('3'), findsNWidgets(2)); // Semua=3 & Pesanan Baru=3

      // Conversations from unified ChatRepository for seller_001
      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      // Context chips & previews
      expect(
        find.text('#PK-240318 • Sisa Sayuran Hijau & Kol Supermarket • 2Kg'),
        findsOneWidget,
      );
      expect(
        find.text('Baik pak, sisa kol sudah disiapkan di depan ya'),
        findsOneWidget,
      );
      expect(find.text('14:30'), findsOneWidget);
      expect(
        find.text('Saya ambil daun singkong jam 16.30 WIB ya Bu'),
        findsOneWidget,
      );
      expect(find.text('10:15'), findsOneWidget);

      // Unread badges (Rina chat_003 = 1, Budi chat_004 = 1)
      expect(find.text('1'), findsNWidgets(2));
    });

    testWidgets('Filter chips switch and filter conversations properly',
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
          home: const SellerChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap "Belum Dibaca"
      await tester.tap(find.text('Belum Dibaca'));
      await tester.pumpAndSettle();

      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Parman Pratama'), findsNothing);

      // Tap "Pesanan Baru"
      await tester.tap(find.text('Pesanan Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      // Tap "Semua"
      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();

      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
    });

    testWidgets('Search query filters conversation list dynamically',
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
          home: const SellerChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Rina');
      await tester.pumpAndSettle();

      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsNothing);
      expect(find.text('Parman Pratama'), findsNothing);

      // Clear search
      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();

      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
    });

    testWidgets('Tapping conversation marks it as read and opens Detail Chat',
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
          home: const SellerChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Rina Wulandari (chat_003) has unreadCount = 1 initially for Seller
      expect(
          SellerChatManager().getConversationById('chat_003')?.unreadCount,
          1);

      // Tap Rina Wulandari
      await tester.tap(find.text('Rina Wulandari'));
      await tester.pumpAndSettle();

      // Verified SellerChatDetailPage opens & unreadCount becomes 0
      expect(find.byType(SellerChatDetailPage), findsOneWidget);
      expect(
          SellerChatManager().getConversationById('chat_003')?.unreadCount,
          0);

      // Pop back
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(SellerChatDetailPage), findsNothing);
      expect(find.byType(SellerChatListPage), findsOneWidget);

      // Real unread badge count reduced to 1 (Budi Santoso left, filter chip + row badge = 2 widgets with '1')
      expect(SellerChatManager().unreadCount, 1);
    });

    testWidgets('Detail Chat renders header, product card, messages, order card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final conv = SellerChatManager().getConversationById('chat_001')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerChatDetailPage(conversation: conv),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Parman Pratama'), findsOneWidget);
      expect(find.text('Online • Merespon Cepat'), findsOneWidget);

      // Pinned product card
      expect(find.text('TENTANG PRODUK'), findsOneWidget);
      expect(
          find.text('Sisa Sayuran Hijau & Kol Supermarket'), findsOneWidget);
      expect(find.text('Rp500 / Kg'), findsOneWidget);
      expect(find.text('Kelola >'), findsOneWidget);

      // Date badge
      expect(find.text('Hari ini'), findsOneWidget);

      // Order card in timeline
      expect(find.text('Pesanan #PK-240318 Siap Diambil'), findsOneWidget);
      expect(find.text('2Kg Sisa Sayuran & Kol'), findsOneWidget);

      // Messages from ChatRepository
      expect(
          find.text(
              'Halo Bu, sisa sayuran kol untuk pesanan #PK-240318 ready?'),
          findsOneWidget);
      expect(
          find.text('Baik pak, sisa kol sudah disiapkan di depan ya'),
          findsOneWidget);

      // Quick replies
      expect(find.text('Balasan Cepat (Ketuk untuk kirim):'), findsOneWidget);
      expect(find.text('Stok masih tersedia kak'), findsOneWidget);
      expect(find.text('Lokasi toko sesuai Google Maps'), findsOneWidget);

      // Input bar
      expect(find.text('Tulis pesan...'), findsOneWidget);
      expect(find.byTooltip('Ambil Foto'), findsOneWidget);
      expect(find.byTooltip('Kirim'), findsOneWidget);
    });

    testWidgets('Quick reply chip sends message and updates chat timeline',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final conv = SellerChatManager().getConversationById('chat_001')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerChatDetailPage(conversation: conv),
        ),
      );
      await tester.pumpAndSettle();

      // Tap quick reply "Stok masih tersedia kak"
      await tester.tap(find.text('Stok masih tersedia kak'));
      await tester.pumpAndSettle();

      // Verify the new bubble appears in chat
      expect(find.text('Stok masih tersedia kak'), findsWidgets);

      // Verify manager holds updated last message
      expect(
          SellerChatManager().getConversationById('chat_001')?.lastMessage,
          'Stok masih tersedia kak');
    });

    testWidgets('Manual message input sends message correctly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final conv = SellerChatManager().getConversationById('chat_001')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerChatDetailPage(conversation: conv),
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.widgetWithText(TextField, 'Tulis pesan...');
      await tester.enterText(
          inputFinder, 'Pesanan sedang disiapkan, silakan mampir');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();

      expect(find.text('Pesanan sedang disiapkan, silakan mampir'),
          findsWidgets);
      expect(
          SellerChatManager().getConversationById('chat_001')?.lastMessage,
          'Pesanan sedang disiapkan, silakan mampir');
    });

    testWidgets(
        'In SellerMainScreen, tapping avatar on Chat navigates to Toko Saya',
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
          home: const SellerMainScreen(initialTabIndex: 1), // Starts on Chat tab
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SellerChatListPage), findsOneWidget);

      // Find avatar in top header and tap
      final avatarFinder = find.descendant(
        of: find.byType(SellerChatListPage),
        matching: find.byType(CircleAvatar).first,
      );
      await tester.tap(avatarFinder);
      await tester.pumpAndSettle();

      // Navigated to Toko Saya tab
      expect(find.text('Toko Sayur Ibu Ida'), findsOneWidget);
      expect(find.text('Edit Profil & Informasi Toko'), findsOneWidget);
    });

    testWidgets(
        'In SellerChatListPage, tapping bell icon opens SellerIncomingOrderPage',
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
          home: const SellerChatListPage(),
        ),
      );
      await tester.pumpAndSettle();

      final bellFinder = find.byTooltip('Pesanan Masuk');
      expect(bellFinder, findsOneWidget);
      await tester.tap(bellFinder);
      await tester.pumpAndSettle();

      expect(find.byType(SellerIncomingOrderPage), findsOneWidget);
      expect(find.text('Pesanan Masuk'), findsOneWidget);
    });
  });
}
