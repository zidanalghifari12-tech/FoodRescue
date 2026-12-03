import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import '../../data/seller_chat_manager.dart';
import '../../data/seller_profile_manager.dart';
import '../../data/seller_transaction_manager.dart';
import '../../models/seller_chat_model.dart';
import 'seller_chat_detail_page.dart';
import 'seller_incoming_order_page.dart';

class SellerChatListPage extends StatefulWidget {
  final VoidCallback? onProfileTap;

  const SellerChatListPage({
    super.key,
    this.onProfileTap,
  });

  @override
  State<SellerChatListPage> createState() => _SellerChatListPageState();
}

class _SellerChatListPageState extends State<SellerChatListPage> {
  final SellerChatManager _chatManager = SellerChatManager();
  final SellerProfileManager _sellerManager = SellerProfileManager();
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onChatTap(SellerConversationModel conv) {
    _chatManager.markAsRead(conv.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerChatDetailPage(conversation: conv),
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
                            _sellerManager.profile.storeAddress.trim().isNotEmpty
                                ? (_sellerManager.profile.storeAddress
                                        .contains(',')
                                    ? _sellerManager.profile.storeAddress
                                        .split(',')
                                        .last
                                        .trim()
                                    : _sellerManager.profile.storeAddress.trim())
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

            // Bell with Dynamic Incoming Order Dot
            ListenableBuilder(
              listenable: SellerTransactionManager(),
              builder: (context, _) {
                final hasIncoming = SellerTransactionManager().incomingCount > 0;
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

            // Seller Avatar (Taps navigate to Toko Saya)
            GestureDetector(
              onTap: widget.onProfileTap,
              child: const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(Icons.person_rounded,
                    color: Color(0xFF047857), size: 18),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(
          fontFamily: AppTheme.bodyFontFamily,
          fontSize: 13,
          color: AppTheme.neutralColor,
        ),
        decoration: InputDecoration(
          hintText: 'Cari chat atau nama pembeli...',
          hintStyle: const TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 12.5,
            color: Color(0xFF94A3B8),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF64748B),
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      size: 18, color: Color(0xFF94A3B8)),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return ListenableBuilder(
      listenable: _chatManager,
      builder: (context, _) {
        final totalCount = _chatManager.totalCount;
        final unreadCount = _chatManager.unreadCount;
        final newOrdersCount = _chatManager.newOrdersCount;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              // 1. Semua
              _buildFilterPill(
                title: 'Semua',
                count: totalCount,
                isSelected: _selectedFilter == 'Semua',
                badgeBgColor: _selectedFilter == 'Semua'
                    ? const Color(0xFF065F46)
                    : const Color(0xFFE2E8F0),
                badgeTextColor: _selectedFilter == 'Semua'
                    ? Colors.white
                    : const Color(0xFF475569),
              ),
              const SizedBox(width: 8),

              // 2. Belum Dibaca
              _buildFilterPill(
                title: 'Belum Dibaca',
                count: unreadCount,
                isSelected: _selectedFilter == 'Belum Dibaca',
                badgeBgColor: const Color(0xFFDC2626), // Red badge
                badgeTextColor: Colors.white,
              ),
              const SizedBox(width: 8),

              // 3. Pesanan Baru
              _buildFilterPill(
                title: 'Pesanan Baru',
                count: newOrdersCount,
                isSelected: _selectedFilter == 'Pesanan Baru',
                badgeBgColor: const Color(0xFFD1FAE5), // Mint badge
                badgeTextColor: const Color(0xFF047857),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterPill({
    required String title,
    required int count,
    required bool isSelected,
    required Color badgeBgColor,
    required Color badgeTextColor,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = title;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF047857) : const Color(0xFFF1F5F9),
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
              title,
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: badgeTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationTile(SellerConversationModel chat) {
    return InkWell(
      onTap: () => _onChatTap(chat),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Buyer Avatar with Online Indicator
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFFE2E8F0),
                  child: ClipOval(
                    child: Image.asset(
                      chat.buyerAvatar,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF64748B),
                        size: 26,
                      ),
                    ),
                  ),
                ),
                if (chat.isOnline)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),

            // Info Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Name and Timestamp
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          chat.buyerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      Text(
                        chat.lastMessageTime,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Row 2: Product Tag Chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shopping_basket_outlined,
                          size: 11,
                          color: Color(0xFF047857),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            chat.orderId != null && chat.orderId!.isNotEmpty
                                ? '${chat.orderId} • ${chat.productName} • ${chat.productWeight}'
                                : '${chat.productName} • ${chat.productWeight}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Row 3: Last Message & Unread Badge
                  Row(
                    children: [
                      if (chat.hasReadTicks) ...[
                        const Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: Color(0xFF10B981),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 12.5,
                            color: chat.unreadCount > 0
                                ? const Color(0xFF1E293B)
                                : const Color(0xFF64748B),
                            fontWeight: chat.unreadCount > 0
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (chat.unreadCount > 0)
                        Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0xFF064E3B),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${chat.unreadCount}',
                              style: const TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _chatManager,
          builder: (context, _) {
            final filteredList = _chatManager.getFilteredConversations(
              filter: _selectedFilter,
              query: _searchController.text,
            );

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                _buildTopHeader(),
                const SizedBox(height: 16),
                _buildSearchBar(),
                const SizedBox(height: 12),
                _buildFilterChips(),
                const SizedBox(height: 14),

                if (filteredList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchController.text.isNotEmpty
                                ? 'Tidak ada percakapan yang cocok dengan "${_searchController.text}"'
                                : 'Belum ada percakapan di filter $_selectedFilter',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: AppTheme.bodyFontFamily,
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...filteredList.map((chat) {
                    return Column(
                      children: [
                        _buildConversationTile(chat),
                        const Divider(
                          color: Color(0xFFF1F5F9),
                          height: 1,
                          thickness: 1,
                        ),
                      ],
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}
