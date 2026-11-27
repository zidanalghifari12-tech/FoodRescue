import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/widgets/seller_product_card.dart';

class SellerProductsPage extends StatefulWidget {
  const SellerProductsPage({super.key});

  @override
  State<SellerProductsPage> createState() => _SellerProductsPageState();
}

class _SellerProductsPageState extends State<SellerProductsPage> {
  final SellerProductManager _productManager = SellerProductManager();
  final SellerProfileManager _profileManager = SellerProfileManager();
  final TextEditingController _searchController = TextEditingController();

  String _currentFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToAddProduct() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddEditProductPage(),
      ),
    );
  }

  void _navigateToEditProduct(FeedProduct product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddEditProductPage(product: product),
      ),
    );
  }

  void _handleDuplicate(FeedProduct product) {
    final duplicated = _productManager.duplicateProduct(product.id);
    if (duplicated != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Produk "${product.name}" berhasil diduplikasi!'),
          backgroundColor: const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _handleToggleActive(FeedProduct product) {
    _productManager.toggleActiveStatus(product.id);
    final isNowActive = product.status == 'Nonaktif';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isNowActive
              ? 'Produk "${product.name}" sekarang aktif di katalog.'
              : 'Produk "${product.name}" telah dinonaktifkan.',
        ),
        backgroundColor: const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleDelete(FeedProduct product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Produk Surplus?',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: AppTheme.neutralColor,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${product.name}" dari daftar katalog toko Anda?',
          style: const TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _productManager.deleteProduct(product.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Produk "${product.name}" berhasil dihapus.'),
                  backgroundColor: const Color(0xFFDC2626),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Hapus',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickUpdateStockSheet(FeedProduct product) {
    int tempStock = product.maxStockKg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Update Stok Produk',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  product.name,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 13,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 18),

                // Stepper Stok (+ / -)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Jumlah Tersedia (Kg)',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.neutralColor,
                        ),
                      ),
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              if (tempStock > 0) {
                                setSheetState(() {
                                  tempStock--;
                                });
                              }
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.remove_rounded,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            '$tempStock',
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.neutralColor,
                            ),
                          ),
                          const SizedBox(width: 14),
                          InkWell(
                            onTap: () {
                              setSheetState(() {
                                tempStock++;
                              });
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Tombol Shortcut Cepat
                Row(
                  children: [
                    _buildQuickStockChip(
                      label: 'Set Habis (0)',
                      onTap: () => setSheetState(() => tempStock = 0),
                      color: const Color(0xFFFEE2E2),
                      textColor: const Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 8),
                    _buildQuickStockChip(
                      label: '+5 Kg',
                      onTap: () => setSheetState(() => tempStock += 5),
                      color: const Color(0xFFDCFCE7),
                      textColor: const Color(0xFF047857),
                    ),
                    const SizedBox(width: 8),
                    _buildQuickStockChip(
                      label: '+10 Kg',
                      onTap: () => setSheetState(() => tempStock += 10),
                      color: const Color(0xFFDCFCE7),
                      textColor: const Color(0xFF047857),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Tombol Simpan
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      _productManager.updateStock(product.id, tempStock);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Stok "${product.name}" berhasil diubah menjadi $tempStock Kg',
                          ),
                          backgroundColor: const Color(0xFF047857),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF047857),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Simpan Stok',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickStockChip({
    required String label,
    required VoidCallback onTap,
    required Color color,
    required Color textColor,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
  }) {
    final isSelected = _currentFilter == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF047857) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCustomHeader() {
    return AnimatedBuilder(
      animation: _profileManager,
      builder: (context, _) {
        final profile = _profileManager.profile;
        final isOpen = profile.isOpen;

        return Row(
          children: [
            // Logo FoodRescue Hijau
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: Color(0xFF047857),
                size: 20,
              ),
            ),
            const SizedBox(width: 8),

            // Area Pakan Chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: Color(0xFF047857),
                    size: 15,
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'AREA PAKAN',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                          height: 1.1,
                        ),
                      ),
                      Text(
                        profile.storeAddress.trim().isNotEmpty
                            ? (profile.storeAddress.contains(',')
                                ? profile.storeAddress.split(',').last.trim()
                                : profile.storeAddress.trim())
                            : 'Bandar Lampung',
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF64748B),
                    size: 16,
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Tombol Status Buka / Tutup
            InkWell(
              onTap: () {
                _profileManager.toggleStoreOpenStatus();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _profileManager.profile.isOpen
                          ? 'Status Toko sekarang BUKA dan menerima pesanan pakan.'
                          : 'Status Toko sekarang TUTUP sementara.',
                    ),
                    backgroundColor: _profileManager.profile.isOpen
                        ? const Color(0xFF047857)
                        : const Color(0xFFC51B1B),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isOpen
                      ? const Color(0xFF047857)
                      : const Color(0xFFC51B1B),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isOpen ? 'Buka' : 'Tutup',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Icon Bell Notifikasi dengan Red Dot dinamis
            ListenableBuilder(
              listenable: SellerTransactionManager(),
              builder: (context, _) {
                final hasIncoming = SellerTransactionManager().incomingCount > 0;
                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SellerIncomingOrderPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppTheme.neutralColor,
                          size: 21,
                        ),
                      ),
                      if (hasIncoming)
                        Positioned(
                          top: 5,
                          right: 5,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFFDC2626),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 8),

            // Profile Thumbnail Avatar
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF3C7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Color(0xFFD97706),
                size: 18,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 36,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak Ada Produk Ditemukan',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.neutralColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Belum ada pakan surplus yang sesuai dengan filter atau kata kunci pencarian Anda.',
              style: TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 12.5,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _navigateToAddProduct,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Tambah Produk Baru',
                style: TextStyle(fontFamily: AppTheme.headingFontFamily),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF047857),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _productManager,
          builder: (context, _) {
            final filteredProducts = _productManager.getFilteredProducts(
              filter: _currentFilter,
              query: _searchController.text,
            );

            return RefreshIndicator(
              onRefresh: () async {
                setState(() {});
              },
              color: const Color(0xFF047857),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                children: [
                  // 1. Top Header Bar (Area Pakan, Status Toko Buka/Tutup, Notifikasi, Avatar)
                  _buildTopCustomHeader(),
                  const SizedBox(height: 14),

                  // 2. Banner Promo "Ada sisa untuk sore? Unggah segera..." + Tombol "+ Jual"
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF064E3B),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF064E3B).withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.bakery_dining_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Ada sisa untuk sore?',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Unggah segera sebelum lewat waktu',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 11,
                                  color: Color(0xFFDCFCE7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Tombol "+ Jual"
                        ElevatedButton(
                          onPressed: _navigateToAddProduct,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF064E3B),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: Color(0xFF064E3B),
                              ),
                              SizedBox(width: 2),
                              Text(
                                'Jual',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF064E3B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Search Bar Pakan Saya
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13.5,
                        color: AppTheme.neutralColor,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari produk surplus saya...',
                        hintStyle: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: Color(0xFF94A3B8),
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Color(0xFF94A3B8),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4. Filter Chips Row: "Semua 8", "Aktif 5", "Stok Habis 2"
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: 'Semua',
                          count: _productManager.totalCount,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Aktif',
                          count: _productManager.activeCount,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: 'Stok Habis',
                          count: _productManager.outOfStockCount,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 5. Daftar Produk Penjual
                  if (filteredProducts.isEmpty)
                    _buildEmptyState()
                  else
                    ...List.generate(filteredProducts.length, (index) {
                      final product = filteredProducts[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: SellerProductCard(
                          product: product,
                          onEdit: () => _navigateToEditProduct(product),
                          onDuplicate: () => _handleDuplicate(product),
                          onToggleActive: () => _handleToggleActive(product),
                          onDelete: () => _handleDelete(product),
                          onUpdateStockTap: () =>
                              _showQuickUpdateStockSheet(product),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
