import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/buyer/presentation/pages/cart_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/product_detail_page.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/history/data/order_manager.dart';
import 'package:foodrescue/features/home/models/feed_filter_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/home/presentation/widgets/filter/feed_filter_bottom_sheet.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_edit_profile_page.dart';

void main() {
  Future<void> resetToCleanRuntime() async {
    RepositoryRegistry.instance.configureCleanAppRuntime();
    CartManager().configureEmptyRuntime();
    AuthManager().resetToDefault();
    CartManager().configureEmptyRuntime();
    await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
      identifier: 'parmanpratama01@gmail.com',
      password: 'password123',
    );
  }

  Future<void> restoreDefaultTestRuntime() async {
    RepositoryRegistry.instance.restoreDefaultMockRuntime();
    await RepositoryRegistry.instance.resetAll();
    CartManager().restoreDefaultSeedRuntime();
    AuthManager().resetToDefault();
    UserProfileManager().resetToDefault();
    SellerProfileManager().resetToDefault();
    ChatManager().reset();
  }

  group('Priority 1: Clean Runtime & Buyer Empty State', () {
    testWidgets(
      'Clean app runtime removes dummy products/cart/orders and renders FoodRescue empty state',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetToCleanRuntime();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        expect(CartManager().items, isEmpty);
        expect(OrderManager().orders, isEmpty);
        expect(ChatManager().conversations, isEmpty);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Dummy product fixtures and hardcoded Rp500 banner must NOT appear
        expect(find.text('Pabrik Tahu Yahu'), findsNothing);
        expect(find.text('Toko Sayur Ibu Ida'), findsNothing);
        expect(find.text('Dago Bakery & Pastry'), findsNothing);
        expect(find.textContaining('Dapur MBG'), findsNothing);
        expect(find.textContaining('Rp500'), findsNothing);
        expect(find.textContaining('Zero-Waste', findRichText: true),
            findsOneWidget);

        // Theme-aligned Empty State is displayed
        expect(
          find.text('Belum ada surplus pakan tersedia di sekitar Anda.'),
          findsOneWidget,
        );
        expect(
          find.text('Silakan periksa kembali nanti atau ubah filter pencarian.'),
          findsOneWidget,
        );
        expect(find.text('Muat Ulang'), findsOneWidget);

        // Cart tab is also clean and free of dummy items
        await tester.tap(find.text('Pesanan Saya'));
        await tester.pumpAndSettle();
        expect(find.byType(CartPage), findsOneWidget);
        expect(find.text('Keranjang Pesanan Kosong'), findsOneWidget);
      },
    );

    testWidgets(
      'Real Seller surplus product renders on Buyer Home with category alias matching & search reset',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await resetToCleanRuntime();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Belum ada surplus pakan tersedia di sekitar Anda.'),
          findsOneWidget,
        );

        // Seller creates a real product in "Roti & Bakery" category
        await RepositoryRegistry.instance.productRepository.createProduct(
          const ProductModel(
            id: 'real_seller_roti_1',
            sellerId: 'seller_001',
            sellerName: 'Toko Roti Harapan',
            name: 'Roti Tawar Surplus Harian',
            category: 'Roti & Bakery',
            stockLabel: '5 Kg',
            price: 1500,
            distanceKm: 1.4,
            status: 'Tersedia',
            maxStockKg: 5,
            locationAddress: 'Jl. Antasari No. 12, Bandar Lampung',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Belum ada surplus pakan tersedia di sekitar Anda.'),
          findsNothing,
        );
        expect(find.text('Toko Roti Harapan'), findsOneWidget);
        expect(find.text('Roti Tawar Surplus Harian'), findsOneWidget);
        expect(find.textContaining('Rp1.500'), findsWidgets);

        // Tap Buyer home quick category "Roti & Afkir" -> matches Seller "Roti & Bakery"
        await tester.tap(find.text('Roti & Afkir'));
        await tester.pumpAndSettle();
        expect(find.text('Toko Roti Harapan'), findsOneWidget);

        // Verify CategorySection "Lihat Semua" opens FilterBottomSheet (no dead SnackBar)
        await tester.tap(find.text('Lihat Semua'));
        await tester.pumpAndSettle();
        expect(find.byType(FeedFilterBottomSheet), findsOneWidget);
        expect(find.text('Terapkan Filter (1 Hasil Ditemukan)'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // Search for unmatched query -> shows search empty state + Reset Filter
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Produk Tidak Ada');
        await tester.pumpAndSettle();
        expect(find.text('Tidak ada pakan yang cocok'), findsOneWidget);
        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.text('Roti Tawar Surplus Harian'), findsOneWidget);
      },
    );
  });

  group('Priority 2: Narrow 360dp Layout Overflow & Buyer Detail Checks', () {
    testWidgets(
      'BuyerHomeScreen renders seeded catalog without RenderFlex overflow at 360dp width',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        await restoreDefaultTestRuntime();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Pabrik Tahu Yahu'), findsOneWidget);
      },
    );

    testWidgets(
      'ProductDetailPage opens Location Dialog and blocks closed/out-of-stock orders cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        await restoreDefaultTestRuntime();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        const closedProduct = FeedProduct(
          id: 'closed_prod_1',
          sellerName: 'Toko Tutup Test',
          name: 'Ampas Kedelai Test',
          category: 'Ampas Tahu',
          stock: '3 Kg',
          price: 1000,
          distanceKm: 1.2,
          status: 'Tersedia',
          maxStockKg: 3,
          isOpen: false,
          placeholderIcon: Icons.grain_rounded,
          placeholderColor: Color(0xFFFEF3C7),
          locationAddress: 'Jl. Kartini No. 9, Bandar Lampung',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProductDetailPage(product: closedProduct),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Tap Lokasi Pengambilan -> opens location details dialog
        await tester.ensureVisible(find.text('Lokasi Pengambilan'));
        await tester.tap(find.text('Lokasi Pengambilan'));
        await tester.pumpAndSettle();
        expect(find.text('Lokasi Pengambilan Pakan'), findsOneWidget);
        expect(find.text('Salin Alamat'), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Tutup'));
        await tester.pumpAndSettle();

        // Tap Pesan / Ambil when store is closed -> blocks cleanly
        await tester.tap(find.text('Pesan / Ambil'));
        await tester.pumpAndSettle();
        expect(
          find.text('Toko sedang tutup dan belum menerima pesanan saat ini.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Priority 3 & 5: Seller Form Validation & Category Matching Units', () {
    test('FeedFilter.matchesCategory handles Buyer-Seller category aliases', () {
      expect(FeedFilter.matchesCategory('Roti & Afkir', 'Roti & Bakery'), isTrue);
      expect(FeedFilter.matchesCategory('Sayur & Buah', 'Sayuran'), isTrue);
      expect(FeedFilter.matchesCategory('Sisa Nasi', 'Sisa Nasi & Dapur'), isTrue);
      expect(FeedFilter.matchesCategory('Ampas Tahu', 'Roti & Bakery'), isFalse);
    });

    testWidgets(
      'AddEditProductPage blocks negative/non-numeric price and 0 Kg active publish',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await restoreDefaultTestRuntime();

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AddEditProductPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter short name + negative price
        await tester.enterText(
          find.byType(TextFormField).first,
          'AB',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '1000'),
          '-500',
        );
        await tester.ensureVisible(
          find.text('Simpan & Publikasikan Produk Surplus'),
        );
        await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
        await tester.pumpAndSettle();

        expect(find.text('Nama produk minimal 3 karakter'), findsOneWidget);
        expect(find.text('Harga tidak boleh bernilai negatif'), findsOneWidget);

        // Enter non-numeric price
        await tester.enterText(
          find.widgetWithText(TextFormField, '-500'),
          'abc',
        );
        await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
        await tester.pumpAndSettle();
        expect(
          find.text('Masukkan harga menggunakan angka yang valid'),
          findsOneWidget,
        );

        // Fix name & price, reduce stock from 5 -> 0 while _publishDirectly is true
        await tester.enterText(find.byType(TextFormField).first, 'Ampas Tahu Segar');
        await tester.enterText(find.widgetWithText(TextFormField, 'abc'), '1200');
        final removeBtn = find.byIcon(Icons.remove_rounded);
        await tester.ensureVisible(removeBtn);
        for (var i = 0; i < 5; i++) {
          await tester.tap(removeBtn);
        }
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.text('Simpan & Publikasikan Produk Surplus'),
        );
        await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
        await tester.pumpAndSettle();
        expect(
          find.text('Stok masih 0 Kg. Tambah stok atau matikan publikasi langsung.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SellerEditProfilePage validates phone digit count and email format',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        await restoreDefaultTestRuntime();
        await RepositoryRegistry.instance.authRepository.loginWithEmailOrPhone(
          identifier: 'tokosayur.ida@gmail.com',
          password: 'password123',
        );
        SellerProfileManager().syncFromDomainUser(
          RepositoryRegistry.instance.authRepository.getActiveSellerSync(),
        );

        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await restoreDefaultTestRuntime();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SellerEditProfilePage(),
          ),
        );
        await tester.pumpAndSettle();

        final phoneField =
            find.widgetWithText(TextFormField, '081234567890');
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '123');

        final emailField =
            find.widgetWithText(TextFormField, 'tokosayur.ida@gmail.com');
        await tester.ensureVisible(emailField);
        await tester.enterText(emailField, 'bukan-email');

        final saveBtn = find.byKey(const Key('seller_save_profile_button'));
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(find.text('Nomor telepon minimal 8 digit'), findsOneWidget);
        expect(find.text('Format email tidak valid'), findsOneWidget);
      },
    );

    test(
      'Clean runtime ensures Seller-owned mutations stay decoupled from MockProductRepository imports',
      () {
        RepositoryRegistry.instance.configureCleanAppRuntime();
        SellerProductManager().addProduct(
          const FeedProduct(
            id: 'prod_seller_clean_1',
            sellerName: 'Toko Sayur Ibu Ida',
            name: 'Daun Singkong Segar',
            category: 'Sayur & Buah',
            stock: '4 Kg',
            price: 1000,
            distanceKm: 1.5,
            status: 'Tersedia',
            maxStockKg: 4,
            placeholderIcon: Icons.eco_rounded,
            placeholderColor: Color(0xFFDCFCE7),
          ),
        );

        expect(
          RepositoryRegistry.instance.productRepository.getBuyerCatalogSync(),
          hasLength(1),
        );
        expect(domain.UserRole.seller.code, 'seller');
      },
    );
  });
}
