import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart' as domain;
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/presentation/pages/auth_screen.dart';
import 'package:foodrescue/features/auth/presentation/widgets/change_password_dialog.dart';
import 'package:foodrescue/features/auth/presentation/widgets/role_access_guard.dart';
import 'package:foodrescue/features/rating/data/rating_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';
import 'package:foodrescue/features/seller/data/seller_transaction_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_edit_profile_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_incoming_order_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_reviews_page.dart';

class SellerStoreProfilePage extends StatefulWidget {
  final VoidCallback? onAddProductTap;
  final VoidCallback? onOrdersTap;

  const SellerStoreProfilePage({
    super.key,
    this.onAddProductTap,
    this.onOrdersTap,
  });

  @override
  State<SellerStoreProfilePage> createState() => _SellerStoreProfilePageState();
}

class _SellerStoreProfilePageState extends State<SellerStoreProfilePage> {
  final SellerProfileManager _sellerManager = SellerProfileManager();

  void _navigateToEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SellerEditProfilePage(),
      ),
    );
  }

  void _showSecurityDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.security_rounded, color: Color(0xFF047857)),
            SizedBox(width: 8),
            Text(
              'Keamanan Akun',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.neutralColor,
              ),
            ),
          ],
        ),
        content: const Text(
          'PIN keamanan 6-digit aktif dan digunakan untuk validasi pencairan saldo hasil penjualan pangan surplus.',
          style: TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 13,
            color: Color(0xFF64748B),
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              showChangePasswordDialog(context);
            },
            child: const Text(
              'Ubah Kata Sandi',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontWeight: FontWeight.w600,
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

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar dari Akun Penjual?',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari mode penjual?',
          style: TextStyle(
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
                color: Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthManager().logout();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC51B1B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Keluar',
              style: TextStyle(fontFamily: AppTheme.headingFontFamily),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader() {
    return ListenableBuilder(
      listenable: _sellerManager,
      builder: (context, _) {
        final profile = _sellerManager.profile;
        final isStoreOpen = profile.isOpen;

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
                            profile.storeAddress.isNotEmpty
                                ? (profile.storeAddress.contains(',')
                                    ? profile.storeAddress
                                        .split(',')
                                        .last
                                        .trim()
                                    : profile.storeAddress)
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
                  _sellerManager.toggleStoreOpenStatus();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _sellerManager.profile.isOpen
                            ? 'Toko sekarang dibuka untuk pesanan baru'
                            : 'Toko telah ditutup sementara',
                      ),
                      backgroundColor: _sellerManager.profile.isOpen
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

            // Bell with Dynamic Unread Dot
            ListenableBuilder(
              listenable: SellerTransactionManager(),
              builder: (context, _) {
                final hasIncoming =
                    SellerTransactionManager().incomingCount > 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Pesanan Masuk',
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

  Widget _buildProfileHeroCard() {
    return ListenableBuilder(
      listenable: _sellerManager,
      builder: (context, _) {
        final profile = _sellerManager.profile;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mint header with overlapping avatar and Toko Aktif badge
              Container(
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Text(
                        'Toko Aktif',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Store Info Section
              Padding(
                padding:
                    const EdgeInsets.only(left: 16, right: 16, bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar overlapping
                    Transform.translate(
                      offset: const Offset(0, -32),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/vegetables.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: const Color(0xFFDCFCE7),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: Color(0xFF047857),
                                size: 34,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    Transform.translate(
                      offset: const Offset(0, -20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.storeName,
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.neutralColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Pemilik: ${profile.ownerName}',
                            style: const TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF047857),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  profile.businessCategory,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              ListenableBuilder(
                                listenable: RatingManager(),
                                builder: (context, _) {
                                  final summary =
                                      RatingManager().activeSellerSummary;
                                  if (!summary.hasReviews) {
                                    return const SizedBox.shrink();
                                  }
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 13,
                                          color: Color(0xFFF59E0B),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${summary.averageRating.toStringAsFixed(1)} (${summary.reviewCount} ulasan)',
                                          style: const TextStyle(
                                            fontFamily:
                                                AppTheme.headingFontFamily,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Edit Profil Button
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _navigateToEditProfile,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: Color(0xFF047857), width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Edit Profil & Informasi Toko',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF047857),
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildOperationalSettings() {
    return ListenableBuilder(
      listenable: _sellerManager,
      builder: (context, _) {
        final profile = _sellerManager.profile;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pengaturan Operasional',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.neutralColor,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  // Jam Pengambilan Pakan
                  InkWell(
                    onTap: _navigateToEditProfile,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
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
                              Icons.access_time_rounded,
                              color: Color(0xFF047857),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jam Pengambilan Pakan',
                                  style: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.formattedOperatingHours,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.neutralColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Waktu pembeli mengambil pakan.',
                                  style: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 10.5,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: Color(0xFF94A3B8), size: 20),
                        ],
                      ),
                    ),
                  ),
                  const Divider(color: Color(0xFFF1F5F9), height: 1),

                  // Alamat & Lokasi Toko
                  InkWell(
                    onTap: _navigateToEditProfile,
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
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
                              Icons.location_on_outlined,
                              color: Color(0xFF047857),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Alamat & Lokasi Toko',
                                      style: TextStyle(
                                        fontFamily: AppTheme.bodyFontFamily,
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Pin Map Aktif',
                                        style: TextStyle(
                                          fontFamily:
                                              AppTheme.headingFontFamily,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF047857),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${profile.storeAddress}, Bandar Lampung',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.neutralColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Pembeli mengambil pakan langsung di lokasi ini.',
                                  style: TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 10.5,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: Color(0xFF94A3B8), size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSellerReviewsSection() {
    final ratingManager = RatingManager();
    return ListenableBuilder(
      listenable: ratingManager,
      builder: (context, _) {
        final summary = ratingManager.activeSellerSummary;
        final reviews = ratingManager.activeSellerReviews;
        final previewReviews = reviews.take(2).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ulasan Pembeli',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SellerReviewsPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: summary.hasReviews
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.star_rounded,
                          size: 24,
                          color: summary.hasReviews
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.hasReviews
                                  ? '${summary.averageRating.toStringAsFixed(1)} / 5.0'
                                  : 'Belum ada rating',
                              style: const TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${summary.reviewCount} ulasan diterima',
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
                  const Divider(color: Color(0xFFF1F5F9), height: 22),
                  if (previewReviews.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Belum ada ulasan dari pembeli.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    )
                  else
                    ...previewReviews.map((item) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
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
                                    (i) => Icon(
                                      i < item.rating
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      size: 13,
                                      color: i < item.rating
                                          ? const Color(0xFFF59E0B)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.productName} · ${item.formattedDate}',
                              style: const TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 10.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            if (item.hasReview) ...[
                              const SizedBox(height: 5),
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
                    }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotificationPreferences() {
    return ListenableBuilder(
      listenable: _sellerManager,
      builder: (context, _) {
        final profile = _sellerManager.profile;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifikasi & Preferensi',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.neutralColor,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi Pesanan Masuk',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pemberitahuan saat ada pesanan masuk.',
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: profile.orderNotificationEnabled,
                    activeThumbColor: const Color(0xFF047857),
                    onChanged: (val) {
                      _sellerManager.toggleOrderNotification(val);
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSecuritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pengaturan Akun',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.neutralColor,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: InkWell(
            onTap: _showSecurityDialog,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: Color(0xFF475569),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ganti Kata Sandi & PIN Keamanan',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'PIN 6–digit untuk verifikasi pencairan dana',
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8), size: 20),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _showLogoutDialog,
            icon: const Icon(
              Icons.logout_rounded,
              size: 18,
              color: Color(0xFFC51B1B),
            ),
            label: const Text(
              'Keluar Akun',
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC51B1B),
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleAccessGuard(
      requiredRole: domain.UserRole.seller,
      featureLabel: 'Toko Saya',
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopHeader(),
                const SizedBox(height: 16),
                _buildProfileHeroCard(),
                const SizedBox(height: 18),
                _buildOperationalSettings(),
                const SizedBox(height: 18),
                _buildSellerReviewsSection(),
                const SizedBox(height: 18),
                _buildNotificationPreferences(),
                const SizedBox(height: 18),
                _buildSecuritySection(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
