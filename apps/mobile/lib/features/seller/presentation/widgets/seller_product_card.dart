import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';

enum SellerProductAction { edit, duplicate, toggleActive, delete }

class SellerProductCard extends StatelessWidget {
  final FeedProduct product;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;
  final VoidCallback onUpdateStockTap;

  const SellerProductCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDuplicate,
    required this.onToggleActive,
    required this.onDelete,
    required this.onUpdateStockTap,
  });

  Color _getStatusBgColor() {
    switch (product.status) {
      case 'Tersedia':
      case 'Segera':
        return const Color(0xFFDCFCE7);
      case 'Hampir habis':
        return const Color(0xFFFEF3C7);
      case 'Stok Habis':
        return const Color(0xFFFEE2E2);
      case 'Nonaktif':
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _getStatusTextColor() {
    switch (product.status) {
      case 'Tersedia':
      case 'Segera':
        return const Color(0xFF047857);
      case 'Hampir habis':
        return const Color(0xFFB45309);
      case 'Stok Habis':
        return const Color(0xFFDC2626);
      case 'Nonaktif':
      default:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLowStock = product.maxStockKg <= 1 && product.maxStockKg > 0;
    final isOutOfStock = product.maxStockKg == 0 || product.status == 'Stok Habis';
    final isInactive = product.status == 'Nonaktif';

    return Container(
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row Atas: Thumbnail + Detail Info + Menu Tiga Titik
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail Foto Pakan / Sayur
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 76,
                  height: 76,
                  color: product.placeholderColor,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        product.placeholderIcon,
                        size: 38,
                        color: const Color(0xFF047857).withValues(alpha: 0.5),
                      ),
                      if (isInactive)
                        Container(
                          color: Colors.black.withValues(alpha: 0.35),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.visibility_off_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Detail Info Tengah
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status Badge & Menu Tiga Titik
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badge Status Pakan
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusBgColor(),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.status,
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _getStatusTextColor(),
                            ),
                          ),
                        ),

                        // Menu Tiga Titik (⋮)
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: PopupMenuButton<SellerProductAction>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              size: 19,
                              color: Color(0xFF64748B),
                            ),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onSelected: (action) {
                              switch (action) {
                                case SellerProductAction.edit:
                                  onEdit();
                                  break;
                                case SellerProductAction.duplicate:
                                  onDuplicate();
                                  break;
                                case SellerProductAction.toggleActive:
                                  onToggleActive();
                                  break;
                                case SellerProductAction.delete:
                                  onDelete();
                                  break;
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: SellerProductAction.edit,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: AppTheme.neutralColor,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Edit Produk',
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: SellerProductAction.duplicate,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.copy_rounded,
                                      size: 18,
                                      color: AppTheme.neutralColor,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Duplikat',
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: SellerProductAction.toggleActive,
                                child: Row(
                                  children: [
                                    Icon(
                                      isInactive
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 18,
                                      color: AppTheme.neutralColor,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      isInactive
                                          ? 'Aktifkan'
                                          : 'Nonaktifkan',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(height: 1),
                              const PopupMenuItem(
                                value: SellerProductAction.delete,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: Color(0xFFDC2626),
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Hapus',
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFDC2626),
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
                    const SizedBox(height: 3),

                    // Nama Produk
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),

                    // Harga
                    Text(
                      'Rp ${product.price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF047857),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Row Info: Jam Pengambilan & Stok
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        // Jam Pengambilan
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 12,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                product.operatingHours,
                                style: const TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 10.5,
                                  color: Color(0xFF475569),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Badge Sisa Stok
                        if (isLowStock)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 11,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Sisa ${product.maxStockKg} Kg',
                                  style: const TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (isOutOfStock)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Stok Habis',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Sisa ${product.maxStockKg} Kg',
                              style: const TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF334155),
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
          const SizedBox(height: 12),

          const Divider(color: Color(0xFFF1F5F9), height: 1),
          const SizedBox(height: 10),

          // Row Bawah: Ambil di Tempat & Tombol Update Stok
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 16,
                    color: Color(0xFF047857),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Ambil di Tempat',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF047857),
                    ),
                  ),
                ],
              ),

              // Tombol Update Stok
              SizedBox(
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: onUpdateStockTap,
                  icon: const Icon(
                    Icons.inventory_2_outlined,
                    size: 15,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Update Stok',
                    style: TextStyle(
                      fontFamily: AppTheme.headingFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF047857),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
