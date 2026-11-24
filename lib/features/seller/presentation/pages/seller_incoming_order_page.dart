import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'seller_pickup_confirmation_page.dart';

class SellerIncomingOrderPage extends StatefulWidget {
  final SellerTransactionModel? order;

  const SellerIncomingOrderPage({
    super.key,
    this.order,
  });

  @override
  State<SellerIncomingOrderPage> createState() => _SellerIncomingOrderPageState();
}

class _SellerIncomingOrderPageState extends State<SellerIncomingOrderPage> {
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();
  late SellerTransactionModel _currentOrder;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order ?? _transactionManager.defaultIncomingOrder;
  }

  void _confirmOrder() {
    _transactionManager.confirmOrder(_currentOrder.id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerPickupConfirmationPage(
          order: _currentOrder.copyWith(
            status: SellerTransactionStatus.menungguPengambilan,
          ),
        ),
      ),
    );
  }

  void _rejectOrder() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Tolak Pesanan?',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: AppTheme.neutralColor,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menolak pesanan ${_currentOrder.id} dari ${_currentOrder.buyerName}?',
          style: const TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 13,
            color: Color(0xFF64748B),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _transactionManager.cancelTransaction(
                _currentOrder.id,
                reason: 'Ditolak oleh penjual',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Pesanan ${_currentOrder.id} telah ditolak'),
                  backgroundColor: const Color(0xFFC51B1B),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC51B1B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Tolak',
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

  Widget _buildInfoRow(String label, String value, {bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isGreen ? const Color(0xFF047857) : AppTheme.neutralColor,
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pesanan Masuk',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF047857),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Notice Box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE0E7FF)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            color: Color(0xFF1E3A8A),
                            size: 22,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pesanan baru masuk',
                                  style: TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tinjau detail pesanan dan konfirmasi sebelum menyiapkannya.',
                                  style: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Detail Pesanan Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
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
                          // Header Card
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Detail pesanan',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.neutralColor,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'MENUNGGU KONFIRMASI',
                                  style: TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: Color(0xFFF1F5F9), height: 22),

                          // Product Item Row
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: Image.asset(
                                    _currentOrder.imageAsset ??
                                        'assets/images/vegetables.png',
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Container(
                                      color: const Color(0xFFDCFCE7),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        color: Color(0xFF047857),
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _currentOrder.productName,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.neutralColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Total Pengambilan ${_currentOrder.weightKg} Kg',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.bodyFontFamily,
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Rp${_currentOrder.price}',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: Color(0xFFF1F5F9), height: 22),

                          // Info Rows
                          _buildInfoRow(
                              'Nomor pesanan', _currentOrder.id, isGreen: true),
                          _buildInfoRow(
                              'Waktu pesanan', _currentOrder.orderTime),
                          _buildInfoRow(
                              'Pelanggan', _currentOrder.buyerName),
                          _buildInfoRow('Metode pengambilan',
                              _currentOrder.pickupMethod),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _confirmOrder,
                      icon: const Icon(Icons.check_circle_outline_rounded,
                          color: Colors.white, size: 18),
                      label: const Text(
                        'Konfirmasi Pesanan',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF047857),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _rejectOrder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC51B1B),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Tolak Pesanan',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
