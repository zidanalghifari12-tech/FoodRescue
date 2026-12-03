import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'seller_order_completed_page.dart';
import 'seller_qr_scanner_page.dart';

class SellerPickupConfirmationPage extends StatefulWidget {
  final SellerTransactionModel order;

  const SellerPickupConfirmationPage({
    super.key,
    required this.order,
  });

  @override
  State<SellerPickupConfirmationPage> createState() =>
      _SellerPickupConfirmationPageState();
}

class _SellerPickupConfirmationPageState
    extends State<SellerPickupConfirmationPage> {
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();

  void _navigateToScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerQrScannerPage(order: widget.order),
      ),
    );
  }

  void _completeOrder({String? verificationToken}) {
    final liveOrder = _transactionManager.getOrderById(widget.order.id);
    if (liveOrder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pesanan ${widget.order.id} tidak ditemukan atau bukan milik toko ini.',
          ),
          backgroundColor: const Color(0xFFC51B1B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (liveOrder.status != SellerTransactionStatus.menungguPengambilan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            liveOrder.status == SellerTransactionStatus.dibatalkan
                ? 'Pesanan ${widget.order.id} telah dibatalkan dan tidak dapat dikonfirmasi.'
                : liveOrder.status == SellerTransactionStatus.selesai
                    ? 'Pesanan ${widget.order.id} sudah diselesaikan sebelumnya.'
                    : 'Pesanan ${widget.order.id} belum berstatus Siap Diambil.',
          ),
          backgroundColor: const Color(0xFFC51B1B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final completedAt = DateTime.now();
    final success = _transactionManager.confirmPickup(
      widget.order.id,
      verificationToken: verificationToken,
      completedAt: completedAt,
    );
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pesanan ${widget.order.id} tidak dapat diproses ulang.',
          ),
          backgroundColor: const Color(0xFFC51B1B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final completedOrder =
        _transactionManager.getOrderById(widget.order.id) ??
            widget.order.copyWith(
              status: SellerTransactionStatus.selesai,
              pickupTime: OrderLifecycleService.formatTimestamp(completedAt),
            );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pesanan ${widget.order.id} berhasil diselesaikan!'),
        backgroundColor: const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SellerOrderCompletedPage(order: completedOrder),
      ),
    );
  }

  void _showManualCodeDialog() {
    final controller = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Masukkan Kode Pengambilan',
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.neutralColor,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Minta token pickup dari pembeli untuk pesanan ${widget.order.id}:',
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  hintText: 'Contoh: FRP-XXXX-XXXX',
                  prefixIcon: const Icon(Icons.qr_code_rounded,
                      color: Color(0xFF047857)),
                ),
                onChanged: (_) {
                  if (errorMessage != null) {
                    setDialogState(() => errorMessage = null);
                  }
                },
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMessage!,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12,
                    color: Color(0xFFEF4444),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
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
                final input = controller.text.trim();
                final res = _transactionManager.validateManualCodeForOrder(
                  manualCode: input,
                  targetOrderId: widget.order.id,
                  currentOrder: widget.order,
                );

                if (res.isValid) {
                  Navigator.pop(ctx);
                  _completeOrder(
                    verificationToken: res.matchedOrder?.pickupToken ?? input,
                  );
                } else {
                  setDialogState(() {
                    errorMessage = res.message;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF047857),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Verifikasi & Selesai',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E7FF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF047857),
            size: 22,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verifikasi sebelum serah terima',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Minta pelanggan menunjukkan QR pengambilan, lalu pindai untuk menyelesaikan pesanan.',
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
    );
  }

  Widget _buildScannerIdleCard() {
    return Container(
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
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pindai QR pelanggan',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.neutralColor,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF047857),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'Kamera aktif',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // QR Display Box
          Container(
            width: double.infinity,
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF047857), width: 2),
                ),
                child: const Center(
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    size: 96,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Posisikan QR di dalam bingkai untuk memindai',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 11.5,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetailCard() {
    return Container(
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
          // Header Row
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.order.status.label.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Color(0xFFF1F5F9), height: 22),

          // Product Row
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Image.asset(
                    widget.order.imageAsset ?? 'assets/images/vegetables.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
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
                      widget.order.productName,
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total Pengambilan ${widget.order.weightKg}Kg • ${widget.order.buyerName}',
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                widget.order.formattedPrice,
                style: const TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF047857),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Bottom Info Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kode pengambilan',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                widget.order.id,
                style: const TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF047857),
                ),
              ),
            ],
          ),
          if (widget.order.pickupTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Batas waktu',
                  style: TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                Text(
                  widget.order.pickupTime,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ],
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
          'Konfirmasi Pengambilan',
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
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopNotice(),
                    const SizedBox(height: 14),
                    _buildScannerIdleCard(),
                    const SizedBox(height: 14),
                    _buildOrderDetailCard(),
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
                      onPressed: _navigateToScanner,
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Mulai Pindai QR',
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
                      onPressed: _showManualCodeDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEEF2FF),
                        foregroundColor: const Color(0xFF0F172A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Masukkan kode secara manual',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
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
