enum PaymentMethod {
  codPickup('cod_pickup', 'Bayar di Tempat (COD)'),
  qris('qris', 'QRIS'),
  bankTransfer('bank_transfer', 'Transfer Bank'),
  free('free', 'Gratis');

  const PaymentMethod(this.code, this.label);

  final String code;
  final String label;

  static PaymentMethod fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'qris':
        return PaymentMethod.qris;
      case 'bank_transfer':
      case 'banktransfer':
        return PaymentMethod.bankTransfer;
      case 'free':
      case 'gratis':
        return PaymentMethod.free;
      case 'cod_pickup':
      case 'codpickup':
      default:
        return PaymentMethod.codPickup;
    }
  }
}

enum PaymentStatus {
  pending('pending', 'Menunggu Pembayaran'),
  paid('paid', 'Lunas'),
  refunded('refunded', 'Dikembalikan'),
  failed('failed', 'Gagal');

  const PaymentStatus(this.code, this.label);

  final String code;
  final String label;

  static PaymentStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'paid':
      case 'lunas':
        return PaymentStatus.paid;
      case 'refunded':
      case 'dikembalikan':
        return PaymentStatus.refunded;
      case 'failed':
      case 'gagal':
        return PaymentStatus.failed;
      case 'pending':
      default:
        return PaymentStatus.pending;
    }
  }
}

/// Core domain model representing payment details linked to an order via [orderId].
class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.orderId,
    required this.subtotal,
    this.serviceFee = 0,
    required this.totalAmount,
    this.method = PaymentMethod.codPickup,
    this.status = PaymentStatus.pending,
    this.paidAt,
  });

  final String id;
  final String orderId;
  final int subtotal;
  final int serviceFee;
  final int totalAmount;
  final PaymentMethod method;
  final PaymentStatus status;
  final DateTime? paidAt;

  PaymentModel copyWith({
    String? id,
    String? orderId,
    int? subtotal,
    int? serviceFee,
    int? totalAmount,
    PaymentMethod? method,
    PaymentStatus? status,
    DateTime? paidAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      subtotal: subtotal ?? this.subtotal,
      serviceFee: serviceFee ?? this.serviceFee,
      totalAmount: totalAmount ?? this.totalAmount,
      method: method ?? this.method,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'subtotal': subtotal,
      'serviceFee': serviceFee,
      'totalAmount': totalAmount,
      'method': method.code,
      'status': status.code,
      'paidAt': paidAt?.toIso8601String(),
    };
  }

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final paidAtRaw = json['paidAt'] as String?;
    return PaymentModel(
      id: json['id'] as String? ?? '',
      orderId: json['orderId'] as String? ?? '',
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      serviceFee: (json['serviceFee'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      method: PaymentMethod.fromString(json['method'] as String?),
      status: PaymentStatus.fromString(json['status'] as String?),
      paidAt: paidAtRaw != null ? DateTime.tryParse(paidAtRaw) : null,
    );
  }
}
