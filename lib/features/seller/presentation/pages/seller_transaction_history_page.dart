import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_qr_scanner_page.dart';
import 'package:foodrescue/features/seller/presentation/widgets/seller_transaction_card.dart';

class SellerTransactionHistoryPage extends StatefulWidget {
  const SellerTransactionHistoryPage({super.key});

  @override
  State<SellerTransactionHistoryPage> createState() =>
      _SellerTransactionHistoryPageState();
}

class _SellerTransactionHistoryPageState
    extends State<SellerTransactionHistoryPage> {
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();
  final SellerProfileManager _profileManager = SellerProfileManager();

  String _selectedFilter = 'Semua';

  void _showScanPlaceholderDialog() {
    final readyOrders = _transactionManager.transactions
        .where((t) => t.status == SellerTransactionStatus.menungguPengambilan)
        .toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF047857)),
            SizedBox(width: 8),
            Text(
              'Scan PIN / QR',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.neutralColor,
              ),
            ),
          ],
        ),
        content: Text(
          readyOrders.isNotEmpty
              ? 'Fitur Scan PIN/QR siap digunakan untuk memvalidasi QR pembeli saat pengambilan kantong pangan (${readyOrders.length} pesanan siap diambil).'
              : 'Fitur Scan PIN/QR siap digunakan untuk memvalidasi QR pembeli saat pengambilan kantong pangan.',
          style: const TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 13,
            color: Color(0xFF64748B),
            height: 1.45,
          ),
        ),
        actions: [
          if (readyOrders.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SellerQrScannerPage(order: readyOrders.first),
                  ),
                );
              },
              child: const Text(
                'Buka Scanner',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF047857),
                ),
              ),
            ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Tutup',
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

  Widget _buildTopHeader() {
    return ListenableBuilder(
      listenable: _profileManager,
      builder: (context, _) {
        final profile = _profileManager.profile;
        final isStoreOpen = profile.isStoreOpen;

        return Row(
          children: [
            // Logo FoodRescue
            Image.asset(
              'assets/images/logo.png',
              width: 38,
              height: 38,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF047857),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.eco_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 10),

            // Location Dropdown Pill
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: Color(0xFF047857)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'AREA PAKAN',
                            style: TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF64748B),
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            profile.storeAddress.trim().isNotEmpty
                                ? (profile.storeAddress.contains(',')
                                    ? profile.storeAddress
                                        .split(',')
                                        .last
                                        .trim()
                                    : profile.storeAddress.trim())
                                : 'Bandar Lampung',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.neutralColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 14, color: Color(0xFF64748B)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Store Status Toggle Pill (Buka / Tutup)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  _profileManager.toggleStoreStatus();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _profileManager.profile.isStoreOpen
                            ? 'Toko sekarang dibuka untuk pesanan baru'
                            : 'Toko telah ditutup sementara',
                      ),
                      backgroundColor: _profileManager.profile.isStoreOpen
                          ? const Color(0xFF047857)
                          : const Color(0xFFB91C1C),
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isStoreOpen
                        ? const Color(0xFF064E3B)
                        : const Color(0xFFB91C1C),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.storefront_rounded,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        isStoreOpen ? 'Buka' : 'Tutup',
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Bell with Dynamic Incoming Order Dot
            ListenableBuilder(
              listenable: _transactionManager,
              builder: (context, _) {
                final hasIncoming = _transactionManager.incomingCount > 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SellerIncomingOrderPage(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.notifications_none_rounded,
                          color: Color(0xFF334155), size: 22),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    if (hasIncoming)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(width: 8),

            // Seller Avatar
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFFDCFCE7),
              child: const Icon(Icons.person_rounded,
                  color: Color(0xFF047857), size: 18),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryBanner() {
    return ListenableBuilder(
      listenable: _transactionManager,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF047857),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF047857).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dampak Lingkungan Pill
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.eco_rounded, size: 13, color: Colors.white),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Dampak Lingkungan Toko',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Scan PIN / QR Button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _showScanPlaceholderDialog,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFBBF7D0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.qr_code_scanner_rounded,
                                size: 14, color: Color(0xFF064E3B)),
                            SizedBox(width: 4),
                            Text(
                              'Scan PIN / QR',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF064E3B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2 Stats Cards
              Row(
                children: [
                  // Left Card: Pangan Diselamatkan
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pangan Diselamatkan',
                            style: TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 11,
                              color: Color(0xFFD1FAE5),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_transactionManager.totalRescuedKg} Kilogram',
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Right Card: Pendapatan Bersih
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pendapatan Bersih',
                            style: TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 11,
                              color: Color(0xFFD1FAE5),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _transactionManager.formattedTotalNetIncome,
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                _transactionManager.completedCount > 0 &&
                                        _transactionManager.totalNetIncome > 0
                                    ? Icons.trending_up_rounded
                                    : Icons.info_outline_rounded,
                                size: 13,
                                color: const Color(0xFF6EE7B7),
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  _transactionManager.completedCount > 0 &&
                                          _transactionManager.totalNetIncome > 0
                                      ? '+18% Minggu ini'
                                      : 'Belum ada transaksi selesai',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF6EE7B7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChips() {
    return ListenableBuilder(
      listenable: _transactionManager,
      builder: (context, _) {
        final waitingCount = _transactionManager.waitingPickupCount;
        final processingCount = _transactionManager.processingCount;
        final completedCount = _transactionManager.completedCount;

        final filters = [
          {'label': 'Semua', 'badge': null, 'badgeColor': null},
          {
            'label': 'Diproses',
            'badge': processingCount > 0 ? '$processingCount' : null,
            'badgeColor': const Color(0xFF0284C7),
          },
          {
            'label': 'Perlu Diambil',
            'badge': '$waitingCount',
            'badgeColor': const Color(0xFF991B1B)
          },
          {
            'label': 'Selesai',
            'badge': '$completedCount',
            'badgeColor': const Color(0xFF64748B)
          },
          {'label': 'Dibatalkan', 'badge': null, 'badgeColor': null},
        ];

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((f) {
              final label = f['label'] as String;
              final badge = f['badge'] as String?;
              final badgeColor = f['badgeColor'] as Color?;
              final isSelected = _selectedFilter == label;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedFilter = label;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF047857)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF047857)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.25)
                                    : (badgeColor ?? const Color(0xFF64748B)),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
                                style: const TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 32,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada transaksi',
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tidak ada data transaksi pada kategori "$_selectedFilter".',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 12.5,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFF047857),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lightbulb_outline_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tips Penjual Cepat',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Pastikan scan barcode pembeli sebelum menyerahkan kantong pangan.',
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _transactionManager,
          builder: (context, _) {
            final transactions =
                _transactionManager.getFiltered(_selectedFilter);

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopHeader(),
                  const SizedBox(height: 14),
                  _buildSummaryBanner(),
                  if (_transactionManager.incomingCount > 0) ...[
                    const SizedBox(height: 12),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFC7D2FE)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.notifications_active_outlined,
                                size: 18, color: Color(0xFF1E3A8A)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_transactionManager.incomingCount} Pesanan Menunggu Konfirmasi',
                                style: const TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E3A8A),
                                ),
                              ),
                            ),
                            const Text(
                              'Tinjau',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF047857),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: Color(0xFF047857)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildFilterChips(),
                  const SizedBox(height: 14),
                  if (transactions.isEmpty)
                    _buildEmptyState()
                  else
                    ...transactions.map(
                      (tx) => SellerTransactionCard(
                        transaction: tx,
                        onStatusChanged: () => setState(() {}),
                      ),
                    ),
                  const SizedBox(height: 8),
                  _buildTipsCard(),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
