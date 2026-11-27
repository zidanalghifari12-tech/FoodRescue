import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/data/mock/mock_seed_data.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';

/// Shared in-memory mock implementation of [ProductRepository].
/// All mutations by Seller immediately reflect in the Buyer catalog.
class MockProductRepository extends ChangeNotifier
    implements ProductRepository {
  final bool seedInitialData;

  MockProductRepository({this.seedInitialData = true}) {
    _products = seedInitialData
        ? List.from(MockSeedData.initialProducts())
        : <ProductModel>[];
    if (seedInitialData) {
      _favoriteProductIds.addAll({'prod_4', 'prod_5'});
    }
  }

  late List<ProductModel> _products;
  final Map<String, String> _previousActiveStatuses = {};
  final Set<String> _favoriteProductIds = <String>{};

  @override
  List<ProductModel> getBuyerCatalogSync() {
    return List.unmodifiable(
      _products.where((p) => p.isBuyerVisible),
    );
  }

  @override
  List<ProductModel> getSellerProductsSync(String sellerId) {
    return List.unmodifiable(
      _products.where((p) => p.sellerId == sellerId),
    );
  }

  @override
  ProductModel? getProductByIdSync(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return null;
    return _products[index];
  }

  @override
  bool isFavoriteSync(String productId) =>
      _favoriteProductIds.contains(productId);

  @override
  Future<List<ProductModel>> getAllProducts() =>
      Future.value(List.unmodifiable(_products));

  @override
  Future<List<ProductModel>> getBuyerCatalogProducts() =>
      Future.value(getBuyerCatalogSync());

  @override
  Future<List<ProductModel>> getSellerProducts(String sellerId) =>
      Future.value(getSellerProductsSync(sellerId));

  @override
  Future<ProductModel?> getProductById(String productId) =>
      Future.value(getProductByIdSync(productId));

  @override
  Future<ProductModel> createProduct(ProductModel product) {
    final existingIndex = _products.indexWhere((p) => p.id == product.id);
    if (existingIndex != -1) {
      _products[existingIndex] = product;
    } else {
      _products.insert(0, product);
    }
    notifyListeners();
    return Future.value(product);
  }

  @override
  Future<ProductModel> updateProduct(ProductModel product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
    } else {
      _products.insert(0, product);
    }
    notifyListeners();
    return Future.value(product);
  }

  @override
  Future<ProductModel?> updateProductStock(String productId, int stockKg) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return Future.value(null);

    final current = _products[index];
    final clampedStock = stockKg < 0 ? 0 : stockKg;

    String newStatus;
    String newStockText;
    if (clampedStock <= 0) {
      newStatus = 'Stok Habis';
      newStockText = 'Stok Habis';
    } else if (clampedStock <= 3) {
      newStatus = 'Hampir habis';
      newStockText = 'Sisa $clampedStock Kg';
    } else {
      newStatus = 'Tersedia';
      newStockText = 'Sisa $clampedStock Kg';
    }

    if (current.status == 'Nonaktif' && clampedStock > 0) {
      _previousActiveStatuses[productId] = newStatus;
      newStatus = 'Nonaktif';
    }

    final updated = current.copyWith(
      maxStockKg: clampedStock,
      stockLabel: newStockText,
      status: newStatus,
    );
    _products[index] = updated;
    notifyListeners();
    return Future.value(updated);
  }

  @override
  Future<ProductModel?> toggleProductActiveStatus(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return Future.value(null);

    final current = _products[index];
    final String nextStatus;
    if (current.status == 'Nonaktif') {
      final restored = _previousActiveStatuses.remove(productId);
      if (restored != null && restored != 'Nonaktif') {
        nextStatus = restored;
      } else if (current.maxStockKg <= 0) {
        nextStatus = 'Stok Habis';
      } else if (current.maxStockKg <= 3) {
        nextStatus = 'Hampir habis';
      } else {
        nextStatus = 'Tersedia';
      }
    } else {
      _previousActiveStatuses[productId] = current.status;
      nextStatus = 'Nonaktif';
    }

    final updated = current.copyWith(status: nextStatus);
    _products[index] = updated;
    notifyListeners();
    return Future.value(updated);
  }

  @override
  Future<ProductModel?> duplicateProduct(String productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return Future.value(null);

    final original = _products[index];
    final copy = original.copyWith(
      id: 'prod_copy_${DateTime.now().millisecondsSinceEpoch}',
      name: '${original.name} (Salinan)',
    );
    _products.insert(index + 1, copy);
    notifyListeners();
    return Future.value(copy);
  }

  @override
  Future<bool> deleteProduct(String productId) {
    final initialLength = _products.length;
    _products.removeWhere((p) => p.id == productId);
    _favoriteProductIds.remove(productId);
    _previousActiveStatuses.remove(productId);
    final removed = _products.length < initialLength;
    if (removed) {
      notifyListeners();
    }
    return Future.value(removed);
  }

  @override
  Future<bool> isFavorite(String productId) =>
      Future.value(isFavoriteSync(productId));

  @override
  Future<void> toggleFavorite(String productId) {
    if (_favoriteProductIds.contains(productId)) {
      _favoriteProductIds.remove(productId);
    } else {
      _favoriteProductIds.add(productId);
    }
    notifyListeners();
    return Future.value();
  }

  @override
  Future<void> reset() {
    _products = seedInitialData
        ? List.from(MockSeedData.initialProducts())
        : <ProductModel>[];
    _previousActiveStatuses.clear();
    _favoriteProductIds.clear();
    if (seedInitialData) {
      _favoriteProductIds.addAll({'prod_4', 'prod_5'});
    }
    notifyListeners();
    return Future.value();
  }
}
