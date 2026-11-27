import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';

/// Singleton reactive manager for Seller surplus catalog products backed by [ProductRepository].
class SellerProductManager extends ChangeNotifier {
  static final SellerProductManager _instance = SellerProductManager._internal();
  factory SellerProductManager() => _instance;

  ProductRepository? _boundProductRepository;
  AuthRepository? _boundAuthRepository;

  SellerProductManager._internal() {
    _bindRepositories();
    RepositoryRegistry.instance.addConfigurationListener(_bindRepositories);
  }

  void _bindRepositories() {
    if (_boundProductRepository != null &&
        _boundProductRepository != _productRepository) {
      _boundProductRepository!.removeListener(_onRepositoryChanged);
    }
    if (_boundAuthRepository != null &&
        _boundAuthRepository != _authRepository) {
      _boundAuthRepository!.removeListener(_onRepositoryChanged);
    }
    _boundProductRepository = _productRepository;
    _boundAuthRepository = _authRepository;
    _productRepository.removeListener(_onRepositoryChanged);
    _productRepository.addListener(_onRepositoryChanged);
    _authRepository.removeListener(_onRepositoryChanged);
    _authRepository.addListener(_onRepositoryChanged);
  }

  ProductRepository get _productRepository =>
      RepositoryRegistry.instance.productRepository;
  AuthRepository get _authRepository =>
      RepositoryRegistry.instance.authRepository;

  bool get _hasActiveSellerSession => !AuthManager().wasExplicitlyLoggedOut;

  bool _isOwnedByActiveSeller(String productId) {
    if (!_hasActiveSellerSession) return false;
    final existing = _productRepository.getProductByIdSync(productId);
    return existing != null && existing.sellerId == _activeSellerId;
  }

  void _onRepositoryChanged() {
    notifyListeners();
  }

  String get _activeSellerId => _authRepository.getActiveSellerSync().id;

  List<FeedProduct> get products => _productRepository
      .getSellerProductsSync(_activeSellerId)
      .map(ProductUiMapper.toFeedProduct)
      .toList();

  int get totalCount => products.length;

  int get activeCount => products
      .where((p) => p.status != 'Stok Habis' && p.status != 'Nonaktif')
      .length;

  int get outOfStockCount =>
      products.where((p) => p.status == 'Stok Habis').length;

  int get inactiveCount => products.where((p) => p.status == 'Nonaktif').length;

  void addProduct(FeedProduct product) {
    if (!_hasActiveSellerSession) return;
    final domainProduct = ProductUiMapper.toDomain(
      product,
      sellerId: _activeSellerId,
    );
    _productRepository.createProduct(domainProduct);
  }

  void updateProduct(FeedProduct updated) {
    if (!_isOwnedByActiveSeller(updated.id)) return;
    final existing = _productRepository.getProductByIdSync(updated.id);
    final domainProduct = ProductUiMapper.toDomain(
      updated,
      sellerId: existing?.sellerId ?? _activeSellerId,
    );
    _productRepository.updateProduct(domainProduct);
  }

  void updateStock(String productId, int newStockKg) {
    if (!_isOwnedByActiveSeller(productId)) return;
    _productRepository.updateProductStock(productId, newStockKg);
  }

  void toggleActiveStatus(String productId) {
    if (!_isOwnedByActiveSeller(productId)) return;
    _productRepository.toggleProductActiveStatus(productId);
  }

  FeedProduct? duplicateProduct(String productId) {
    if (!_isOwnedByActiveSeller(productId)) return null;
    final original = _productRepository.getProductByIdSync(productId);
    if (original == null) return null;

    final copyName = '${original.name} (Salinan)';
    _productRepository.duplicateProduct(productId);
    final duplicated = _productRepository
        .getSellerProductsSync(_activeSellerId)
        .cast<dynamic>()
        .firstWhere(
          (p) => p.name == copyName,
          orElse: () => null,
        );
    if (duplicated == null) return null;
    return ProductUiMapper.toFeedProduct(duplicated);
  }

  void deleteProduct(String productId) {
    if (!_isOwnedByActiveSeller(productId)) return;
    _productRepository.deleteProduct(productId);
  }

  List<FeedProduct> getFilteredProducts({
    String filter = 'Semua',
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return products.where((product) {
      final matchesFilter = switch (filter) {
        'Aktif' =>
          product.status != 'Stok Habis' && product.status != 'Nonaktif',
        'Stok Habis' => product.status == 'Stok Habis',
        'Nonaktif' => product.status == 'Nonaktif',
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return product.name.toLowerCase().contains(q) ||
          product.category.toLowerCase().contains(q);
    }).toList();
  }

  void resetToDefault() {
    _productRepository.reset();
  }

  FeedProduct? getProductById(String id) {
    final sellerMatch = _productRepository
        .getSellerProductsSync(_activeSellerId)
        .where((p) => p.id == id);
    if (sellerMatch.isNotEmpty) {
      return ProductUiMapper.toFeedProduct(sellerMatch.first);
    }
    return null;
  }
}
