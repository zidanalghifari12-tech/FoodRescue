import 'package:flutter/foundation.dart';
import '../models/seller_transaction_model.dart';

class SellerTransactionManager extends ChangeNotifier {
  static final SellerTransactionManager _instance = SellerTransactionManager._internal();

  factory SellerTransactionManager() => _instance;

  SellerTransactionManager._internal() {
    _initInitialData();
  }

  final List<SellerTransactionModel> _transactions = [];

  List<SellerTransactionModel> get transactions => List.unmodifiable(_transactions);

  void _initInitialData() {
    _transactions.clear();
    _transactions.addAll([
      SellerTransactionModel(
        id: 'PK-240319',
        buyerName: 'Rina Wulandari',
        productId: 'FRS-8842',
        productName: 'Sayuran Sayur Hijau',
        weightKg: 3,
        price: 1000,
        totalPrice: 3000,
        pickupTime: 'Batas: Sore ini 15:20 WIB',
        status: SellerTransactionStatus.menungguPengambilan,
        createdAt: DateTime.now().subtract(const Duration(minutes: 30)),
        imageAsset: 'assets/images/vegetables.png',
        notes: 'Membawa tas belanja sendiri',
      ),
      SellerTransactionModel(
        id: 'PK-240320',
        buyerName: 'Budi Santoso',
        productId: 'FRS-8843',
        productName: 'Sayuran Hijau & Kol',
        weightKg: 2,
        price: 1000,
        totalPrice: 2000,
        pickupTime: 'Batas: Sore ini 17:00 WIB',
        status: SellerTransactionStatus.menungguPengambilan,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        imageAsset: 'assets/images/vegetables.png',
        notes: 'Kemasan disediakan toko',
      ),
      SellerTransactionModel(
        id: 'PK-240318',
        buyerName: 'Nadia Putri',
        productId: 'FRS-8842',
        productName: 'Sayuran Sayur Hijau',
        weightKg: 1,
        price: 1000,
        totalPrice: 1000,
        pickupTime: 'Hari ini, 10:15 WIB',
        status: SellerTransactionStatus.selesai,
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        imageAsset: 'assets/images/vegetables.png',
      ),
      SellerTransactionModel(
        id: 'PK-240317',
        buyerName: 'Siti Sarah',
        productId: 'FRS-8842',
        productName: 'Sayuran Hijau',
        weightKg: 1,
        price: 1000,
        totalPrice: 1000,
        pickupTime: 'Hari ini, 09:30 WIB',
        status: SellerTransactionStatus.selesai,
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
        imageAsset: 'assets/images/vegetables.png',
      ),
      // Seed completed historical transactions so initial baseline is exactly 20 Kg and Rp 100.000
      SellerTransactionModel(
        id: 'PK-240316',
        buyerName: 'Ahmad Fauzi',
        productId: 'FRS-8841',
        productName: 'Sayuran Campur Segar',
        weightKg: 18,
        price: 5444,
        totalPrice: 98000,
        pickupTime: 'Kemarin, 16:00 WIB',
        status: SellerTransactionStatus.selesai,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        imageAsset: 'assets/images/vegetables.png',
      ),
      SellerTransactionModel(
        id: 'PK-240310',
        buyerName: 'Doni Pratama',
        productId: 'FRS-8840',
        productName: 'Sayuran Kol',
        weightKg: 2,
        price: 1000,
        totalPrice: 2000,
        pickupTime: '2 hari lalu',
        status: SellerTransactionStatus.dibatalkan,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        imageAsset: 'assets/images/vegetables.png',
        notes: 'Pembeli membatalkan pesanan',
      ),
    ]);
  }

  int get totalRescuedKg {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .fold<int>(0, (sum, t) => sum + t.weightKg);
  }

  int get totalNetIncome {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .fold<int>(0, (sum, t) => sum + t.totalPrice);
  }

  int get waitingPickupCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.menungguPengambilan)
        .length;
  }

  int get completedCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.selesai)
        .length;
  }

  int get cancelledCount {
    return _transactions
        .where((t) => t.status == SellerTransactionStatus.dibatalkan)
        .length;
  }

  String get formattedTotalNetIncome {
    final str = totalNetIncome.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  List<SellerTransactionModel> getFiltered(String filter) {
    switch (filter) {
      case 'Perlu Diambil':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.menungguPengambilan)
            .toList();
      case 'Selesai':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.selesai)
            .toList();
      case 'Dibatalkan':
        return _transactions
            .where((t) => t.status == SellerTransactionStatus.dibatalkan)
            .toList();
      case 'Semua':
      default:
        return List.unmodifiable(_transactions);
    }
  }

  void confirmPickup(String id) {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final existing = _transactions[index];
      _transactions[index] = existing.copyWith(
        status: SellerTransactionStatus.selesai,
        pickupTime: 'Hari ini, 10.15',
      );
      notifyListeners();
    }
  }

  void confirmOrder(String id) {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final existing = _transactions[index];
      _transactions[index] = existing.copyWith(
        status: SellerTransactionStatus.menungguPengambilan,
      );
      notifyListeners();
    }
  }

  SellerTransactionModel? getOrderById(String id) {
    try {
      return _transactions.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  SellerTransactionModel get defaultIncomingOrder => SellerTransactionModel(
        id: 'PK-240318',
        buyerName: 'Nadia Putri',
        productId: 'FRS-8842',
        productName: 'Sisa Sayuran & Kol',
        weightKg: 2,
        price: 1000,
        totalPrice: 2000,
        pickupTime: 'Hari ini, 10.15',
        orderTime: 'Hari ini, 09.24',
        pickupMethod: 'Ambil di toko',
        status: SellerTransactionStatus.menungguKonfirmasi,
        createdAt: DateTime.now(),
        imageAsset: 'assets/images/vegetables.png',
      );

  void cancelTransaction(String id, {String? reason}) {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final existing = _transactions[index];
      _transactions[index] = existing.copyWith(
        status: SellerTransactionStatus.dibatalkan,
        notes: reason ?? 'Dibatalkan oleh penjual',
      );
      notifyListeners();
    }
  }

  void addTransaction(SellerTransactionModel transaction) {
    _transactions.insert(0, transaction);
    notifyListeners();
  }

  void reset() {
    _initInitialData();
    notifyListeners();
  }
}
