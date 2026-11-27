import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_products_page.dart';

void main() {
  setUp(() {
    SellerProfileManager().resetToDefault();
    SellerProductManager().resetToDefault();
  });

  group('SellerProductManager Unit Tests', () {
    test('Initial products count and filter counts', () {
      final manager = SellerProductManager();
      expect(manager.products.length, 8);
      expect(manager.activeCount, 5);
      expect(manager.outOfStockCount, 2);
      expect(manager.totalCount, 8);
    });

    test('addProduct adds product and notifies listeners', () {
      final manager = SellerProductManager();
      var notified = false;
      manager.addListener(() => notified = true);

      final newProduct = FeedProduct(
        id: 'test-1',
        name: 'Roti Sisa Pabrik',
        category: 'Roti & Kue',
        stock: 'Sisa 10 Kg',
        price: 3000,
        distanceKm: 0.0,
        maxStockKg: 10,
        operatingHours: '17:00 WIB',
        sellerName: 'Toko Berkah',
        status: 'Tersedia',
        description: 'Roti afkir untuk pakan ikan',
        placeholderIcon: Icons.bakery_dining_rounded,
        placeholderColor: const Color(0xFFDCFCE7),
      );

      manager.addProduct(newProduct);
      expect(notified, true);
      expect(manager.totalCount, 9);
      expect(manager.products.first.name, 'Roti Sisa Pabrik');
    });

    test('updateStock updates stock and status automatically', () {
      final manager = SellerProductManager();
      final id = manager.products.first.id;

      // Update to 0 -> Stok Habis
      manager.updateStock(id, 0);
      expect(manager.getProductById(id)?.maxStockKg, 0);
      expect(manager.getProductById(id)?.status, 'Stok Habis');

      // Update to 2 -> Hampir habis
      manager.updateStock(id, 2);
      expect(manager.getProductById(id)?.maxStockKg, 2);
      expect(manager.getProductById(id)?.status, 'Hampir habis');

      // Update to 5 -> Tersedia
      manager.updateStock(id, 5);
      expect(manager.getProductById(id)?.maxStockKg, 5);
      expect(manager.getProductById(id)?.status, 'Tersedia');
    });

    test('duplicateProduct duplicates item with (Salinan)', () {
      final manager = SellerProductManager();
      final original = manager.products.first;
      final duplicated = manager.duplicateProduct(original.id);

      expect(duplicated, isNotNull);
      expect(duplicated!.name, '${original.name} (Salinan)');
      expect(manager.totalCount, 9);
    });

    test('toggleActiveStatus toggles between Nonaktif and previous status', () {
      final manager = SellerProductManager();
      final id = manager.products.first.id;

      manager.toggleActiveStatus(id);
      expect(manager.getProductById(id)?.status, 'Nonaktif');

      manager.toggleActiveStatus(id);
      expect(manager.getProductById(id)?.status, isNot('Nonaktif'));
    });

    test('deleteProduct removes product', () {
      final manager = SellerProductManager();
      final id = manager.products.first.id;

      manager.deleteProduct(id);
      expect(manager.totalCount, 7);
      expect(manager.getProductById(id), isNull);
    });

    test('getFilteredProducts filters by status and search query', () {
      final manager = SellerProductManager();

      final active = manager.getFilteredProducts(filter: 'Aktif');
      expect(active.length, 5);
      for (final p in active) {
        expect(p.status, isNot('Nonaktif'));
        expect(p.status, isNot('Stok Habis'));
      }

      final outOfStock = manager.getFilteredProducts(filter: 'Stok Habis');
      expect(outOfStock.length, 2);

      final search = manager.getFilteredProducts(query: 'Sayuran');
      expect(search.isNotEmpty, true);
      for (final p in search) {
        expect(p.name.toLowerCase().contains('sayuran'), true);
      }
    });
  });

  group('SellerProductsPage Widget Tests', () {
    testWidgets('Renders header, banner + Jual, filter chips, and product cards',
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
          home: const SellerProductsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('AREA PAKAN'), findsOneWidget);
      expect(find.text('Buka'), findsOneWidget);

      // Banner Promo
      expect(find.text('Ada sisa untuk sore?'), findsOneWidget);
      expect(find.text('Jual'), findsOneWidget);

      // Filter Chips
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Stok Habis'), findsOneWidget);

      // Product Card List
      expect(find.text('Sayuran Hijau & Kol'), findsOneWidget);
      expect(find.text('Update Stok'), findsWidgets);
    });

    testWidgets('Filtering products works when tapping filter chips',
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
          home: const SellerProductsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Stok Habis' filter
      await tester.tap(find.text('Stok Habis'));
      await tester.pumpAndSettle();

      expect(find.text('Roti Gandum & Kulit Afkir'), findsOneWidget);
      expect(find.text('Sayuran Hijau & Kol'), findsNothing);
    });

    testWidgets('Quick Update Stock modal opens and modifies stock',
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
          home: const SellerProductsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap first "Update Stok" button
      await tester.tap(find.text('Update Stok').first);
      await tester.pumpAndSettle();

      // Modal bottom sheet should be shown
      expect(find.text('Update Stok Produk'), findsOneWidget);
      expect(find.text('+5 Kg'), findsOneWidget);

      // Tap +5 Kg
      await tester.tap(find.text('+5 Kg'));
      await tester.pumpAndSettle();

      // Tap Simpan Stok
      await tester.tap(find.text('Simpan Stok'));
      await tester.pumpAndSettle();

      expect(find.text('Update Stok Produk'), findsNothing);
      expect(find.textContaining('berhasil diubah'), findsOneWidget);
    });

    testWidgets('3-dot popup menu shows Edit, Duplikat, Nonaktifkan, Hapus',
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
          home: const SellerProductsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the 3-dots icon button on the first card
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Produk'), findsOneWidget);
      expect(find.text('Duplikat'), findsOneWidget);
      expect(find.text('Nonaktifkan'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      // Tap Duplikat
      await tester.tap(find.text('Duplikat'));
      await tester.pumpAndSettle();

      expect(find.textContaining('berhasil diduplikasi'), findsOneWidget);
    });

    testWidgets('Delete option opens confirmation dialog and deletes product',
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
          home: const SellerProductsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 3-dots
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();

      // Tap Hapus
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Produk Surplus?'), findsOneWidget);

      // Confirm Hapus in dialog
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.textContaining('berhasil dihapus'), findsOneWidget);
    });
  });

  group('AddEditProductPage Widget Tests', () {
    testWidgets('Add mode renders form and validates required fields',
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
          home: const AddEditProductPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah Produk'), findsOneWidget);
      expect(find.text('Foto Produk Surplus'), findsOneWidget);

      // Clear price to trigger price validation
      await tester.enterText(find.widgetWithText(TextFormField, '1000'), '');
      await tester.pumpAndSettle();

      // Tap Simpan without filling
      await tester.ensureVisible(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.pumpAndSettle();

      expect(find.text('Nama produk wajib diisi'), findsOneWidget);
      expect(find.text('Harga produk wajib diisi'), findsOneWidget);
    });

    testWidgets('Edit mode pre-populates data and saves updates',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final product = SellerProductManager().products.first;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AddEditProductPage(product: product),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Produk'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);

      // Modify name
      final nameField = find.widgetWithText(TextFormField, product.name);
      await tester.enterText(nameField, 'Sayuran Hijau Super Segar');
      await tester.pumpAndSettle();

      // Tap Simpan Perubahan
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(SellerProductManager().products.first.name,
          'Sayuran Hijau Super Segar');
    });
  });

  group('SellerMainScreen Tab Integration Tests', () {
    testWidgets('Tab index 1 switches to SellerProductsPage',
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
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts on Toko Saya tab without Dashboard Penjual section
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Dashboard Penjual'), findsNothing);
      expect(find.text('Surplus Aktif'), findsNothing);

      // Tap "Produk" in bottom nav bar
      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();

      // Now on SellerProductsPage
      expect(find.text('Ada sisa untuk sore?'), findsOneWidget);
      expect(find.text('Sayuran Hijau & Kol'), findsOneWidget);
    });

    testWidgets('Produk Jual button opens AddEditProductPage while Upload Surplus is removed from Toko Saya',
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
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Dashboard Penjual & Upload Surplus removed from Toko Saya
      expect(find.text('Upload Surplus'), findsNothing);

      // Navigate to Produk tab and tap Jual
      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jual'));
      await tester.pumpAndSettle();

      // Opened AddEditProductPage
      expect(find.text('Tambah Produk'), findsOneWidget);

      // Fill in name
      final nameField = find.byType(TextFormField).first;
      await tester.enterText(nameField, 'Kangkung Hidroponik Sisa');
      await tester.pumpAndSettle();

      // Tap Simpan & Publikasikan
      await tester.ensureVisible(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.pumpAndSettle();

      // Stays on Produk Saya with new product
      expect(find.text('Kangkung Hidroponik Sisa'), findsOneWidget);
    });

    testWidgets('Center plus button in bottom nav opens AddEditProductPage and on save navigates to SellerProductsPage',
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
          home: const SellerMainScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts on Toko Saya tab without Dashboard Penjual
      expect(find.text('Pengaturan Operasional'), findsOneWidget);
      expect(find.text('Dashboard Penjual'), findsNothing);

      // Tap the center '+' Tambah button in bottom nav bar
      expect(find.text('Tambah'), findsOneWidget);
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      // Now on AddEditProductPage
      expect(find.text('Tambah Produk'), findsOneWidget);
      expect(find.text('Simpan & Publikasikan Produk Surplus'), findsOneWidget);

      // Enter product name
      final nameField = find.byType(TextFormField).first;
      await tester.enterText(nameField, 'Bayam Hijau Organik Sore');
      await tester.pumpAndSettle();

      // Tap Simpan & Publikasikan Produk Surplus
      await tester.ensureVisible(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.tap(find.text('Simpan & Publikasikan Produk Surplus'));
      await tester.pumpAndSettle();

      // Seamlessly returns to Produk Saya (tab index 1)
      expect(SellerProductManager().products.first.name,
          'Bayam Hijau Organik Sore');
      expect(find.text('Bayam Hijau Organik Sore'), findsOneWidget);
    });
  });
}
