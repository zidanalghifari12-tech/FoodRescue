import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'seller_order_completed_page.dart';

class SellerQrScannerPage extends StatefulWidget {
  final SellerTransactionModel order;

  /// Parameter opsional untuk pengujian otomatis (headless/widget test)
  final String? testSimulatedQrCode;
  final bool autoVerifyForTest;

  const SellerQrScannerPage({
    super.key,
    required this.order,
    this.testSimulatedQrCode,
    this.autoVerifyForTest = false,
  });

  @override
  State<SellerQrScannerPage> createState() => _SellerQrScannerPageState();
}

class _SellerQrScannerPageState extends State<SellerQrScannerPage> {
  final SellerTransactionManager _transactionManager =
      SellerTransactionManager();
  late final MobileScannerController _scannerController;

  bool _isTorchOn = false;
  bool _isVerified = false;
  bool _isProcessing = false;
  bool _isConfirmDialogOpen = false;
  String? _errorMessage;
  String? _successMessage;
  String? _verifiedToken;
  bool _cameraPermissionDenied = false;

  Future<void> _pauseScannerSafely() async {
    try {
      await _scannerController.stop();
    } catch (_) {}
  }

  Future<void> _resumeScannerSafely() async {
    try {
      await _scannerController.start();
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.noDuplicates,
      torchEnabled: false,
    );

    if (widget.autoVerifyForTest) {
      _processScannedCode(
        widget.testSimulatedQrCode ?? widget.order.qrPayload,
      );
    } else if (widget.testSimulatedQrCode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _processScannedCode(widget.testSimulatedQrCode!);
        }
      });
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _toggleTorch() async {
    try {
      await _scannerController.toggleTorch();
      if (mounted) {
        setState(() {
          _isTorchOn = !_isTorchOn;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isTorchOn = !_isTorchOn;
        });
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing || _isVerified || _isConfirmDialogOpen) return;

    final barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final code = barcode.rawValue;
      if (code != null && code.trim().isNotEmpty) {
        _processScannedCode(code);
        break;
      }
    }
  }

  void _processScannedCode(String rawCode) {
    setState(() {
      _isProcessing = true;
    });

    final result = _transactionManager.validateQrForOrder(
      qrCode: rawCode,
      targetOrderId: widget.order.id,
      currentOrder: widget.order,
    );

    setState(() {
      _isProcessing = false;
      if (result.isValid) {
        _isVerified = true;
        _verifiedToken = result.matchedOrder?.pickupToken;
        _errorMessage = null;
        _successMessage = result.message;
      } else {
        _isVerified = false;
        _verifiedToken = null;
        _errorMessage = result.message;
        _successMessage = null;
      }
    });

    if (result.isValid) {
      _pauseScannerSafely();
    }
  }

  void _resetScan() {
    setState(() {
      _isVerified = false;
      _isConfirmDialogOpen = false;
      _errorMessage = null;
      _successMessage = null;
      _verifiedToken = null;
      _isProcessing = false;
    });
    _resumeScannerSafely();
  }

  void _showManualCodeDialog() {
    final controller = TextEditingController();
    String? dialogError;
    _pauseScannerSafely();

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
                  if (dialogError != null) {
                    setDialogState(() => dialogError = null);
                  }
                },
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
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
                  setState(() {
                    _isVerified = true;
                    _verifiedToken = res.matchedOrder?.pickupToken ?? input;
                    _errorMessage = null;
                    _successMessage = 'Kode Manual Berhasil Diverifikasi';
                  });
                  _pauseScannerSafely();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Kode $input cocok dengan pesanan!'),
                      backgroundColor: const Color(0xFF047857),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  setDialogState(() {
                    dialogError = res.message;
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
                'Verifikasi Kode',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted && !_isVerified && !_isConfirmDialogOpen) {
        _resumeScannerSafely();
      }
    });
  }

  void _showConfirmCompletionDialog() {
    if (_isConfirmDialogOpen) return;
    _isConfirmDialogOpen = true;
    _pauseScannerSafely();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Konfirmasi Pesanan Diambil',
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
              'Pastikan surplus pakan telah diserahkan langsung kepada pembeli:\n\n'
              '• Pesanan: ${widget.order.id}\n'
              '• Pembeli: ${widget.order.buyerName}\n'
              '• Produk: ${widget.order.formattedItemAndWeight}\n'
              '• Total: ${widget.order.formattedPrice}\n\n'
              'Setelah dikonfirmasi, status pesanan akan menjadi Selesai.',
              style: const TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 13,
                color: Color(0xFF475569),
                height: 1.45,
              ),
            ),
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
              Navigator.pop(ctx);
              _finalizeOrder();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF047857),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Konfirmasi Selesai',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ).whenComplete(() {
      if (mounted) {
        _isConfirmDialogOpen = false;
        if (!_isVerified) {
          _resumeScannerSafely();
        }
      }
    });
  }

  void _finalizeOrder() {
    final liveOrder = _transactionManager.getOrderById(widget.order.id);
    if (liveOrder == null ||
        liveOrder.status != SellerTransactionStatus.menungguPengambilan) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            liveOrder == null
                ? 'Pesanan ${widget.order.id} tidak ditemukan.'
                : liveOrder.status == SellerTransactionStatus.dibatalkan
                    ? 'Pesanan ${widget.order.id} sudah dibatalkan.'
                    : liveOrder.status == SellerTransactionStatus.selesai
                        ? 'Pesanan ${widget.order.id} sudah selesai sebelumnya.'
                        : 'Pesanan ${widget.order.id} belum siap diambil.',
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
      verificationToken: _verifiedToken,
      completedAt: completedAt,
    );
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Konfirmasi gagal: token atau status pesanan ${widget.order.id} tidak valid.',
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
            Icons.qr_code_scanner_rounded,
            color: Color(0xFF047857),
            size: 22,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pindai QR code pelanggan',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Arahkan kamera ke kode pengambilan untuk memverifikasi pesanan.',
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

  Widget _buildScannerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Header Scanner Card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pemindai QR',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isVerified
                      ? const Color(0xFF047857)
                      : _cameraPermissionDenied
                          ? const Color(0xFFEF4444)
                          : Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isVerified
                          ? Icons.check_circle_rounded
                          : Icons.qr_code_scanner_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isVerified
                          ? 'TERVERIFIKASI'
                          : _cameraPermissionDenied
                              ? 'KAMERA DITOLAK'
                              : 'SIAP MEMINDAI',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Viewfinder Container
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              height: 220,
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Real Camera Scanner
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) {
                      if (!_cameraPermissionDenied &&
                          error.errorCode ==
                              MobileScannerErrorCode.permissionDenied) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() => _cameraPermissionDenied = true);
                          }
                        });
                      }
                      return Container(
                        color: const Color(0xFF1E293B),
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.videocam_off_rounded,
                                  color: Colors.white70, size: 36),
                              const SizedBox(height: 8),
                              Text(
                                error.errorCode ==
                                        MobileScannerErrorCode.permissionDenied
                                    ? 'Izin kamera ditolak. Silakan aktifkan izin kamera atau gunakan input kode manual.'
                                    : 'Kamera tidak aktif pada perangkat ini. Silakan gunakan input kode manual.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontFamily: AppTheme.bodyFontFamily,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Overlay Box with Corner Brackets
                  SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(
                      children: [
                        // Top Left
                        Positioned(
                          top: 0,
                          left: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                                left: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                              ),
                            ),
                          ),
                        ),
                        // Top Right
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                                right: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                              ),
                            ),
                          ),
                        ),
                        // Bottom Left
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                                left: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                              ),
                            ),
                          ),
                        ),
                        // Bottom Right
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                                right: BorderSide(
                                    color: _isVerified
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF34D399),
                                    width: 3.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Green Scan Line
                  Container(
                    width: 190,
                    height: 2,
                    decoration: BoxDecoration(
                      color: _isVerified
                          ? const Color(0xFF10B981)
                          : const Color(0xFF34D399),
                      boxShadow: [
                        BoxShadow(
                          color: (_isVerified
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF34D399))
                              .withValues(alpha: 0.8),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Caption Status
          Text(
            _isVerified
                ? 'QR Code cocok dengan pesanan!'
                : _errorMessage != null
                    ? 'QR Code tidak cocok. Pindai ulang atau masukkan kode manual.'
                    : 'Pastikan QR code terlihat jelas di dalam bingkai',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 11.5,
              color: _isVerified
                  ? const Color(0xFF34D399)
                  : _errorMessage != null
                      ? const Color(0xFFFCA5A5)
                      : Colors.white70,
              fontWeight: _isVerified ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 10),

          // Torch Toggle Button
          InkWell(
            onTap: _toggleTorch,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isTorchOn
                      ? Icons.flashlight_on_rounded
                      : Icons.flashlight_on_outlined,
                  size: 16,
                  color: const Color(0xFF34D399),
                ),
                const SizedBox(width: 6),
                Text(
                  _isTorchOn ? 'Matikan senter' : 'Nyalakan senter',
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF34D399),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner() {
    if (_isVerified) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF047857), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _successMessage ?? 'QR Berhasil Diverifikasi',
                    style: const TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pesanan ${widget.order.id} (${widget.order.buyerName}) siap diselesaikan.',
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 11.5,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFEF4444), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'QR Tidak Valid',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 11.5,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Pindai Ulang',
              onPressed: _resetScan,
              icon: const Icon(Icons.refresh_rounded,
                  color: Color(0xFF991B1B), size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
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
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    widget.order.pickupTime,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF047857),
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
                    _buildScannerCard(),
                    const SizedBox(height: 14),
                    _buildFeedbackBanner(),
                    if (_isVerified || _errorMessage != null)
                      const SizedBox(height: 14),
                    _buildOrderDetailCard(),
                  ],
                ),
              ),
            ),

            // Bottom Actions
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
                  // Button 1: Konfirmasi Pesanan Diambil
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed:
                          _isVerified ? _showConfirmCompletionDialog : null,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Konfirmasi Pesanan Diambil',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF047857),
                        disabledBackgroundColor: const Color(0xFF94A3B8),
                        disabledForegroundColor: Colors.white70,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Button 2: Masukkan kode secara manual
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
