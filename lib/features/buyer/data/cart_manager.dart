import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/models/cart_item_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';

class CartManager extends ChangeNotifier {
  static final CartManager _instance = CartManager._internal();
  factory CartManager() => _instance;

  AuthRepository? _boundAuthRepository;
  ProductRepository? _boundProductRepository;
  bool _seedDefaultItems = true;

  CartManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
    if (_seedDefaultItems && !RepositoryRegistry.instance.isCleanAppRuntime) {
      _cartsByBuyerId[MockSeedData.defaultBuyerId] = _buildDefaultItems();
    }
  }

  void _bindRepositories() {
    if (_boundAuthRepository != null &&
        _boundAuthRepository != _authRepository) {
      _boundAuthRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundProductRepository != null &&
        _boundProductRepository != _productRepository) {
      _boundProductRepository!.removeListener(_onRepositoryChanged);
    }
    _boundAuthRepository = _authRepository;
    _boundProductRepository = _productRepository;
    _authRepository.removeListener(_onRepositoryChanged);
    _authRepository.addListener(_onRepositoryChanged);
    _productRepository.removeListener(_onRepositoryChanged);
    _productRepository.addListener(_onRepositoryChanged);
  }

  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;
  ProductRepository get _productRepository =>
      RepositoryRegistry.instance.productRepository;

  final Map<String, List<CartItem>> _cartsByBuyerId = {};

  bool get _hasActiveSession => !AuthManager().wasExplicitlyLoggedOut;
  String get _activeBuyerId => _authRepository.getActiveBuyerSync().id;

  void _onRepositoryChanged() {
    notifyListeners();
  }

  List<CartItem> _bucketFor(String buyerId) {
    return _cartsByBuyerId.putIfAbsent(
      buyerId,
      () => _seedDefaultItems && buyerId == MockSeedData.defaultBuyerId
          ? _buildDefaultItems()
          : <CartItem>[],
    );
  }

  List<CartItem> get _activeBucket =>
      _hasActiveSession ? _bucketFor(_activeBuyerId) : <CartItem>[];

  List<CartItem> get items =>
      _hasActiveSession ? _bucketFor(_activeBuyerId) : const <CartItem>[];

  List<CartItem> _buildDefaultItems() {
    // 1. Toko Sayur Ibu Ida - Sisa Sayuran & Kol (selected in screenshot)
    final domainProduct1 = _productRepository.getProductByIdSync('prod_2');
    final product1 = domainProduct1 != null
        ? ProductUiMapper.toFeedProduct(domainProduct1)
        : const FeedProduct(
            id: 'prod_2',
            sellerName: 'Toko Sayur Ibu Ida',
            name: 'Sisa Sayuran & Kol',
            category: 'Sayur & Buah',
            stock: '3 Kg',
            price: 500,
            priceUnit: '/Kg',
            distanceKm: 2.8,
            status: 'Segera',
            placeholderIcon: Icons.eco_rounded,
            placeholderColor: Color(0xFFDCFCE7),
            maxStockKg: 3,
          );

    // 2. Warung Bu Rini - Pisang Kepok Matang (unselected in screenshot)
    final domainProduct2 = _productRepository.getProductByIdSync('prod_banana');
    final product2 = domainProduct2 != null
        ? ProductUiMapper.toFeedProduct(domainProduct2)
        : const FeedProduct(
            id: 'prod_banana',
            sellerName: 'Warung Bu Rini',
            name: 'Pisang Kepok Matang',
            category: 'Sayur & Buah',
            stock: '5 tersedia',
            price: 2000,
            priceUnit: '/Sisir',
            distanceKm: 1.5,
            status: 'Tersedia',
            placeholderIcon: Icons.apple_rounded,
            placeholderColor: Color(0xFFFEF3C7),
            maxStockKg: 5,
            remainingTime: '3 Jam lagi',
            condition: 'Kondisi Matang Manis Alami',
            locationAddress: 'Kedaton, Bandar Lampung',
            operatingHours: '07:00 - 17:00 WIB',
            pickupShift: 'Jam Buka Toko',
            isOpen: true,
            badgeText: 'Harga Murah',
          );

    return [
      CartItem(product: product1, quantity: 2, isSelected: true),
      CartItem(product: product2, quantity: 1, isSelected: false),
    ];
  }

  int _liveMaxStock(FeedProduct product) {
    final domainProduct = _productRepository.getProductByIdSync(product.id);
    if (domainProduct != null) {
      if (!domainProduct.isBuyerVisible) return 0;
      return domainProduct.maxStockKg;
    }
    if (!product.isOpen || product.status == 'Nonaktif') return 0;
    return product.maxStockKg;
  }

  void addItem(FeedProduct product, int quantity) {
    if (!_hasActiveSession) return;
    final bucket = _bucketFor(_activeBuyerId);
    final existingIndex = bucket.indexWhere((item) => item.product.id == product.id);
    final maxAllowed = _liveMaxStock(product);
    if (maxAllowed <= 0) return;

    if (existingIndex != -1) {
      final newQty = (bucket[existingIndex].quantity + quantity).clamp(
        1,
        maxAllowed,
      );
      bucket[existingIndex].quantity = newQty;
      bucket[existingIndex].isSelected = true;
    } else {
      bucket.add(
        CartItem(
          product: product,
          quantity: quantity.clamp(1, maxAllowed),
          isSelected: true,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int newQuantity) {
    if (!_hasActiveSession) return;
    final bucket = _bucketFor(_activeBuyerId);
    final index = bucket.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      final maxStock = _liveMaxStock(bucket[index].product);
      if (maxStock <= 0) return;
      bucket[index].quantity = newQuantity.clamp(1, maxStock);
      notifyListeners();
    }
  }

  void toggleItemSelection(String productId, bool? isSelected) {
    if (!_hasActiveSession) return;
    final bucket = _bucketFor(_activeBuyerId);
    final index = bucket.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      bucket[index].isSelected = isSelected ?? false;
      notifyListeners();
    }
  }

  void toggleStoreSelection(String sellerName, bool isSelected) {
    if (!_hasActiveSession) return;
    for (final item in _activeBucket) {
      if (item.product.sellerName == sellerName) {
        item.isSelected = isSelected;
      }
    }
    notifyListeners();
  }

  void toggleSelectAll(bool isSelected) {
    if (!_hasActiveSession) return;
    for (final item in _activeBucket) {
      item.isSelected = isSelected;
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    if (!_hasActiveSession) return;
    _activeBucket.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  bool get isAllSelected =>
      _activeBucket.isNotEmpty && _activeBucket.every((item) => item.isSelected);

  bool isStoreSelected(String sellerName) {
    final storeItems =
        _activeBucket.where((item) => item.product.sellerName == sellerName).toList();
    if (storeItems.isEmpty) return false;
    return storeItems.every((item) => item.isSelected);
  }

  int get selectedTotalCost => _activeBucket
      .where((item) => item.isSelected)
      .fold(0, (sum, item) => sum + item.totalPrice);

  int get selectedItemCount =>
      _activeBucket.where((item) => item.isSelected).length;

  void clearCart() {
    _cartsByBuyerId[_activeBuyerId] = <CartItem>[];
    notifyListeners();
  }

  /// Clears transient cart items for the departing session user on explicit logout.
  void clearSessionState({String? buyerId}) {
    if (buyerId != null && buyerId.isNotEmpty) {
      _cartsByBuyerId[buyerId] = <CartItem>[];
    }
    notifyListeners();
  }

  /// Disables sample cart items for clean app launch so Buyer Cart begins empty.
  void configureEmptyRuntime() {
    _seedDefaultItems = false;
    _cartsByBuyerId.clear();
    notifyListeners();
  }

  /// Restores default fixture seeding (used in automated regression tests).
  void restoreDefaultSeedRuntime() {
    _seedDefaultItems = true;
    resetToDefault();
  }

  void resetToDefault() {
    _cartsByBuyerId.clear();
    if (_seedDefaultItems) {
      _cartsByBuyerId[MockSeedData.defaultBuyerId] = _buildDefaultItems();
    }
    notifyListeners();
  }
}

