enum SellerTransactionStatus {
  menungguKonfirmasi,
  menungguPengambilan,
  selesai,
  dibatalkan,
}

extension SellerTransactionStatusX on SellerTransactionStatus {
  String get label {
    switch (this) {
      case SellerTransactionStatus.menungguKonfirmasi:
        return 'Menunggu Konfirmasi';
      case SellerTransactionStatus.menungguPengambilan:
        return 'Menunggu Pengambilan';
      case SellerTransactionStatus.selesai:
        return 'Selesai';
      case SellerTransactionStatus.dibatalkan:
        return 'Dibatalkan';
    }
  }
}

class SellerTransactionModel {
  final String id;
  final String buyerName;
  final String productId;
  final String productName;
  final int quantity;
  final int weightKg;
  final int price;
  final int totalPrice;
  final String pickupTime;
  final String pickupMethod;
  final String orderTime;
  final SellerTransactionStatus status;
  final DateTime createdAt;
  final String? imageAsset;
  final String? notes;

  const SellerTransactionModel({
    required this.id,
    required this.buyerName,
    required this.productId,
    required this.productName,
    this.quantity = 1,
    required this.weightKg,
    required this.price,
    required this.totalPrice,
    required this.pickupTime,
    this.pickupMethod = 'Ambil di toko',
    this.orderTime = 'Hari ini, 09.24',
    required this.status,
    required this.createdAt,
    this.imageAsset,
    this.notes,
  });

  String get formattedPrice {
    final str = totalPrice.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  String get formattedItemAndWeight {
    return '${weightKg}Kg $productName';
  }

  SellerTransactionModel copyWith({
    String? id,
    String? buyerName,
    String? productId,
    String? productName,
    int? quantity,
    int? weightKg,
    int? price,
    int? totalPrice,
    String? pickupTime,
    String? pickupMethod,
    String? orderTime,
    SellerTransactionStatus? status,
    DateTime? createdAt,
    String? imageAsset,
    String? notes,
  }) {
    return SellerTransactionModel(
      id: id ?? this.id,
      buyerName: buyerName ?? this.buyerName,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      weightKg: weightKg ?? this.weightKg,
      price: price ?? this.price,
      totalPrice: totalPrice ?? this.totalPrice,
      pickupTime: pickupTime ?? this.pickupTime,
      pickupMethod: pickupMethod ?? this.pickupMethod,
      orderTime: orderTime ?? this.orderTime,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      imageAsset: imageAsset ?? this.imageAsset,
      notes: notes ?? this.notes,
    );
  }
}
