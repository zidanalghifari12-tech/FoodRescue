import 'package:flutter/foundation.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';

/// Contract for unified Buyer and Seller product catalog access.
abstract class ProductRepository implements Listenable {
  List<ProductModel> getBuyerCatalogSync();
  List<ProductModel> getSellerProductsSync(String sellerId);
  ProductModel? getProductByIdSync(String productId);
  bool isFavoriteSync(String productId);

  Future<List<ProductModel>> getAllProducts();
  Future<List<ProductModel>> getBuyerCatalogProducts();
  Future<List<ProductModel>> getSellerProducts(String sellerId);
  Future<ProductModel?> getProductById(String productId);
  Future<ProductModel> createProduct(ProductModel product);
  Future<ProductModel> updateProduct(ProductModel product);
  Future<ProductModel?> updateProductStock(String productId, int stockKg);
  Future<ProductModel?> toggleProductActiveStatus(String productId);
  Future<ProductModel?> duplicateProduct(String productId);
  Future<bool> deleteProduct(String productId);
  Future<bool> isFavorite(String productId);
  Future<void> toggleFavorite(String productId);
  Future<void> reset();
}
