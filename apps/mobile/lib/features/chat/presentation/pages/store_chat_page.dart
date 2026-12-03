import 'package:flutter/material.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/domain/models/chat_model.dart';
import 'package:foodrescue/core/domain/models/user_model.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/buyer/presentation/pages/product_detail_page.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';

class StoreChatPage extends StatefulWidget {
  final String? threadId;
  final String? sellerId;
  final String storeName;
  final String? storeLocation;
  final String? relatedProductId;
  final String? relatedOrderId;
  final OrderModel? order;
  final FeedProduct? product;

  const StoreChatPage({
    super.key,
    this.threadId,
    this.sellerId,
    required this.storeName,
    this.storeLocation,
    this.relatedProductId,
    this.relatedOrderId,
    this.order,
    this.product,
  });

  @override
  State<StoreChatPage> createState() => _StoreChatPageState();
}

class _StoreChatPageState extends State<StoreChatPage> {
  final ChatManager _chatManager = ChatManager();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late String _threadId;

  @override
  void initState() {
    super.initState();
    final thread = _chatManager.resolveOrCreateThread(
      threadId: widget.threadId,
      sellerId: widget.sellerId,
      storeName: widget.storeName,
      relatedProductId: widget.relatedProductId,
      relatedOrderId: widget.relatedOrderId,
      order: widget.order,
      product: widget.product,
    );
    _threadId = thread.id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _chatManager.markAsRead(_threadId);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _chatManager.sendMessage(threadId: _threadId, text: trimmed);
    _messageController.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  FeedProduct _getRelatedProduct(ChatThreadModel? thread) {
    if (widget.product != null) return widget.product!;
    if (widget.order != null && widget.order!.items.isNotEmpty) {
      return widget.order!.items.first.product;
    }

    final productRepo = RepositoryRegistry.instance.productRepository;
    final targetProductId = thread?.relatedProductId ?? widget.relatedProductId;
    if (targetProductId != null && targetProductId.isNotEmpty) {
      final matched = productRepo.getProductByIdSync(targetProductId);
      if (matched != null) {
        return ProductUiMapper.toFeedProduct(matched);
      }
    }

    final sellerId = thread?.sellerId ?? widget.sellerId;
    if (sellerId != null && sellerId.isNotEmpty) {
      final sellerProducts = productRepo.getSellerProductsSync(sellerId);
      if (sellerProducts.isNotEmpty) {
        return ProductUiMapper.toFeedProduct(sellerProducts.first);
      }
    }

    final products = productRepo.getBuyerCatalogSync();
    if (products.isNotEmpty) {
      return ProductUiMapper.toFeedProduct(products.first);
    }
    throw StateError('No product available in catalog');
  }

  Widget _buildOrderContextCard(String orderId) {
    final normalized = orderId.startsWith('#') ? orderId : '#$orderId';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            size: 16,
            color: Color(0xFF047857),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Konteks Pesanan $normalized',
              style: const TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF065F46),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMessagesState(String storeName) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 28),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 36,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 10),
          Text(
            'Belum ada pesan dengan $storeName',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Mulai percakapan untuk menanyakan stok atau jadwal pengambilan pakan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 12,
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
      listenable: _chatManager,
      builder: (context, _) {
        final thread = _chatManager.getThreadById(_threadId);
        final relatedProduct = _getRelatedProduct(thread);
        final messages = thread?.chronologicalMessages ?? const <ChatMessageModel>[];
        final displayStoreName = thread?.storeName ?? widget.storeName;
        final orderContext = thread?.relatedOrderId ??
            widget.relatedOrderId ??
            widget.order?.orderNumber;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.neutralColor),
              onPressed: () => Navigator.pop(context),
            ),
            titleSpacing: 0,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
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
                        displayStoreName,
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text(
                              'Buka • biasanya membalas cepat',
                              style: TextStyle(
                                fontFamily: AppTheme.bodyFontFamily,
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.more_vert_rounded,
                    color: AppTheme.neutralColor),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilihan lainnya'),
                      duration: Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
          body: thread == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Percakapan tidak tersedia untuk akun pembeli aktif.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    // 1. Pinned Product Card
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailPage(product: relatedProduct),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.eco_rounded,
                                  color: Color(0xFF047857),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'TENTANG PRODUK',
                                      style: TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      relatedProduct.name,
                                      style: const TextStyle(
                                        fontFamily: AppTheme.headingFontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.neutralColor,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontFamily: AppTheme.bodyFontFamily,
                                          fontSize: 11.5,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: relatedProduct.isFree
                                                ? 'Gratis'
                                                : 'Rp${relatedProduct.price} / Kg',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF047857),
                                            ),
                                          ),
                                          TextSpan(
                                            text: ' • ${relatedProduct.stock}',
                                            style: const TextStyle(
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Color(0xFF94A3B8),
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),

                    // 2. Chat Messages Area
                    Expanded(
                      child: ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        children: [
                          if (orderContext != null &&
                              orderContext.trim().isNotEmpty)
                            _buildOrderContextCard(orderContext),

                          // Date Pill
                          Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Hari ini',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 11,
                                  color: Color(0xFF475569),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          if (messages.isEmpty)
                            _buildEmptyMessagesState(displayStoreName)
                          else
                            ...messages.map((msg) => _buildMessageBubble(msg)),
                        ],
                      ),
                    ),

                    // 3. Quick Replies Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.bolt_rounded,
                                size: 16,
                                color: Color(0xFF047857),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Balasan Cepat (Ketuk untuk kirim):',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _buildQuickReplyChip('Baik, Terimakasih!'),
                                const SizedBox(width: 8),
                                _buildQuickReplyChip(
                                    'Siap, Langsung Menuju Lokasi'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 4. Input Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: const Border(
                          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: TextField(
                                  controller: _messageController,
                                  onSubmitted: _sendMessage,
                                  decoration: const InputDecoration(
                                    hintText: 'Tulis pesan...',
                                    hintStyle: TextStyle(
                                      fontFamily: AppTheme.bodyFontFamily,
                                      fontSize: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  style: const TextStyle(
                                    fontFamily: AppTheme.bodyFontFamily,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () =>
                                  _sendMessage(_messageController.text),
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF047857),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildQuickReplyChip(String text) {
    return InkWell(
      onTap: () => _sendMessage(text),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: AppTheme.bodyFontFamily,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E3A8A),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessageModel msg) {
    final isBuyer = msg.senderRole == UserRole.buyer;
    if (isBuyer) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF047857),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.text,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFontFamily,
                  fontSize: 13,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.timestampLabel,
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    msg.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4, right: 8),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: Color(0xFF0284C7),
              size: 16,
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10, right: 36),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msg.text,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13,
                        color: AppTheme.neutralColor,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      msg.timestampLabel,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
  }
}

