import 'package:foodrescue/core/domain/models/order_item_model.dart';
import 'package:foodrescue/core/domain/models/order_model.dart' as domain;
import 'package:foodrescue/core/domain/models/payment_model.dart';
import 'package:foodrescue/core/domain/models/pickup_model.dart';
import 'package:foodrescue/core/domain/models/pickup_payload.dart';
import 'package:foodrescue/core/domain/models/product_model.dart';
import 'package:foodrescue/core/domain/repositories/auth_repository.dart';
import 'package:foodrescue/core/domain/repositories/product_repository.dart';
import 'package:foodrescue/core/domain/services/order_lifecycle_service.dart';
import 'package:foodrescue/features/buyer/models/cart_item_model.dart';
import 'package:foodrescue/features/buyer/models/order_model.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/home/models/product_ui_mapper.dart';
import 'package:foodrescue/features/seller/models/seller_transaction_model.dart';

/// Maps canonical [domain.OrderModel] aggregates to/from Buyer [OrderModel]
/// and Seller [SellerTransactionModel] presentation models.
class OrderUiMapper {
  OrderUiMapper._();

  static OrderStatus toBuyerOrderStatus(domain.UnifiedOrderStatus status) =>
      status;

  static domain.UnifiedOrderStatus fromBuyerOrderStatus(OrderStatus status) =>
      status;

  static domain.UnifiedOrderStatus toSellerStatus(
    domain.UnifiedOrderStatus status,
  ) =>
      status;

  static domain.UnifiedOrderStatus fromSellerStatus(
    domain.UnifiedOrderStatus status,
  ) =>
      status;

  static OrderModel toBuyerOrder(
    domain.OrderModel order, {
    required ProductRepository productRepository,
    String? overrideProductName,
    String? overrideQuantity,
  }) {
    final cartItems = order.items.map((item) {
      final productDomain =
          productRepository.getProductByIdSync(item.productId);
      final feedProduct = productDomain != null
          ? ProductUiMapper.toFeedProduct(
              productDomain.copyWith(name: item.productName),
            )
          : _fallbackFeedProduct(
              id: item.productId,
              sellerName: order.storeName,
              productName: item.productName,
              price: item.unitPrice,
              priceUnit: item.priceUnit,
              distanceKm: order.distanceKm,
              locationAddress: order.storeAddress,
              stockKg: item.weightKg,
            );
      return CartItem(product: feedProduct, quantity: item.quantity);
    }).toList();

    return OrderModel(
      orderNumber: order.orderNumber,
      items: cartItems,
      storeName: order.storeName,
      storeAddress: order.storeAddress,
      distanceKm: order.distanceKm,
      pickupSchedule: order.pickup.scheduleLabel,
      pickupTime: order.pickup.pickupTime,
      notes: order.notes,
      subtotal: order.payment.subtotal,
      fee: order.payment.serviceFee,
      total: order.payment.totalAmount,
      createdAt: order.createdAt,
      orderStatus: toBuyerOrderStatus(order.status),
      displayProductName: overrideProductName,
      displayQuantity: overrideQuantity,
      pickupToken: order.pickup.pickupToken,
      qrPayload: order.pickup.qrPayload,
      isTokenUsed: order.pickup.isTokenUsed,
    );
  }

