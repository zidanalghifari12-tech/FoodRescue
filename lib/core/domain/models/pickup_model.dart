enum PickupStatus {
  scheduled('scheduled', 'Terjadwal'),
  readyForPickup('ready_for_pickup', 'Siap Diambil'),
  pickedUp('picked_up', 'Sudah Diambil'),
  cancelled('cancelled', 'Dibatalkan');

  const PickupStatus(this.code, this.label);

  final String code;
  final String label;

  static PickupStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'ready_for_pickup':
      case 'readyforpickup':
        return PickupStatus.readyForPickup;
      case 'picked_up':
      case 'pickedup':
        return PickupStatus.pickedUp;
      case 'cancelled':
        return PickupStatus.cancelled;
      case 'scheduled':
      default:
        return PickupStatus.scheduled;
    }
  }
}

/// Core domain model representing pickup verification details linked by [orderId].
class PickupModel {
  const PickupModel({
    required this.orderId,
    required this.pickupCode,
    this.pickupToken = '',
    required this.qrPayload,
    this.method = 'Ambil di toko',
    this.scheduleLabel = 'Hari ini',
    this.pickupTime = 'Hari ini, 17:00 WIB',
    this.deadlineLabel = 'Sebelum 17:00 WIB',
    this.notes = '',
    this.status = PickupStatus.scheduled,
    this.verifiedAt,
    this.verifiedBySellerId,
    this.isTokenUsed = false,
    this.tokenUsedAt,
  });

  final String orderId;
  final String pickupCode;
  final String pickupToken;
  final String qrPayload;
  final String method;
  final String scheduleLabel;
  final String pickupTime;
  final String deadlineLabel;
  final String notes;
  final PickupStatus status;
  final DateTime? verifiedAt;
  final String? verifiedBySellerId;
  final bool isTokenUsed;
  final DateTime? tokenUsedAt;

  PickupModel copyWith({
    String? orderId,
    String? pickupCode,
    String? pickupToken,
    String? qrPayload,
    String? method,
    String? scheduleLabel,
    String? pickupTime,
    String? deadlineLabel,
    String? notes,
    PickupStatus? status,
    DateTime? verifiedAt,
    String? verifiedBySellerId,
    bool? isTokenUsed,
    DateTime? tokenUsedAt,
  }) {
    return PickupModel(
      orderId: orderId ?? this.orderId,
      pickupCode: pickupCode ?? this.pickupCode,
      pickupToken: pickupToken ?? this.pickupToken,
      qrPayload: qrPayload ?? this.qrPayload,
      method: method ?? this.method,
      scheduleLabel: scheduleLabel ?? this.scheduleLabel,
      pickupTime: pickupTime ?? this.pickupTime,
      deadlineLabel: deadlineLabel ?? this.deadlineLabel,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBySellerId: verifiedBySellerId ?? this.verifiedBySellerId,
      isTokenUsed: isTokenUsed ?? this.isTokenUsed,
      tokenUsedAt: tokenUsedAt ?? this.tokenUsedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'pickupCode': pickupCode,
      'pickupToken': pickupToken,
      'qrPayload': qrPayload,
      'method': method,
      'scheduleLabel': scheduleLabel,
      'pickupTime': pickupTime,
      'deadlineLabel': deadlineLabel,
      'notes': notes,
      'status': status.code,
      'verifiedAt': verifiedAt?.toIso8601String(),
      'verifiedBySellerId': verifiedBySellerId,
      'isTokenUsed': isTokenUsed,
      'tokenUsedAt': tokenUsedAt?.toIso8601String(),
    };
  }

  factory PickupModel.fromJson(Map<String, dynamic> json) {
    final verifiedAtRaw = json['verifiedAt'] as String?;
    final tokenUsedAtRaw = json['tokenUsedAt'] as String?;
    return PickupModel(
      orderId: json['orderId'] as String? ?? '',
      pickupCode: json['pickupCode'] as String? ?? '',
      pickupToken: json['pickupToken'] as String? ?? '',
      qrPayload: json['qrPayload'] as String? ?? '',
      method: json['method'] as String? ?? 'Ambil di toko',
      scheduleLabel: json['scheduleLabel'] as String? ?? 'Hari ini',
      pickupTime: json['pickupTime'] as String? ?? 'Hari ini, 17:00 WIB',
      deadlineLabel: json['deadlineLabel'] as String? ?? 'Sebelum 17:00 WIB',
      notes: json['notes'] as String? ?? '',
      status: PickupStatus.fromString(json['status'] as String?),
      verifiedAt:
          verifiedAtRaw != null ? DateTime.tryParse(verifiedAtRaw) : null,
      verifiedBySellerId: json['verifiedBySellerId'] as String?,
      isTokenUsed: json['isTokenUsed'] as bool? ?? false,
      tokenUsedAt:
          tokenUsedAtRaw != null ? DateTime.tryParse(tokenUsedAtRaw) : null,
    );
  }
}
