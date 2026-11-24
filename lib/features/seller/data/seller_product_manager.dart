import 'package:flutter/material.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';

class SellerProductManager extends ChangeNotifier {
  static final SellerProductManager _instance =
      SellerProductManager._internal();
  factory SellerProductManager() => _instance;

  SellerProductManager._internal() {
    _initDefaultProducts();
  }

  final List<FeedProduct> _products = [];

  List<FeedProduct> get products => List.unmodifiable(_products);

  int get totalCount => _products.length;

  int get activeCount => _products.where((p) {
        return p.status == 'Tersedia' ||
            p.status == 'Hampir habis' ||
            p.status == 'Segera';
      }).length;

  int get outOfStockCount =>
      _products.where((p) => p.status == 'Stok Habis').length;

  int get inactiveCount =>
      _products.where((p) => p.status == 'Nonaktif').length;

  void _initDefaultProducts() {
    _products.clear();
    _products.addAll([
      // 1. Sayuran Hijau & Kol (Sesuai Screenshot 2 & 3 - Card 1)
      const FeedProduct(
        id: 'prod_seller_1',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Sayuran Hijau & Kol',
        category: 'Sayur & Buah',
        stock: 'Sisa 4 Kg',
        price: 1000,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Tersedia',
        placeholderIcon: Icons.eco_rounded,
        placeholderColor: Color(0xFFDCFCE7),
        maxStockKg: 4,
        operatingHours: '07:00 – 10:00 WIB',
        remainingTime: 'Sisa 3 Jam lagi',
        condition: 'Sayuran sisa segar sortiran pagi',
        description: 'Sayuran sisa segar siap konsumsi atau pakan ternak',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 2. Sayuran Hijau (Sesuai Screenshot 2 & 3 - Card 2)
      const FeedProduct(
        id: 'prod_seller_2',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Sayuran Hijau',
        category: 'Sayur & Buah',
        stock: 'Sisa 12 Kg',
        price: 1000,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Tersedia',
        placeholderIcon: Icons.eco_outlined,
        placeholderColor: Color(0xFFDCFCE7),
        maxStockKg: 12,
        operatingHours: '13:00 – 15:00 WIB',
        remainingTime: 'Sisa 4 Jam lagi',
        condition: 'Kondisi segar daun kol dan sawi',
        description: 'Daun sawi dan kol segar sisa sortiran supermarket',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 3. Sayuran Sayur Hijau (Sesuai Screenshot 2 & 3 - Card 3, Hampir Habis)
      const FeedProduct(
        id: 'prod_seller_3',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Sayuran Sayur Hijau',
        category: 'Sayur & Buah',
        stock: 'Sisa 1 Kg',
        price: 1000,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Hampir habis',
        placeholderIcon: Icons.grass_rounded,
        placeholderColor: Color(0xFFFEF3C7),
        maxStockKg: 1,
        operatingHours: 'Hingga 15:30 WIB',
        remainingTime: 'Sisa 1 Jam lagi',
        condition: 'Sisa stok terakhir sore',
        description: 'Kangkung dan bayam sisa sortiran segar',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 4. Ampas Tahu Basah
      const FeedProduct(
        id: 'prod_seller_4',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Ampas Tahu Basah Segar',
        category: 'Ampas Tahu',
        stock: 'Sisa 8 Kg',
        price: 800,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Tersedia',
        placeholderIcon: Icons.grain_rounded,
        placeholderColor: Color(0xFFFEF3C7),
        maxStockKg: 8,
        operatingHours: '06:00 – 11:00 WIB',
        remainingTime: 'Sisa 5 Jam lagi',
        condition: 'Baru keluar pabrik tadi pagi',
        description: 'Ampas tahu segar langsung dari proses penggilingan kedelai',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 5. Pisang Kepok Matang
      const FeedProduct(
        id: 'prod_seller_5',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Pisang Kepok Matang Manis',
        category: 'Sayur & Buah',
        stock: 'Sisa 5 Sisir',
        price: 2000,
        priceUnit: '/Sisir',
        distanceKm: 0.0,
        status: 'Tersedia',
        placeholderIcon: Icons.shopping_basket_rounded,
        placeholderColor: Color(0xFFFEF3C7),
        maxStockKg: 5,
        operatingHours: '08:00 – 16:00 WIB',
        remainingTime: 'Sisa 2 Jam lagi',
        condition: 'Kondisi kulit bintik matang sempurna',
        description: 'Pisang kepok manis sangat cocok untuk olahan kolak atau pakan unggas',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 6. Roti Gandum & Kulit Afkir (Stok Habis)
      const FeedProduct(
        id: 'prod_seller_6',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Roti Gandum & Kulit Afkir',
        category: 'Roti & Bakery',
        stock: 'Habis',
        price: 1200,
        priceUnit: '/Kantong',
        distanceKm: 0.0,
        status: 'Stok Habis',
        placeholderIcon: Icons.bakery_dining_rounded,
        placeholderColor: Color(0xFFF1F5F9),
        maxStockKg: 0,
        operatingHours: '10:00 – 14:00 WIB',
        remainingTime: 'Stok habis',
        condition: 'Pinggiran roti tawar bersih',
        description: 'Pinggiran roti tawar bakery bersih tanpa jamur',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 7. Ampas Kelapa Parut (Stok Habis)
      const FeedProduct(
        id: 'prod_seller_7',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Ampas Kelapa Parut Segar',
        category: 'Ampas Kelapa',
        stock: 'Habis',
        price: 500,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Stok Habis',
        placeholderIcon: Icons.spa_rounded,
        placeholderColor: Color(0xFFF1F5F9),
        maxStockKg: 0,
        operatingHours: '07:00 – 11:00 WIB',
        remainingTime: 'Stok habis',
        condition: 'Ampas perasan pertama santan',
        description: 'Ampas kelapa parut bersih langsung dari santan murni',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),

      // 8. Sisa Nasi Bersih (Nonaktif)
      const FeedProduct(
        id: 'prod_seller_8',
        sellerName: 'Toko Sayur Ibu Ida',
        name: 'Sisa Nasi Dapur Bersih',
        category: 'Sisa Nasi',
        stock: 'Sisa 3 Kg',
        price: 500,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        status: 'Nonaktif',
        placeholderIcon: Icons.rice_bowl_rounded,
        placeholderColor: Color(0xFFF1F5F9),
        maxStockKg: 3,
        operatingHours: '09:00 – 13:00 WIB',
        remainingTime: 'Nonaktif',
        condition: 'Nasi sisa tanpa kuah',
        description: 'Sisa nasi bersih dipisahkan dalam wadah kering',
        locationAddress: 'Caringin, Bandar Lampung',
        pickupShift: 'Ambil di Tempat',
      ),
    ]);
  }

  /// Menambahkan produk baru
  void addProduct(FeedProduct product) {
    _products.insert(0, product);
    notifyListeners();
  }

  /// Mengubah data produk existing
  void updateProduct(FeedProduct updated) {
    final index = _products.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      _products[index] = updated;
      notifyListeners();
    }
  }

  /// Mengupdate jumlah stok produk secara langsung
  void updateStock(String id, int newStockKg) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index != -1) {
      final current = _products[index];
      String newStatus = current.status;

      if (newStockKg <= 0) {
        newStatus = 'Stok Habis';
      } else if (newStockKg <= 2) {
        newStatus = 'Hampir habis';
      } else {
        newStatus = 'Tersedia';
      }

      final stockString = newStockKg <= 0 ? 'Habis' : 'Sisa $newStockKg Kg';

      _products[index] = current.copyWith(
        maxStockKg: newStockKg,
        stock: stockString,
        status: newStatus,
      );
      notifyListeners();
    }
  }

  /// Mengubah status aktif / nonaktif produk
  void toggleActiveStatus(String id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index != -1) {
      final current = _products[index];
      if (current.status == 'Nonaktif') {
        final newStatus = current.maxStockKg <= 0
            ? 'Stok Habis'
            : (current.maxStockKg <= 2 ? 'Hampir habis' : 'Tersedia');
        _products[index] = current.copyWith(status: newStatus);
      } else {
        _products[index] = current.copyWith(status: 'Nonaktif');
      }
      notifyListeners();
    }
  }

  /// Membuat salinan (duplikat) produk dengan ID baru
  FeedProduct? duplicateProduct(String id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index != -1) {
      final source = _products[index];
      final newId = 'prod_copy_${DateTime.now().millisecondsSinceEpoch}';
      final duplicated = source.copyWith(
        id: newId,
        name: '${source.name} (Salinan)',
      );
      _products.insert(index + 1, duplicated);
      notifyListeners();
      return duplicated;
    }
    return null;
  }

  /// Menghapus produk dari daftar
  bool deleteProduct(String id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index != -1) {
      _products.removeAt(index);
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Mengambil daftar produk berdasarkan filter status dan query pencarian
  List<FeedProduct> getFilteredProducts({
    String filter = 'Semua',
    String query = '',
  }) {
    final cleanQuery = query.trim().toLowerCase();

    return _products.where((product) {
      // 1. Filter Status Tab
      if (filter == 'Aktif') {
        if (product.status != 'Tersedia' &&
            product.status != 'Hampir habis' &&
            product.status != 'Segera') {
          return false;
        }
      } else if (filter == 'Stok Habis') {
        if (product.status != 'Stok Habis' && product.maxStockKg > 0) {
          return false;
        }
      } else if (filter == 'Nonaktif') {
        if (product.status != 'Nonaktif') {
          return false;
        }
      }

      // 2. Filter Search Query
      if (cleanQuery.isNotEmpty) {
        final matchName = product.name.toLowerCase().contains(cleanQuery);
        final matchCat = product.category.toLowerCase().contains(cleanQuery);
        final matchCondition =
            product.condition.toLowerCase().contains(cleanQuery);
        if (!matchName && !matchCat && !matchCondition) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  /// Reset data produk ke default awal
  void resetToDefault() {
    _initDefaultProducts();
    notifyListeners();
  }

  /// Mengambil produk berdasarkan ID
  FeedProduct? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
}
