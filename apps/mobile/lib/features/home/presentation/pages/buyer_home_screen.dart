import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/notifications/notification_center_sheet.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/widgets/role_access_guard.dart';
import 'package:foodrescue/features/buyer/presentation/pages/cart_page.dart';
import 'package:foodrescue/features/buyer/presentation/pages/product_detail_page.dart';
import 'package:foodrescue/features/chat/presentation/pages/chat_list_page.dart';
import 'package:foodrescue/features/history/presentation/pages/transaction_history_page.dart';
import 'package:foodrescue/features/home/data/dummy_feed_data.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/home/models/feed_filter_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/presentation/widgets/buyer_bottom_navigation_bar.dart';
import 'package:foodrescue/features/home/presentation/widgets/category_section.dart';
import 'package:foodrescue/features/home/presentation/widgets/filter/feed_filter_bottom_sheet.dart';
import 'package:foodrescue/features/home/presentation/widgets/home_header.dart';
import 'package:foodrescue/features/home/presentation/widgets/home_search_bar.dart';
import 'package:foodrescue/features/home/presentation/widgets/product_grid_section.dart';
import 'package:foodrescue/features/home/presentation/widgets/promo_banner.dart';
import 'package:foodrescue/features/profile/presentation/pages/buyer_profile_page.dart';

class BuyerHomeScreen extends StatefulWidget {
  final int initialTabIndex;

