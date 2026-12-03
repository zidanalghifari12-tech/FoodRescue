import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/rating/data/rating_manager.dart';

class RatingBottomSheet extends StatefulWidget {
  const RatingBottomSheet._submit({
    required this.order,
  })  : existingRating = null,
        isViewOnly = false;

  const RatingBottomSheet._view({
    required this.existingRating,
    this.order,
  }) : isViewOnly = true;

  final OrderModel? order;
  final RatingModel? existingRating;
  final bool isViewOnly;

  static Future<bool?> showSubmitSheet(
    BuildContext context, {
    required OrderModel order,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RatingBottomSheet._submit(order: order),
    );
  }

  static Future<void> showViewSheet(
    BuildContext context, {
    required RatingModel rating,
    OrderModel? order,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RatingBottomSheet._view(
        existingRating: rating,
        order: order,
      ),
    );
  }

  static Future<void> showSellerReviewsModal(
    BuildContext context, {
    required String storeName,
    required String sellerId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final manager = RatingManager();
        return ListenableBuilder(
          listenable: manager,
          builder: (context, _) {
            final summary = manager.getSellerRatingSummary(sellerId);
            final reviews = manager.getSellerReviews(sellerId);

            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.72,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  storeName,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.neutralColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  summary.hasReviews
                                      ? '${summary.averageRating.toStringAsFixed(1)} dari 5.0 · ${summary.reviewCount} ulasan pembeli'
                                      : 'Belum ada ulasan dari pembeli.',
                                  style: const TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const Divider(color: Color(0xFFE2E8F0), height: 20),
                      if (reviews.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'Belum ada ulasan dari pembeli.',
                              style: TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: reviews.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final item = reviews[index];
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.buyerName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily:
                                                  AppTheme.headingFontFamily,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.neutralColor,
                                            ),
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: List.generate(
                                            5,
                                            (star) => Icon(
                                              star < item.rating
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              size: 14,
                                              color: const Color(0xFFF59E0B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${item.productName} · ${item.formattedDate}',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.bodyFontFamily,
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    if (item.hasReview) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        item.trimmedReview,
                                        style: const TextStyle(
                                          fontFamily: AppTheme.bodyFontFamily,
                                          fontSize: 12,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  State<RatingBottomSheet> createState() => _RatingBottomSheetState();
}

class _RatingBottomSheetState extends State<RatingBottomSheet> {
  final TextEditingController _reviewController = TextEditingController();
  int _selectedStars = 0;
  bool _isSubmitting = false;
  String? _validationError;

  static const Map<int, String> _starLabels = {
    1: 'Kurang Memuaskan',
    2: 'Cukup',
    3: 'Baik',
    4: 'Sangat Baik',
    5: 'Luar Biasa!',
  };

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || widget.order == null) return;
    if (_selectedStars < 1 || _selectedStars > 5) {
      setState(() {
        _validationError = 'Pilih rating 1–5 bintang terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationError = null;
    });

    final result = await RatingManager().submitOrderRating(
      orderId: widget.order!.orderNumber,
      rating: _selectedStars,
      review: _reviewController.text,
    );

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });

    if (!result.success) {
      setState(() {
        _validationError =
            result.errorMessage ?? 'Gagal mengirim rating. Silakan coba lagi.';
      });
      return;
    }

    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Terima kasih! Rating Anda berhasil dikirim.'),
        backgroundColor: Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildViewMode(BuildContext context) {
    final rating = widget.existingRating!;
    final storeName = rating.storeName.isNotEmpty
        ? rating.storeName
        : (widget.order?.storeName ?? 'Toko Mitra');

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Rating & Ulasan Anda',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.neutralColor,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Color(0xFF047857),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          storeName,
                          style: const TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rating.productName} · #${rating.orderId}',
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
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final filled = index < rating.rating;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 32,
                    color: filled
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFCBD5E1),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            Text(
              '${rating.rating}.0 / 5.0 · ${rating.formattedDate}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 11.5,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                rating.hasReview
                    ? rating.trimmedReview
                    : 'Tidak ada ulasan tertulis.',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 12.5,
                  color: rating.hasReview
                      ? AppTheme.neutralColor
                      : const Color(0xFF94A3B8),
                  fontStyle:
                      rating.hasReview ? FontStyle.normal : FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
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
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isViewOnly && widget.existingRating != null) {
      return _buildViewMode(context);
    }

    final order = widget.order!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Beri Rating Penjual',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.neutralColor,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Bagikan pengalaman Anda setelah transaksi pakan selesai.',
                style: TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),

              // Info Seller & Produk / Transaksi
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFDCFCE7)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Color(0xFF047857),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.neutralColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${order.primaryProductName} (${order.primaryQuantity}) · ${order.orderNumber}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 11.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Pilihan Bintang 1-5
              const Text(
                'Berapa bintang untuk penjual ini?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.neutralColor,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starNumber = index + 1;
                  final isSelected = starNumber <= _selectedStars;
                  return IconButton(
                    key: Key('rating_star_$starNumber'),
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _selectedStars = starNumber;
                              _validationError = null;
                            });
                          },
                    icon: Icon(
                      isSelected
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 36,
                      color: isSelected
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFCBD5E1),
                    ),
                  );
                }),
              ),
              if (_selectedStars > 0)
                Text(
                  _starLabels[_selectedStars] ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD97706),
                  ),
                ),

              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Kolom Ulasan Opsional
              TextField(
                key: const Key('rating_review_field'),
                controller: _reviewController,
                enabled: !_isSubmitting,
                maxLines: 3,
                maxLength: 300,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 13,
                  color: AppTheme.neutralColor,
                ),
                decoration: InputDecoration(
                  hintText: 'Tulis ulasan Anda (opsional)...',
                  hintStyle: const TextStyle(
                    fontFamily: AppTheme.bodyFontFamily,
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.primaryColor),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Kirim Rating & Nanti Saja
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  key: const Key('submit_rating_button'),
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Kirim Rating',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 42,
                child: TextButton(
                  onPressed:
                      _isSubmitting ? null : () => Navigator.of(context).pop(false),
                  child: const Text(
                    'Nanti Saja',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
