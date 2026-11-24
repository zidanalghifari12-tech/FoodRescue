import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_detail_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_list_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

void main() {
  setUp(() {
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

      // Filter chips with counts
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Belum Dibaca'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Pesanan Baru'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Conversations
      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsOneWidget);
      expect(find.text('Siti Sarah'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);

      // Tag chips and previews
      expect(find.text('Sayuran Hijau & Kol • 3Kg'), findsOneWidget);
      expect(find.text('Siap Bu, Saya sudah pesan 1Kg. ....'), findsOneWidget);
      expect(find.text('09:22'), findsOneWidget);
      expect(find.text('Terima kasih infonya Bu.'), findsOneWidget);
      expect(find.text('Kemarin'), findsOneWidget);
      expect(find.text('Terimakasih'), findsOneWidget);
      expect(find.text('Senin'), findsOneWidget);
      expect(find.text('Baik, pesanan sudah diterima.'), findsOneWidget);
      expect(find.text('12 Mar'), findsOneWidget);

      // Unread badges
      expect(find.text('1'), findsNWidgets(2)); // Herman & Juned have badge 1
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

      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsOneWidget);
      expect(find.text('Siti Sarah'), findsNothing);
      expect(find.text('Rina Wulandari'), findsNothing);

      // Tap "Pesanan Baru"
      await tester.tap(find.text('Pesanan Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsOneWidget);
      expect(find.text('Siti Sarah'), findsNothing);

      // Tap "Semua"
      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();

      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsOneWidget);
      expect(find.text('Siti Sarah'), findsOneWidget);
      expect(find.text('Rina Wulandari'), findsOneWidget);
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
      await tester.enterText(searchField, 'Herman');
      await tester.pumpAndSettle();

      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsNothing);
      expect(find.text('Siti Sarah'), findsNothing);

      // Clear search
      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();

      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Juned Pratama'), findsOneWidget);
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

      // Herman Wijaya has unreadCount = 1 initially
      expect(
          SellerChatManager().getConversationById('chat_herman')?.unreadCount,
          1);

      // Tap Herman Wijaya
      await tester.tap(find.text('Herman Wijaya'));
      await tester.pumpAndSettle();

      // Verified SellerChatDetailPage opens
      expect(find.byType(SellerChatDetailPage), findsOneWidget);
      expect(
          SellerChatManager().getConversationById('chat_herman')?.unreadCount,
          0);

      // Pop back
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(SellerChatDetailPage), findsNothing);
      expect(find.byType(SellerChatListPage), findsOneWidget);

      // Herman Wijaya unread badge is now removed (only 1 badge left on Juned)
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('Detail Chat renders header, product card, messages, order card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final conv = SellerChatManager().getConversationById('chat_herman')!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SellerChatDetailPage(conversation: conv),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Herman Wijaya'), findsOneWidget);
      expect(find.text('Online • Merespon Cepat'), findsOneWidget);

      // Pinned product card
      expect(find.text('TENTANG PRODUK'), findsOneWidget);
      expect(find.text('Sayuran Hijau & Kol'), findsOneWidget);
      expect(find.text('Rp1.000 / Kg'), findsOneWidget);
      expect(find.text('Kelola >'), findsOneWidget);

      // Date badge
      expect(find.text('Hari ini'), findsOneWidget);

      // Messages
      expect(
          find.text(
              'Halo Bu, Saya tertarik buat ambil 2 kg. Bisa saya ambil jam 10 ini?'),
          findsOneWidget);
      expect(
          find.text(
              'Dan untuk alamat lengkap tokonya ada di sebelah mana ya Bu?'),
          findsOneWidget);
      expect(
          find.text(
              'Bisa Pak, dan untuk alamat lengkapnya ada di Pasar Tempel Jalan Caringin, bandar Lampung (dekat ayam potong mas Mull)'),
          findsOneWidget);
      expect(
          find.text('Siap Bu, Saya sudah pesan 1Kg. Terimakasih!'),
          findsOneWidget);

      // Order card in timeline
      expect(find.text('Pesanan #FR-88219 Dikonfirmasi'), findsOneWidget);
      expect(find.text('1Kg Sisa Sayuran & Kol'), findsOneWidget);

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

      final conv = SellerChatManager().getConversationById('chat_herman')!;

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
          SellerChatManager().getConversationById('chat_herman')?.lastMessage,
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

      final conv = SellerChatManager().getConversationById('chat_herman')!;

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
          SellerChatManager().getConversationById('chat_herman')?.lastMessage,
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
