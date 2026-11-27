enum ProductAvailabilityStatus {
  available('available', 'Tersedia'),
  almostOut('almost_out', 'Hampir habis'),
  immediate('immediate', 'Segera'),
  outOfStock('out_of_stock', 'Stok Habis'),
  inactive('inactive', 'Nonaktif');

  const ProductAvailabilityStatus(this.code, this.label);

  final String code;
  final String label;

  static ProductAvailabilityStatus fromString(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'hampir habis':
      case 'almost_out':
        return ProductAvailabilityStatus.almostOut;
      case 'segera':
      case 'immediate':
        return ProductAvailabilityStatus.immediate;
      case 'stok habis':
      case 'out_of_stock':
        return ProductAvailabilityStatus.outOfStock;
      case 'nonaktif':
      case 'inactive':
        return ProductAvailabilityStatus.inactive;
      case 'tersedia':
      case 'available':
      default:
        return ProductAvailabilityStatus.available;
    }
  }
}

/// Core domain model representing a surplus feed/food product linked by [sellerId].
class ProductModel {
  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.name,
    required this.category,
    required this.stockLabel,
    required this.price,
    this.priceUnit = '/Kg',
    required this.distanceKm,
    required this.status,
    this.isFree = false,
    this.readyTime,
    this.remainingTime,
    this.condition = 'Layak olah / pakan ternak',
    this.locationAddress = 'Bandar Lampung',
    this.operatingHours = 'Setiap Hari, 08.00 - 20.00 WIB',
    this.pickupShift,
    this.isOpen = true,
    this.maxStockKg = 10,
    this.badgeText,
    this.imageAsset,
    this.photos = const [],
    this.description =
        'Bahan pakan sisa produksi atau sortir harian berkualitas dan cocok untuk pakan ternak maupun olahan pakan fermentasi.',
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final String name;
  final String category;
  final String stockLabel;
  final int price;
  final String priceUnit;
  final double distanceKm;
  final String status;
  final bool isFree;
  final String? readyTime;
  final String? remainingTime;
  final String condition;
  final String locationAddress;
  final String operatingHours;
  final String? pickupShift;
  final bool isOpen;
  final int maxStockKg;
  final String? badgeText;
  final String? imageAsset;
  final List<String> photos;
  final String description;

  bool get isActive => status != 'Nonaktif' && status != 'Stok Habis';

  bool get isBuyerVisible =>
      status != 'Nonaktif' && status != 'Stok Habis' && maxStockKg > 0;

  ProductAvailabilityStatus get availabilityStatus =>
      ProductAvailabilityStatus.fromString(status);

  ProductModel copyWith({
    String? id,
    String? sellerId,
    String? sellerName,
    String? name,
    String? category,
    String? stockLabel,
    int? price,
    String? priceUnit,
    double? distanceKm,
    String? status,
    bool? isFree,
    String? readyTime,
    String? remainingTime,
    String? condition,
    String? locationAddress,
    String? operatingHours,
    String? pickupShift,
    bool? isOpen,
    int? maxStockKg,
    String? badgeText,
    String? imageAsset,
    List<String>? photos,
    String? description,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      name: name ?? this.name,
      category: category ?? this.category,
      stockLabel: stockLabel ?? this.stockLabel,
      price: price ?? this.price,
      priceUnit: priceUnit ?? this.priceUnit,
      distanceKm: distanceKm ?? this.distanceKm,
      status: status ?? this.status,
      isFree: isFree ?? this.isFree,
      readyTime: readyTime ?? this.readyTime,
      remainingTime: remainingTime ?? this.remainingTime,
      condition: condition ?? this.condition,
      locationAddress: locationAddress ?? this.locationAddress,
      operatingHours: operatingHours ?? this.operatingHours,
      pickupShift: pickupShift ?? this.pickupShift,
      isOpen: isOpen ?? this.isOpen,
      maxStockKg: maxStockKg ?? this.maxStockKg,
      badgeText: badgeText ?? this.badgeText,
      imageAsset: imageAsset ?? this.imageAsset,
      photos: photos ?? this.photos,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'name': name,
      'category': category,
      'stockLabel': stockLabel,
      'price': price,
      'priceUnit': priceUnit,
      'distanceKm': distanceKm,
      'status': status,
      'isFree': isFree,
      'readyTime': readyTime,
      'remainingTime': remainingTime,
      'condition': condition,
      'locationAddress': locationAddress,
      'operatingHours': operatingHours,
      'pickupShift': pickupShift,
      'isOpen': isOpen,
      'maxStockKg': maxStockKg,
      'badgeText': badgeText,
      'imageAsset': imageAsset,
      'photos': photos,
      'description': description,
    };
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String? ?? '',
      sellerId: json['sellerId'] as String? ?? 'seller_001',
      sellerName: json['sellerName'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      stockLabel: json['stockLabel'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      priceUnit: json['priceUnit'] as String? ?? '/Kg',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'Tersedia',
      isFree: json['isFree'] as bool? ?? false,
      readyTime: json['readyTime'] as String?,
      remainingTime: json['remainingTime'] as String?,
      condition:
          json['condition'] as String? ?? 'Layak olah / pakan ternak',
      locationAddress:
          json['locationAddress'] as String? ?? 'Bandar Lampung',
      operatingHours: json['operatingHours'] as String? ??
          'Setiap Hari, 08.00 - 20.00 WIB',
      pickupShift: json['pickupShift'] as String?,
      isOpen: json['isOpen'] as bool? ?? true,
      maxStockKg: (json['maxStockKg'] as num?)?.toInt() ?? 0,
      badgeText: json['badgeText'] as String?,
      imageAsset: json['imageAsset'] as String?,
      photos: (json['photos'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: json['description'] as String? ?? '',
    );
  }
}