  static domain.OrderModel fromBuyerOrder(
    OrderModel order, {
    required AuthRepository authRepository,
    required ProductRepository productRepository,
    String? buyerId,
    String? sellerId,
  }) {
    final normalizedId = domain.OrderModel.normalizeId(order.orderNumber);
    final activeBuyer = authRepository.getActiveBuyerSync();
    final resolvedBuyerId = buyerId ?? activeBuyer.id;

    String resolvedSellerId = sellerId ?? '';
    if (resolvedSellerId.isEmpty && order.items.isNotEmpty) {
      resolvedSellerId = productRepository
              .getProductByIdSync(order.items.first.product.id)
              ?.sellerId ??
          '';
    }
    if (resolvedSellerId.isEmpty) {
      resolvedSellerId = authRepository.getActiveSellerSync().id;
    }

    final domainItems = <OrderItemModel>[];
    if (order.items.isNotEmpty) {
      for (int i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        domainItems.add(
          OrderItemModel(
            id: 'item_${normalizedId}_${i + 1}',
            orderId: normalizedId,
            productId: item.product.id,
            productName: item.product.name,
            unitPrice: item.product.price,
            priceUnit: item.product.priceUnit,
            quantity: item.quantity,
            weightKg: item.quantity,
            subtotal: item.totalPrice,
          ),
        );
      }
    } else {
      final parsedWeight = _parseWeightKg(order.displayQuantity);
      domainItems.add(
        OrderItemModel(
          id: 'item_${normalizedId}_1',
          orderId: normalizedId,
          productId: 'prod_custom',
          productName: order.displayProductName ?? order.storeName,
          unitPrice: order.total,
          quantity: parsedWeight,
          weightKg: parsedWeight,
          subtotal: order.subtotal,
        ),
      );
    }

    final domainStatus = fromBuyerOrderStatus(order.orderStatus);
    return domain.OrderModel(
      id: normalizedId,
      orderNumber: domain.OrderModel.formatOrderNumber(normalizedId),
      buyerId: resolvedBuyerId,
      sellerId: resolvedSellerId,
      buyerName: activeBuyer.name,
      storeName: order.storeName,
      storeAddress: order.storeAddress,
      distanceKm: order.distanceKm,
      items: domainItems,
      payment: PaymentModel(
        id: 'pay_$normalizedId',
        orderId: normalizedId,
        subtotal: order.subtotal,
        serviceFee: order.fee,
        totalAmount: order.total,
        method: order.total == 0 ? PaymentMethod.free : PaymentMethod.codPickup,
        status: domainStatus == domain.UnifiedOrderStatus.completed
            ? PaymentStatus.paid
            : (domainStatus == domain.UnifiedOrderStatus.cancelled
                ? PaymentStatus.refunded
                : PaymentStatus.pending),
      ),
      pickup: PickupModel(
        orderId: normalizedId,
        pickupCode: normalizedId,
        pickupToken: order.pickupToken.isNotEmpty
            ? order.pickupToken
            : PickupPayloadCodec.generatePickupToken(),
        qrPayload: order.qrPayload.startsWith('{')
            ? order.qrPayload
            : '',
        method: 'Ambil di toko',
        scheduleLabel: order.pickupSchedule,
        pickupTime: order.pickupTime,
        notes: order.notes,
        status: domainStatus == domain.UnifiedOrderStatus.completed
            ? PickupStatus.pickedUp
            : (domainStatus == domain.UnifiedOrderStatus.readyForPickup
                ? PickupStatus.readyForPickup
                : (domainStatus == domain.UnifiedOrderStatus.cancelled
                    ? PickupStatus.cancelled
                    : PickupStatus.scheduled)),
      ),
      status: domainStatus,
      createdAt: order.createdAt,
      updatedAt: DateTime.now(),
      notes: order.notes,
    );
  }

  static SellerTransactionModel toSellerTransaction(domain.OrderModel order) {
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final weightKg = order.totalWeightKg > 0 ? order.totalWeightKg : 1;
    final formattedPickup = order.status == domain.UnifiedOrderStatus.completed &&
            order.pickup.verifiedAt != null
        ? OrderLifecycleService.formatTimestamp(order.pickup.verifiedAt!)
        : order.pickup.pickupTime;

    return SellerTransactionModel(
      id: order.id,
      buyerName: order.buyerName,
      productId: firstItem?.productId ?? 'prod_custom',
      productName: firstItem?.productName ?? order.storeName,
      quantity: firstItem?.quantity ?? weightKg,
      weightKg: weightKg,
      price: firstItem?.unitPrice ?? order.totalAmount,
      totalPrice: order.totalAmount,
      pickupTime: formattedPickup,
      pickupMethod: order.pickup.method,
      orderTime: OrderLifecycleService.formatTimestamp(order.createdAt),
      status: toSellerStatus(order.status),
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
      items: List.unmodifiable(order.items),
      paymentMethod: order.payment.method,
      paymentStatus: order.payment.status,
      pickupToken: order.pickup.pickupToken,
      qrPayload: order.pickup.qrPayload,
      isTokenUsed: order.pickup.isTokenUsed,
      imageAsset: order.imageAsset,
      notes: order.cancellationReason ??
          (order.notes.isNotEmpty ? order.notes : null),
    );
  }

