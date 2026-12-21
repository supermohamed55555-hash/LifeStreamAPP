class BloodRequestModel {
  final String id;
  final String hospitalId;
  final String hospitalName;
  final String patientName;
  final String bloodType;
  final int unitsNeeded;
  final int unitsCollected;
  final String urgencyLevel; // 'حرجة جداً', 'عاجلة', 'متوسطة'
  final String locationAddress;
  final String contactPhone;
  final String notes;
  final String createdAt;
  final bool isFulfilled;
  final String doctorName;
  final String patientRoom;
  final double distanceKm;

  // New persistence fields
  final String status; // 'pending', 'active', 'rejected', 'closed'
  final String createdBy; // userId
  final String deadline;

  const BloodRequestModel({
    required this.id,
    required this.hospitalId,
    required this.hospitalName,
    required this.patientName,
    required this.bloodType,
    required this.unitsNeeded,
    this.unitsCollected = 0,
    required this.urgencyLevel,
    required this.locationAddress,
    required this.contactPhone,
    required this.notes,
    required this.createdAt,
    this.isFulfilled = false,
    this.doctorName = 'د. أحمد ناصر',
    this.patientRoom = 'قسم الطوارئ - غرفة 4',
    this.distanceKm = 2.4,
    this.status = 'active',
    this.createdBy = '',
    this.deadline = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hospitalId': hospitalId,
      'hospitalName': hospitalName,
      'patientName': patientName,
      'bloodType': bloodType,
      'unitsNeeded': unitsNeeded,
      'unitsCollected': unitsCollected,
      'urgencyLevel': urgencyLevel,
      'locationAddress': locationAddress,
      'contactPhone': contactPhone,
      'notes': notes,
      'createdAt': createdAt,
      'isFulfilled': isFulfilled,
      'doctorName': doctorName,
      'patientRoom': patientRoom,
      'distanceKm': distanceKm,
      'status': status,
      'createdBy': createdBy,
      'deadline': deadline,
    };
  }

  factory BloodRequestModel.fromMap(Map<String, dynamic> map) {
    return BloodRequestModel(
      id: map['id'] ?? '',
      hospitalId: map['hospitalId'] ?? '',
      hospitalName: map['hospitalName'] ?? '',
      patientName: map['patientName'] ?? '',
      bloodType: map['bloodType'] ?? 'O+',
      unitsNeeded: map['unitsNeeded'] ?? 1,
      unitsCollected: map['unitsCollected'] ?? 0,
      urgencyLevel: map['urgencyLevel'] ?? 'عاجل',
      locationAddress: map['locationAddress'] ?? 'أسوان',
      contactPhone: map['contactPhone'] ?? '',
      notes: map['notes'] ?? '',
      createdAt: map['createdAt'] ?? '',
      isFulfilled: map['isFulfilled'] ?? false,
      doctorName: map['doctorName'] ?? 'د. أحمد ناصر',
      patientRoom: map['patientRoom'] ?? 'قسم الطوارئ',
      distanceKm: (map['distanceKm'] ?? 2.4).toDouble(),
      status: map['status'] ?? 'active',
      createdBy: map['createdBy'] ?? '',
      deadline: map['deadline'] ?? '',
    );
  }

  BloodRequestModel copyWith({
    String? id,
    String? hospitalId,
    String? hospitalName,
    String? patientName,
    String? bloodType,
    int? unitsNeeded,
    int? unitsCollected,
    String? urgencyLevel,
    String? locationAddress,
    String? contactPhone,
    String? notes,
    String? createdAt,
    bool? isFulfilled,
    String? doctorName,
    String? patientRoom,
    double? distanceKm,
    String? status,
    String? createdBy,
    String? deadline,
  }) {
    return BloodRequestModel(
      id: id ?? this.id,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalName: hospitalName ?? this.hospitalName,
      patientName: patientName ?? this.patientName,
      bloodType: bloodType ?? this.bloodType,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      unitsCollected: unitsCollected ?? this.unitsCollected,
      urgencyLevel: urgencyLevel ?? this.urgencyLevel,
      locationAddress: locationAddress ?? this.locationAddress,
      contactPhone: contactPhone ?? this.contactPhone,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      isFulfilled: isFulfilled ?? this.isFulfilled,
      doctorName: doctorName ?? this.doctorName,
      patientRoom: patientRoom ?? this.patientRoom,
      distanceKm: distanceKm ?? this.distanceKm,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      deadline: deadline ?? this.deadline,
    );
  }
}
