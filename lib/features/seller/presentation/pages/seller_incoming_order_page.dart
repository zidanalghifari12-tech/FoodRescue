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
  State<SellerIncomingOrderPage> createState() =>
      _SellerIncomingOrderPageState();
}

class _SellerIncomingOrderPageState extends State<SellerIncomingOrderPage> {
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();

  List<SellerTransactionModel> _resolveIncomingOrders() {
    final repoOrders = _transactionManager.incomingOrders;
    if (widget.order == null) {
      return repoOrders;
    }
    final livePassed = _transactionManager.getOrderById(widget.order!.id);
    if (livePassed != null &&
        livePassed.status == SellerTransactionStatus.menungguKonfirmasi) {
      final others = repoOrders.where((o) => o.id != livePassed.id);
      return [livePassed, ...others];
    }
    if (repoOrders.isNotEmpty) {
      return repoOrders;
    }
    if (widget.order!.status == SellerTransactionStatus.menungguKonfirmasi &&
        _transactionManager.getOrderById(widget.order!.id) == null) {
      return [widget.order!];
    }
    return const [];
  }

  void _acceptToProcessing(SellerTransactionModel order) {
    final accepted = _transactionManager.acceptOrder(order.id);
    if (!accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pesanan ${order.id} tidak dapat diproses lagi.'),
          backgroundColor: const Color(0xFFC51B1B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pesanan ${order.id} diterima & sedang diproses.'),
        backgroundColor: const Color(0xFF0284C7),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmOrder(SellerTransactionModel order) {
    final confirmed = _transactionManager.confirmOrder(order.id);
    final updatedOrder = _transactionManager.getOrderById(order.id) ??
        order.copyWith(status: SellerTransactionStatus.menungguPengambilan);
    if (!confirmed &&
        _transactionManager.getOrderById(order.id) != null &&
        updatedOrder.status.isTerminal) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pesanan ${order.id} tidak dapat dikonfirmasi lagi.'),
          backgroundColor: const Color(0xFFC51B1B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerPickupConfirmationPage(
          order: updatedOrder,
        ),
      ),
    );
  }

  void _rejectOrder(SellerTransactionModel order, int remainingBeforeReject) {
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
          'Apakah Anda yakin ingin menolak pesanan ${order.id} dari ${order.buyerName}?',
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
                order.id,
                reason: 'Ditolak oleh penjual',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Pesanan ${order.id} telah ditolak'),
                  backgroundColor: const Color(0xFFC51B1B),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              if (remainingBeforeReject <= 1 && Navigator.canPop(context)) {
                Navigator.pop(context);
              }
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
      padding: const EdgeInsets.symmetric(vertical: 5.0),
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color:
                    isGreen ? const Color(0xFF047857) : AppTheme.neutralColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItemsSection(SellerTransactionModel order) {
    if (order.items.length <= 1) {
      return Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Image.asset(
                order.imageAsset ?? 'assets/images/vegetables.png',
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
                  order.productName,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Total Pengambilan ${order.weightKg} Kg',
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  order.formattedPrice,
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
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...order.items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: Color(0xFF047857),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                      ),
                      Text(
                        '${item.quantity} ${item.priceUnit == '/Sisir' ? 'Sisir' : 'Kg'} · Rp${item.subtotal}',
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          'Total ${order.items.length} produk (${order.weightKg} Kg) · ${order.formattedPrice}',
          style: const TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF047857),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingOrderCard(
    SellerTransactionModel order,
    int totalCount, {
    bool showCardActions = true,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          _buildOrderItemsSection(order),
          const Divider(color: Color(0xFFF1F5F9), height: 22),
          _buildInfoRow('Nomor pesanan', order.id, isGreen: true),
          _buildInfoRow(
            'Waktu pesanan',
            order.orderTime.isNotEmpty ? order.orderTime : order.pickupTime,
          ),
          _buildInfoRow('Pelanggan', order.buyerName),
          _buildInfoRow('Metode pengambilan', order.pickupMethod),
          _buildInfoRow('Pembayaran', order.paymentMethod.label),
          if (order.notes != null && order.notes!.trim().isNotEmpty)
            _buildInfoRow('Catatan', order.notes!),
          if (showCardActions) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _acceptToProcessing(order),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF0284C7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Proses',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _confirmOrder(order),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF047857),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Konfirmasi',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _rejectOrder(order, totalCount),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC51B1B),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Tolak',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyIncomingState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 56,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada pesanan baru masuk',
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Semua pesanan menunggu konfirmasi sudah ditinjau.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 12.5,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _transactionManager,
      builder: (context, _) {
        final incomingOrders = _resolveIncomingOrders();
        final isSingleOrder = incomingOrders.length == 1;
        final singleOrder = isSingleOrder ? incomingOrders.first : null;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded,
                  color: Color(0xFF0F172A)),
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
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE0E7FF)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                color: Color(0xFF1E3A8A),
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      incomingOrders.length > 1
                                          ? '${incomingOrders.length} pesanan baru masuk'
                                          : 'Pesanan baru masuk',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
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
                        if (incomingOrders.isEmpty)
                          _buildEmptyIncomingState()
                        else if (isSingleOrder)
                          _buildIncomingOrderCard(
                            singleOrder!,
                            incomingOrders.length,
                            showCardActions: false,
                          )
                        else
                          ...incomingOrders.map(
                            (ord) => _buildIncomingOrderCard(
                              ord,
                              incomingOrders.length,
                              showCardActions: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (isSingleOrder)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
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
                            onPressed: () => _confirmOrder(singleOrder!),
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
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: OutlinedButton(
                                  onPressed: () =>
                                      _acceptToProcessing(singleOrder!),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: Color(0xFF0284C7)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                  ),
                                  child: const Text(
                                    'Proses Pesanan',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0284C7),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: () => _rejectOrder(
                                    singleOrder!,
                                    incomingOrders.length,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFC51B1B),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                  ),
                                  child: const Text(
                                    'Tolak Pesanan',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
