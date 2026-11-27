import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';

/// Maps pure domain [ProductModel] instances to/from presentation [FeedProduct].
class ProductUiMapper {
  ProductUiMapper._();

  static ({IconData icon, Color color}) visualDefaultsForCategory(
    String category,
  ) {
    switch (category.toLowerCase()) {
      case 'ampas tahu':
        return (
          icon: Icons.grain_rounded,
          color: const Color(0xFFFEF3C7),
        );
      case 'roti & kue':
      case 'roti & bakery':
        return (
          icon: Icons.bakery_dining_rounded,
          color: const Color(0xFFFFEDD5),
        );
      case 'sisa masakan':
      case 'sisa nasi & dapur':
        return (
          icon: Icons.rice_bowl_rounded,
          color: const Color(0xFFE2E8F0),
        );
      case 'ampas kelapa':
        return (
          icon: Icons.spa_rounded,
          color: const Color(0xFFCCFBF1),
        );
      case 'limbah pasar':
        return (
          icon: Icons.recycling_rounded,
          color: const Color(0xFFDBEAFE),
        );
      case 'dedak & sekam':
      case 'dedak & bekatul':
        return (
          icon: Icons.grass_rounded,
          color: const Color(0xFFF3E8FF),
        );
      case 'buah & sayur':
      case 'sayur & buah':
      default:
        return (
          icon: Icons.eco_rounded,
          color: const Color(0xFFDCFCE7),
        );
    }
  }

  static FeedProduct toFeedProduct(
    ProductModel product, {
    bool isFavorite = false,
  }) {
    final visuals = visualDefaultsForCategory(product.category);
    return FeedProduct(
      id: product.id,
      sellerId: product.sellerId,
      sellerName: product.sellerName,
      name: product.name,
      category: product.category,
      stock: product.stockLabel,
      price: product.price,
      priceUnit: product.priceUnit,
      distanceKm: product.distanceKm,
      status: product.status,
      placeholderIcon: visuals.icon,
      placeholderColor: visuals.color,
      isFavorite: isFavorite,
      isFree: product.isFree,
      readyTime: product.readyTime ?? 'Siap Ambil Hari Ini',
      remainingTime: product.remainingTime ?? '1 Jam lagi',
      condition: product.condition,
      locationAddress: product.locationAddress,
      operatingHours: product.operatingHours,
      pickupShift: product.pickupShift ?? 'Jam Angkut Pagi-Siang',
      isOpen: product.isOpen,
      maxStockKg: product.maxStockKg,
      badgeText: product.badgeText ?? 'Harga Murah',
      photos: product.photos.isNotEmpty
          ? product.photos
          : (product.imageAsset != null
              ? [product.imageAsset!]
              : const ['Foto Batch 1', 'Foto Batch 2', 'Foto Batch 3']),
      description: product.description,
    );
  }

  static ProductModel toDomain(
    FeedProduct product, {
    required String sellerId,
  }) {
    return ProductModel(
      id: product.id,
      sellerId: sellerId,
      sellerName: product.sellerName,
      name: product.name,
      category: product.category,
      stockLabel: product.stock,
      price: product.price,
      priceUnit: product.priceUnit,
      distanceKm: product.distanceKm,
      status: product.status,
      isFree: product.isFree,
      readyTime: product.readyTime,
      remainingTime: product.remainingTime,
      condition: product.condition,
      locationAddress: product.locationAddress,
      operatingHours: product.operatingHours,
      pickupShift: product.pickupShift,
      isOpen: product.isOpen,
      maxStockKg: product.maxStockKg,
      badgeText: product.badgeText,
      imageAsset: product.photos.isNotEmpty && !product.photos.first.startsWith('Foto ')
          ? product.photos.first
          : null,
      photos: product.photos,
      description: product.description ?? '',
    );
  }
}
