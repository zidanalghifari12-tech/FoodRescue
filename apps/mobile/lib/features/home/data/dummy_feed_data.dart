import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/features/home/models/feed_category_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';

class DummyFeedData {
  DummyFeedData._();

  static const List<FeedCategory> categories = [
    FeedCategory(
      id: 'cat_1',
      name: 'Ampas Tahu',
      weight: '2 Kg',
      icon: Icons.grain_rounded,
      color: Color(0xFFFBBF24),
    ),
    FeedCategory(
      id: 'cat_2',
      name: 'Sayur & Buah',
      weight: '3 Kg',
      icon: Icons.eco_rounded,
      color: Color(0xFF10B981),
    ),
    FeedCategory(
      id: 'cat_3',
      name: 'Roti & Afkir',
      weight: '2 Kg',
      icon: Icons.bakery_dining_rounded,
      color: Color(0xFFF59E0B),
    ),
    FeedCategory(
      id: 'cat_4',
      name: 'Sisa Nasi',
      weight: '6 Kg',
      icon: Icons.rice_bowl_rounded,
      color: Color(0xFF64748B),
    ),
    FeedCategory(
      id: 'cat_5',
      name: 'Ampas Kelapa',
      weight: '1 Kg',
      icon: Icons.spa_rounded,
      color: Color(0xFF0D9488),
    ),
  ];

  static const List<String> allFilterCategories = [
    'Ampas Tahu',
    'Sayur & Buah',
    'Roti & Bakery',
    'Sisa Nasi & Dapur',
    'Ampas Kelapa',
    'Onggok Singkong',
    'Dedak & Bekatul',
  ];

  /// Shared catalog view backed by [ProductRepository] so Buyer and Seller
  /// read from the same product source.
  static List<FeedProduct> get products {
    final repo = RepositoryRegistry.instance.productRepository;
    return repo
        .getBuyerCatalogSync()
        .map(
          (p) => ProductUiMapper.toFeedProduct(
            p,
            isFavorite: repo.isFavoriteSync(p.id),
          ),
        )
        .toList();
  }
}
