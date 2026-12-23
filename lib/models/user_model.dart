class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String bloodType;
  final String city;
  final bool isDonor;
  final bool isAvailable;
  final String lastDonationDate;
  final int donationCount;
  final int totalPoints;
  final String role; // 'donor', 'requester', 'admin'
  final List<String> chronicDiseases;
  final double weight;
  final bool eligibleToDonate;

  // New Hive persistence & auth fields
  final String passwordHash;
  final String passwordSalt;
  final String area;
  final int age;
  final double weightKg;
  final bool isVerified;
  final String staffApprovalStatus; // 'none', 'pending', 'approved', 'rejected'
  final String? staffTitle;
  final String createdAt;

  const UserModel({
    required this.id,
    required this.name,
    this.email = '',
    required this.phone,
    required this.bloodType,
    required this.city,
    this.isDonor = true,
    this.isAvailable = true,
    this.lastDonationDate = '',
    this.donationCount = 3,
    this.totalPoints = 450,
    this.role = 'donor',
    this.chronicDiseases = const [],
    this.weight = 72.0,
    this.eligibleToDonate = true,
    this.passwordHash = '',
    this.passwordSalt = '',
    this.area = 'حي العقاد',
    this.age = 25,
    this.weightKg = 72.0,
    this.isVerified = true,
    this.staffApprovalStatus = 'none',
    this.staffTitle,
    this.createdAt = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'bloodType': bloodType,
      'city': city,
      'isDonor': isDonor,
      'isAvailable': isAvailable,
      'lastDonationDate': lastDonationDate,
      'donationCount': donationCount,
      'totalPoints': totalPoints,
      'role': role,
      'chronicDiseases': chronicDiseases,
      'weight': weight,
      'eligibleToDonate': eligibleToDonate,
      'passwordHash': passwordHash,
      'passwordSalt': passwordSalt,
      'area': area,
      'age': age,
      'weightKg': weightKg,
      'isVerified': isVerified,
      'staffApprovalStatus': staffApprovalStatus,
      'staffTitle': staffTitle,
      'createdAt': createdAt,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      bloodType: map['bloodType'] ?? 'O+',
      city: map['city'] ?? 'أسوان',
      isDonor: map['isDonor'] ?? true,
      isAvailable: map['isAvailable'] ?? true,
      lastDonationDate: map['lastDonationDate'] ?? '',
      donationCount: map['donationCount'] ?? 0,
      totalPoints: map['totalPoints'] ?? 0,
      role: map['role'] ?? 'donor',
      chronicDiseases: List<String>.from(map['chronicDiseases'] ?? []),
      weight: (map['weight'] ?? 72.0).toDouble(),
      eligibleToDonate: map['eligibleToDonate'] ?? true,
      passwordHash: map['passwordHash'] ?? '',
      passwordSalt: map['passwordSalt'] ?? '',
      area: map['area'] ?? 'حي العقاد',
      age: map['age'] ?? 25,
      weightKg: (map['weightKg'] ?? 72.0).toDouble(),
      isVerified: map['isVerified'] ?? true,
      staffApprovalStatus: map['staffApprovalStatus'] ?? 'none',
      staffTitle: map['staffTitle'],
      createdAt: map['createdAt'] ?? '',
    );
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? bloodType,
    String? city,
    bool? isDonor,
    bool? isAvailable,
    String? lastDonationDate,
    int? donationCount,
    int? totalPoints,
    String? role,
    List<String>? chronicDiseases,
    double? weight,
    bool? eligibleToDonate,
    String? passwordHash,
    String? passwordSalt,
    String? area,
    int? age,
    double? weightKg,
    bool? isVerified,
    String? staffApprovalStatus,
    String? staffTitle,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bloodType: bloodType ?? this.bloodType,
      city: city ?? this.city,
      isDonor: isDonor ?? this.isDonor,
      isAvailable: isAvailable ?? this.isAvailable,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      donationCount: donationCount ?? this.donationCount,
      totalPoints: totalPoints ?? this.totalPoints,
      role: role ?? this.role,
      chronicDiseases: chronicDiseases ?? this.chronicDiseases,
      weight: weight ?? this.weight,
      eligibleToDonate: eligibleToDonate ?? this.eligibleToDonate,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      area: area ?? this.area,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      isVerified: isVerified ?? this.isVerified,
      staffApprovalStatus: staffApprovalStatus ?? this.staffApprovalStatus,
      staffTitle: staffTitle ?? this.staffTitle,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
