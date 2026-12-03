import 'package:flutter/material.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/presentation/widgets/role_access_guard.dart';
import 'package:foodrescue/features/seller/data/seller_chat_manager.dart';
import 'package:foodrescue/features/seller/presentation/pages/add_edit_product_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_chat_list_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_products_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_store_profile_page.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_transaction_history_page.dart';
import 'package:foodrescue/features/seller/presentation/widgets/seller_bottom_navigation_bar.dart';

class SellerMainScreen extends StatefulWidget {
  final int initialTabIndex;

  const SellerMainScreen({
    super.key,
    this.initialTabIndex = 3,
  });

  @override
  State<SellerMainScreen> createState() => _SellerMainScreenState();
}

class _SellerMainScreenState extends State<SellerMainScreen> {
  final SellerChatManager _chatManager = SellerChatManager();
  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
  }

  void _openAddProduct() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const AddEditProductPage(),
      ),
    );

    if (result == true && mounted) {
      setState(() {
        _currentTabIndex = 0; // Pindah ke tab Produk
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoleAccessGuard(
      requiredRole: UserRole.seller,
      featureLabel: 'Dashboard Penjual',
      child: Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: null,
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          // Index 0: Produk
          const SellerProductsPage(),
          // Index 1: Chat Seller
          SellerChatListPage(
            onProfileTap: () {
              setState(() {
                _currentTabIndex = 3; // Ke tab Toko Saya
              });
            },
          ),
          // Index 2: Riwayat
          const SellerTransactionHistoryPage(),
          // Index 3: Toko Saya
          SellerStoreProfilePage(
            onAddProductTap: _openAddProduct,
            onOrdersTap: () {
              setState(() {
                _currentTabIndex = 2; // Ke tab Riwayat
              });
            },
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _chatManager,
        builder: (context, _) {
          return SellerBottomNavBar(
            currentIndex: _currentTabIndex,
            chatBadgeCount: _chatManager.unreadCount,
            onTap: (index) {
              setState(() {
                _currentTabIndex = index;
              });
            },
            onAddTap: _openAddProduct,
          );
        },
      ),
      ),
    );
  }
}
