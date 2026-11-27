import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/notifications/app_notification_manager.dart';
import 'package:foodrescue/core/notifications/notification_center_sheet.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/widgets/role_access_guard.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_list_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_pickup_confirmation_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';

class SellerDashboardPage extends StatefulWidget {
  final VoidCallback? onAddProductTap;
  final VoidCallback? onOrdersTap;
  final bool showAppBar;

  const SellerDashboardPage({
    super.key,
    this.onAddProductTap,
    this.onOrdersTap,
    this.showAppBar = false,
  });

  @override
  State<SellerDashboardPage> createState() => _SellerDashboardPageState();
}

class _SellerDashboardPageState extends State<SellerDashboardPage> {
  final SellerProfileManager _sellerManager = SellerProfileManager();
  final SellerProductManager _productManager = SellerProductManager();
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();
  final SellerChatManager _chatManager = SellerChatManager();
  final AppNotificationManager _notificationManager = AppNotificationManager();

  void _openAddProduct() {
    if (widget.onAddProductTap != null) {
      widget.onAddProductTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddEditProductPage()),
    );
  }

  void _openOrders() {
    if (widget.onOrdersTap != null) {
      widget.onOrdersTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SellerTransactionHistoryPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = AnimatedBuilder(
      animation: Listenable.merge([
        _sellerManager,
        _productManager,
        _transactionManager,
        _chatManager,
        _notificationManager,
      ]),
      builder: (context, _) {
        final profile = _sellerManager.profile;
        final unreadNotifications =
            _notificationManager.unreadCountForRole(domain.UserRole.seller);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (unreadNotifications > 0 || _chatManager.unreadCount > 0) ...[
                InkWell(
                  key: const Key('seller_dashboard_notification_banner'),
                  onTap: () => showNotificationCenterSheet(
                    context,
                    role: domain.UserRole.seller,
                    onOrdersTap: _openOrders,
                    onChatTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SellerChatListPage(),
                      ),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: Color(0xFF047857),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$unreadNotifications notifikasi aktivitas • ${_chatManager.unreadCount} pesan chat belum dibaca',
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF047857),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Header Profil Toko & Status Buka
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Color(0xFF047857),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  profile.storeName,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.neutralColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF047857),
                                size: 16,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            profile.storeAddress,
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Switch Buka / Tutup Toko
                    Column(
                      children: [
                        Transform.scale(
                          scale: 0.8,
                          child: Switch(
                            value: profile.isOpen,
                            activeThumbColor: const Color(0xFF047857),
                            onChanged: (_) =>
                                _sellerManager.toggleStoreOpenStatus(),
                          ),
                        ),
                        Text(
                          profile.isOpen ? 'Toko Buka' : 'Tutup',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: profile.isOpen
                                ? const Color(0xFF047857)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Banner Dampak Penyelamatan Makanan
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF047857), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Dampak Food Rescue Anda',
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Anda telah menyelamatkan ${_transactionManager.totalRescuedKg} Kg surplus pangan dari potensi terbuang.',
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 12,
                              color: Color(0xFFE2E8F0),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.eco_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Ringkasan Statistik Kartu (3 Kolom)
              Row(
                children: [
                  _buildStatCard(
                    title: 'Surplus Aktif',
                    value: '${_productManager.activeCount} Produk',
                    icon: Icons.inventory_2_outlined,
                    color: const Color(0xFF047857),
                    bgColor: const Color(0xFFDCFCE7),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Pesanan Selesai',
                    value: '${_transactionManager.completedCount} Selesai',
                    icon: Icons.shopping_bag_outlined,
                    color: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Pendapatan',
                    value: _transactionManager.formattedTotalNetIncome,
                    icon: Icons.account_balance_wallet_outlined,
                    color: const Color(0xFF0284C7),
                    bgColor: const Color(0xFFE0F2FE),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Metrik Lanjutan Penjual
              Row(
                children: [
                  _buildStatCard(
                    title: 'Total Produk',
                    value: '${_productManager.totalCount} Item',
                    icon: Icons.storefront_outlined,
                    color: const Color(0xFF0F766E),
                    bgColor: const Color(0xFFCCFBF1),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Stok Habis',
                    value: '${_productManager.outOfStockCount} Produk',
                    icon: Icons.production_quantity_limits_outlined,
                    color: const Color(0xFFDC2626),
                    bgColor: const Color(0xFFFEE2E2),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Chat Baru',
                    value: '${_chatManager.unreadCount} Pesan',
                    icon: Icons.chat_bubble_outline_rounded,
                    color: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFEDE9FE),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildStatCard(
                    title: 'Pesanan Masuk',
                    value: '${_transactionManager.incomingCount} Baru',
                    icon: Icons.inbox_outlined,
                    color: const Color(0xFF2563EB),
                    bgColor: const Color(0xFFDBEAFE),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Diproses',
                    value: '${_transactionManager.processingCount} Order',
                    icon: Icons.hourglass_bottom_rounded,
                    color: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    title: 'Siap Diambil',
                    value: '${_transactionManager.waitingPickupCount} Order',
                    icon: Icons.qr_code_2_rounded,
                    color: const Color(0xFF047857),
                    bgColor: const Color(0xFFDCFCE7),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Aksi Cepat Penjual
              const Text(
                'Aksi Cepat',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.neutralColor,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _openAddProduct,
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                        label: const Text(
                          'Upload Surplus',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF047857),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final waiting =
                              _transactionManager.getFiltered('Perlu Diambil');
                          if (waiting.isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SellerPickupConfirmationPage(
                                    order: waiting.first),
                              ),
                            );
                          } else {
                            _openOrders();
                          }
                        },
                        icon:
                            const Icon(Icons.qr_code_scanner_rounded, size: 18),
                        label: const Text(
                          'Scan QR Pesanan',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_transactionManager.incomingCount > 0) ...[
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SellerIncomingOrderPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_active_rounded,
                            color: Color(0xFF1E3A8A)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${_transactionManager.incomingCount} Pesanan Masuk Menunggu Konfirmasi',
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: Color(0xFF1E3A8A)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Pesanan Menunggu Pengambilan
              if (_transactionManager.waitingPickupCount > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Pesanan Menunggu Pengambilan',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _openOrders,
                      child: const Text(
                        'Lihat Semua',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._transactionManager
                    .getFiltered('Perlu Diambil')
                    .take(2)
                    .map((order) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    order.id,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.neutralColor,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'SIAP DIAMBIL',
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${order.buyerName} • ${order.formattedItemAndWeight}',
                                style: const TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 12.5,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 38,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            SellerPickupConfirmationPage(
                                                order: order),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Konfirmasi Diambil',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF047857),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 24),

              // Daftar Surplus Aktif
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Surplus Makanan Aktif',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.neutralColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openAddProduct,
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_productManager.products.where((p) => p.status != 'Nonaktif').isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Text(
                    'Belum ada produk aktif. Klik Upload Surplus untuk menambahkan.',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ..._productManager.products
                    .where((p) => p.status != 'Nonaktif')
                    .take(3)
                    .map((product) {
                  final isUrgent = product.status == 'Hampir habis' ||
                      (product.maxStockKg > 0 && product.maxStockKg <= 2);
                  final isOut = product.maxStockKg == 0 || product.status == 'Stok Habis';
                  final statusColor = isOut
                      ? const Color(0xFF64748B)
                      : isUrgent
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF047857);
                  final statusBgColor = isOut
                      ? const Color(0xFFF1F5F9)
                      : isUrgent
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFDCFCE7);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: _openAddProduct,
                      borderRadius: BorderRadius.circular(14),
                      child: _buildSurplusItem(
                        name: product.name,
                        category: product.category,
                        stock: '${product.maxStockKg} Kg tersedia',
                        price: 'Rp ${product.price} /Kg',
                        time: product.operatingHours,
                        status: product.status,
                        statusColor: statusColor,
                        statusBgColor: statusBgColor,
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    return RoleAccessGuard(
      requiredRole: domain.UserRole.seller,
      featureLabel: 'Dashboard Penjual',
      child: widget.showAppBar
          ? Scaffold(
              backgroundColor: AppTheme.backgroundColor,
              appBar: AppBar(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.neutralColor,
                elevation: 0,
                title: const Text(
                  'Ringkasan Dashboard Penjual',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              body: SafeArea(child: content),
            )
          : content,
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.neutralColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 10.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurplusItem({
    required String name,
    required String category,
    required String stock,
    required String price,
    required String time,
    required String status,
    required Color statusColor,
    required Color statusBgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: Color(0xFF047857),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$category • $stock • $price',
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