  const BuyerHomeScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  late int _currentTabIndex;

  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _categorySectionKey = GlobalKey();
  final GlobalKey _catalogSectionKey = GlobalKey();
  late List<FeedProduct> _allProducts;
  late FeedFilter _currentFilter;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
    _loadProductsFromRepository();
    RepositoryRegistry.instance.productRepository
        .addListener(_onProductRepositoryChanged);
    _currentFilter = FeedFilter.initial();
  }

  void _loadProductsFromRepository() {
    final repo = RepositoryRegistry.instance.productRepository;
    _allProducts = repo
        .getBuyerCatalogSync()
        .map(
          (p) => ProductUiMapper.toFeedProduct(
            p,
            isFavorite: repo.isFavoriteSync(p.id),
          ),
        )
        .toList();
  }

  Future<void> _refreshCatalog() async {
    try {
      final repo = RepositoryRegistry.instance.productRepository;
      final items = await repo.getBuyerCatalogProducts();
      if (!mounted) return;
      setState(() {
        _allProducts = items
            .map(
              (p) => ProductUiMapper.toFeedProduct(
                p,
                isFavorite: repo.isFavoriteSync(p.id),
              ),
            )
            .toList();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat ulang daftar surplus pakan.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onProductRepositoryChanged() {
    if (!mounted) return;
    setState(() {
      _loadProductsFromRepository();
    });
  }

  Map<String, int> _computeCategoryStockMap() {
    final map = <String, int>{};
    for (final cat in DummyFeedData.categories) {
      var sumKg = 0;
      for (final p in _allProducts) {
        if (FeedFilter.matchesCategory(cat.name, p.category)) {
          sumKg += p.maxStockKg;
        }
      }
      map[cat.name] = sumKg;
    }
    return map;
  }

  int? get _lowestPricePerKg {
    if (_allProducts.isEmpty) return null;
    var minPrice = _allProducts.first.isFree ? 0 : _allProducts.first.price;
    for (final p in _allProducts.skip(1)) {
      final price = p.isFree ? 0 : p.price;
      if (price < minPrice) minPrice = price;
    }
    return minPrice;
  }

  @override
  void dispose() {
    RepositoryRegistry.instance.productRepository
        .removeListener(_onProductRepositoryChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<FeedProduct> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();

    return _allProducts.where((product) {
      // 1. Search Query Filter
      if (query.isNotEmpty) {
        final matchName = product.name.toLowerCase().contains(query);
        final matchSeller = product.sellerName.toLowerCase().contains(query);
        final matchCategory = product.category.toLowerCase().contains(query);
        if (!matchName && !matchSeller && !matchCategory) {
          return false;
        }
      }

      // 2. Quick Category Selection (from horizontal bar)
      if (_selectedCategory != null) {
        if (!FeedFilter.matchesCategory(_selectedCategory!, product.category)) {
          return false;
        }
      }

      // 3. Bottom Sheet Filter Categories
      if (_currentFilter.selectedCategories.isNotEmpty) {
        final matchedFilterCat = _currentFilter.selectedCategories.any(
          (selectedCat) =>
              FeedFilter.matchesCategory(selectedCat, product.category),
        );
        if (!matchedFilterCat) {
          return false;
        }
      }

      // 4. Radius Filter
      if (product.distanceKm > _currentFilter.radiusKm) {
        return false;
      }

      // 5. Fee Type Filter
      if (_currentFilter.feeType == 'Donasi Gratis' && !product.isFree) {
        return false;
      }
      if (_currentFilter.feeType == 'Berbayar Murah' && product.isFree) {
        return false;
      }

      return true;
    }).toList();
  }

  void _openFilterBottomSheet() {
    FeedFilterBottomSheet.show(
      context: context,
      currentFilter: _currentFilter,
      allProducts: _allProducts,
      onApply: (newFilter) {
        setState(() {
          _currentFilter = newFilter;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Filter diterapkan: ${_filteredProducts.length} hasil ditemukan',
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  void _toggleFavorite(FeedProduct product) {
    RepositoryRegistry.instance.productRepository.toggleFavorite(product.id);
  }

  void _handleCategorySelect(String categoryName) {
    setState(() {
      if (_selectedCategory == categoryName) {
        _selectedCategory = null;
      } else {
        _selectedCategory = categoryName;
      }
    });
  }

  void _resetAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = null;
      _currentFilter = FeedFilter.initial();
    });
  }

  void _scrollToSection(GlobalKey sectionKey) {
    final targetContext = sectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildHomeTab() {
    final filteredList = _filteredProducts;

    return RefreshIndicator(
      onRefresh: _refreshCatalog,
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header
            HomeHeader(
              onNotificationTap: () => showNotificationCenterSheet(
                context,
                role: domain.UserRole.buyer,
                onOrdersTap: () => setState(() => _currentTabIndex = 3),
                onChatTap: () => setState(() => _currentTabIndex = 2),
              ),
              onProfileTap: () => setState(() => _currentTabIndex = 4),
            ),

            // 2. Promotional Carousel Banner
            PromoBanner(
              lowestPricePerKg: _lowestPricePerKg,
              isActive: _currentTabIndex == 0,
              onCheckSurplusTap: () {
                _resetAllFilters();
                _scrollToSection(_catalogSectionKey);
              },
              onExploreSurplusTap: () => _scrollToSection(_catalogSectionKey),
              onViewCategoriesTap: () => _scrollToSection(_categorySectionKey),
              onStartNowTap: () => _scrollToSection(_catalogSectionKey),
            ),

            // 3. Search Bar & Filter Button
            HomeSearchBar(
              controller: _searchController,
              hasActiveFilter: !_currentFilter.isDefault || _selectedCategory != null,
              onChanged: (_) => setState(() {}),
              onClear: () {
                _searchController.clear();
                setState(() {});
              },
              onFilterTap: _openFilterBottomSheet,
            ),
            const SizedBox(height: 6),

            // 4. Kategori Pakan Horizontal Section
            KeyedSubtree(
              key: _categorySectionKey,
              child: CategorySection(
                categories: DummyFeedData.categories,
                selectedCategory: _selectedCategory,
                categoryStockKg: _computeCategoryStockMap(),
                onCategorySelected: _handleCategorySelect,
                onSeeAllTap: _openFilterBottomSheet,
              ),
            ),
            const SizedBox(height: 8),

            // 5. Rekomendasi Terdekat Product Grid
            KeyedSubtree(
              key: _catalogSectionKey,
              child: ProductGridSection(
                products: filteredList,
                hasCatalogProducts: _allProducts.isNotEmpty,
                activeRadiusLabel: _currentFilter.radiusKm >= 900
                    ? 'Semua Radius'
                    : _currentFilter.radiusLabel,
                onFilterRadiusTap: _openFilterBottomSheet,
                onFavoriteToggle: _toggleFavorite,
                onResetFilter: _resetAllFilters,
                onRefreshCatalog: _refreshCatalog,
                onDetailTap: (product) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailPage(product: product),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleAccessGuard(
      requiredRole: domain.UserRole.buyer,
      featureLabel: 'Beranda Pembeli',
      child: Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: IndexedStack(
          index: _currentTabIndex,
          children: [
            _buildHomeTab(),
            CartPage(
              showBottomNav: false,
              onNavigateToHome: () {
                setState(() {
                  _currentTabIndex = 0;
                });
              },
            ),
            const ChatListPage(),
            const TransactionHistoryPage(),
            const BuyerProfilePage(),
          ],
        ),
      ),
      bottomNavigationBar: BuyerBottomNavBar(
        currentIndex: _currentTabIndex,
        onTap: (index) {
          setState(() {
            _currentTabIndex = index;
          });
        },
      ),
      ),
    );
  }
}