  static domain.OrderModel fromSellerTransaction(
    SellerTransactionModel tx, {
    required String sellerId,
    required String sellerName,
    required String storeAddress,
    required String buyerId,
  }) {
    final normalizedId = domain.OrderModel.normalizeId(tx.id);
    final domainStatus = fromSellerStatus(tx.status);

    return domain.OrderModel(
      id: normalizedId,
      orderNumber: domain.OrderModel.formatOrderNumber(normalizedId),
      buyerId: buyerId,
      sellerId: sellerId,
      buyerName: tx.buyerName,
      storeName: sellerName,
      storeAddress: storeAddress,
      items: [
        OrderItemModel(
          id: 'item_${normalizedId}_1',
          orderId: normalizedId,
          productId: tx.productId,
          productName: tx.productName,
          unitPrice: tx.price,
          quantity: tx.weightKg,
          weightKg: tx.weightKg,
          subtotal: tx.totalPrice,
        ),
      ],
      payment: PaymentModel(
        id: 'pay_$normalizedId',
        orderId: normalizedId,
        subtotal: tx.totalPrice,
        serviceFee: 0,
        totalAmount: tx.totalPrice,
        method: tx.totalPrice == 0
            ? PaymentMethod.free
            : PaymentMethod.codPickup,
        status: domainStatus == domain.UnifiedOrderStatus.completed
            ? PaymentStatus.paid
            : (domainStatus == domain.UnifiedOrderStatus.cancelled
                ? PaymentStatus.refunded
                : PaymentStatus.pending),
      ),
      pickup: PickupModel(
        orderId: normalizedId,
        pickupCode: normalizedId,
        qrPayload: normalizedId,
        method: tx.pickupMethod,
        scheduleLabel: 'Hari ini',
        pickupTime: tx.pickupTime,
        notes: tx.notes ?? '',
        status: domainStatus == domain.UnifiedOrderStatus.completed
            ? PickupStatus.pickedUp
            : (domainStatus == domain.UnifiedOrderStatus.readyForPickup
                ? PickupStatus.readyForPickup
                : (domainStatus == domain.UnifiedOrderStatus.cancelled
                    ? PickupStatus.cancelled
                    : PickupStatus.scheduled)),
      ),
      status: domainStatus,
      createdAt: tx.createdAt,
      updatedAt: DateTime.now(),
      notes: tx.notes ?? '',
      cancellationReason: tx.status == SellerTransactionStatus.dibatalkan
          ? tx.notes
          : null,
      imageAsset: tx.imageAsset,
    );
  }

  static int _parseWeightKg(String? displayQuantity) {
    if (displayQuantity == null) return 1;
    final match = RegExp(r'\d+').firstMatch(displayQuantity);
    if (match == null) return 1;
    return int.tryParse(match.group(0)!) ?? 1;
  }

  static FeedProduct _fallbackFeedProduct({
    required String id,
    required String sellerName,
    required String productName,
    required int price,
    required String priceUnit,
    required double distanceKm,
    required String locationAddress,
    required int stockKg,
  }) {
    return ProductUiMapper.toFeedProduct(
      ProductModel(
        id: id,
        sellerId: '',
        sellerName: sellerName,
        name: productName,
        category: 'Sayur & Buah',
        stockLabel: '$stockKg Kg',
        price: price,
        priceUnit: priceUnit,
        distanceKm: distanceKm,
        status: 'Tersedia',
        locationAddress: locationAddress,
        maxStockKg: stockKg,
      ),
    ).copyWith();
  }
}
