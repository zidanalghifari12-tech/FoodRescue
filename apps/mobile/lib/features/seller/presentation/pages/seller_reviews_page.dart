import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/rating_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/widgets/role_access_guard.dart';
import 'package:foodrescue/features/rating/data/rating_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';

class SellerReviewsPage extends StatelessWidget {
  const SellerReviewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ratingManager = RatingManager();
    final sellerProfile = SellerProfileManager().profile;

    return RoleAccessGuard(
      requiredRole: UserRole.seller,
      featureLabel: 'Ulasan Pembeli',
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppTheme.neutralColor,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Ulasan Pembeli',
            style: TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
          ),
          centerTitle: true,
        ),
        body: ListenableBuilder(
          listenable: ratingManager,
          builder: (context, _) {
            final summary = ratingManager.activeSellerSummary;
            final reviews = ratingManager.activeSellerReviews;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Summary Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: summary.hasReviews
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 24,
                              color: summary.hasReviews
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF94A3B8),
                            ),
                            Text(
                              summary.hasReviews
                                  ? summary.averageRating.toStringAsFixed(1)
                                  : '-',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: summary.hasReviews
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sellerProfile.storeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              summary.hasReviews
                                  ? 'Rata-rata ${summary.averageRating.toStringAsFixed(1)} dari 5.0 · ${summary.reviewCount} ulasan'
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (reviews.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 42,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.rate_review_outlined,
                            size: 30,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Belum ada ulasan dari pembeli.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ulasan dan bintang dari pembeli akan muncul di sini setelah transaksi selesai dinilai.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...reviews.map((review) => _buildReviewCard(review)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildReviewCard(RatingModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.buyerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < item.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 16,
                    color: i < item.rating
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${item.productName} · #${item.orderId}',
            style: const TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 11.5,
              color: Color(0xFF047857),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.formattedDate,
            style: const TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 11,
              color: Color(0xFF94A3B8),
            ),
          ),
          if (item.hasReview) ...[
            const SizedBox(height: 8),
            Text(
              item.trimmedReview,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 12.5,
                color: Color(0xFF334155),
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
