class HospitalModel {
  final String id;
  final String name;
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final List<String> urgentBloodTypes;
  final int requiredUnits;
  final double distanceKm;
  final bool isVerified;
  final String workingHours;
  final Map<String, int> stock;
  final String stockStatusLabel;
  final int stockPercent;

  const HospitalModel({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.urgentBloodTypes,
    required this.requiredUnits,
    required this.distanceKm,
    this.isVerified = true,
    this.workingHours = '24 ساعة / 7 أيام',
    this.stock = const {},
    this.stockStatusLabel = 'مستقر',
    this.stockPercent = 75,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'urgentBloodTypes': urgentBloodTypes,
      'requiredUnits': requiredUnits,
      'distanceKm': distanceKm,
      'isVerified': isVerified,
      'workingHours': workingHours,
      'stock': stock,
      'stockStatusLabel': stockStatusLabel,
      'stockPercent': stockPercent,
    };
  }

  factory HospitalModel.fromMap(Map<String, dynamic> map) {
    return HospitalModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      phone: map['phone'] ?? '',
      latitude: (map['latitude'] ?? 24.0889).toDouble(),
      longitude: (map['longitude'] ?? 32.8998).toDouble(),
      urgentBloodTypes: List<String>.from(map['urgentBloodTypes'] ?? []),
      requiredUnits: map['requiredUnits'] ?? 2,
      distanceKm: (map['distanceKm'] ?? 2.0).toDouble(),
      isVerified: map['isVerified'] ?? true,
      workingHours: map['workingHours'] ?? '24 ساعة / 7 أيام',
      stock: Map<String, int>.from(map['stock'] ?? {}),
      stockStatusLabel: map['stockStatusLabel'] ?? 'مستقر',
      stockPercent: map['stockPercent'] ?? 75,
    );
  }

  HospitalModel copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    double? latitude,
    double? longitude,
    List<String>? urgentBloodTypes,
    int? requiredUnits,
    double? distanceKm,
    bool? isVerified,
    String? workingHours,
    Map<String, int>? stock,
    String? stockStatusLabel,
    int? stockPercent,
  }) {
    return HospitalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      urgentBloodTypes: urgentBloodTypes ?? this.urgentBloodTypes,
      requiredUnits: requiredUnits ?? this.requiredUnits,
      distanceKm: distanceKm ?? this.distanceKm,
      isVerified: isVerified ?? this.isVerified,
      workingHours: workingHours ?? this.workingHours,
      stock: stock ?? this.stock,
      stockStatusLabel: stockStatusLabel ?? this.stockStatusLabel,
      stockPercent: stockPercent ?? this.stockPercent,
    );
  }
}
