/// Core domain model representing an individual line item within an order.
class OrderItemModel {
  const OrderItemModel({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.unitPrice,
    this.priceUnit = '/Kg',
    required this.quantity,
    required this.weightKg,
    required this.subtotal,
  });

  final String id;
  final String orderId;
  final String productId;
  final String productName;
  final int unitPrice;
  final String priceUnit;
  final int quantity;
  final int weightKg;
  final int subtotal;

  OrderItemModel copyWith({
    String? id,
    String? orderId,
    String? productId,
    String? productName,
    int? unitPrice,
    String? priceUnit,
    int? quantity,
    int? weightKg,
    int? subtotal,
  }) {
    return OrderItemModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unitPrice: unitPrice ?? this.unitPrice,
      priceUnit: priceUnit ?? this.priceUnit,
      quantity: quantity ?? this.quantity,
      weightKg: weightKg ?? this.weightKg,
      subtotal: subtotal ?? this.subtotal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'productId': productId,
      'productName': productName,
      'unitPrice': unitPrice,
      'priceUnit': priceUnit,
      'quantity': quantity,
      'weightKg': weightKg,
      'subtotal': subtotal,
    };
  }

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      priceUnit: json['priceUnit'] as String? ?? '/Kg',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      weightKg: (json['weightKg'] as num?)?.toInt() ?? 1,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
    );
  }
}
