import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'hive_init.dart';

class SeedData {
  static String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(salt + password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static Future<void> seedIfNeeded() async {
    final settingsBox = Hive.box(HiveInit.settingsBox);
    final seeded = settingsBox.get('seeded_v1', defaultValue: false);
    if (seeded) return;

    final usersBox = Hive.box<String>(HiveInit.usersBox);
    final hospitalsBox = Hive.box<String>(HiveInit.hospitalsBox);
    final requestsBox = Hive.box<String>(HiveInit.requestsBox);
    final donationsBox = Hive.box<String>(HiveInit.donationsBox);
    final notificationsBox = Hive.box<String>(HiveInit.notificationsBox);

    // 1. Seed Hospitals
    final hospitals = [
      {
        'id': 'hosp_1',
        'name': 'مستشفى أسوان الجامعي',
        'address': 'طريق المطار، مدينة أسوان',
        'phone': '0972345678',
        'latitude': 24.0889,
        'longitude': 32.8998,
        'urgentBloodTypes': ['O-', 'B+', 'A+'],
        'requiredUnits': 3,
        'distanceKm': 2.4,
        'isVerified': true,
        'workingHours': '24 ساعة / 7 أيام',
        'stock': {'O-': 2, 'B+': 14, 'O+': 52, 'A+': 38},
        'stockStatusLabel': 'مستقر',
        'stockPercent': 78,
      },
      {
        'id': 'hosp_2',
        'name': 'مستشفى أسوان التخصصي (الصداقة)',
        'address': 'حي الصداقة الجديدة، أسوان',
        'phone': '0972456789',
        'latitude': 24.1120,
        'longitude': 32.9100,
        'urgentBloodTypes': ['A+', 'B-', 'A-'],
        'requiredUnits': 2,
        'distanceKm': 5.1,
        'isVerified': true,
        'workingHours': '24 ساعة / 7 أيام',
        'stock': {'O+': 22, 'B-': 1, 'A-': 6, 'AB+': 11},
        'stockStatusLabel': 'متوسط',
        'stockPercent': 51,
      },
      {
        'id': 'hosp_3',
        'name': 'مستشفى التأمين الصحي أسوان',
        'address': 'شارع كورنيش النيل، أسوان',
        'phone': '0972233445',
        'latitude': 24.0933,
        'longitude': 32.8931,
        'urgentBloodTypes': ['O+', 'AB-'],
        'requiredUnits': 4,
        'distanceKm': 3.8,
        'isVerified': true,
        'workingHours': '08:00 ص - 08:00 م',
        'stock': {'O+': 18, 'AB-': 2, 'B+': 8},
        'stockStatusLabel': 'مستقر',
        'stockPercent': 65,
      },
      {
        'id': 'hosp_4',
        'name': 'مستشفى كوم أمبو المركزي',
        'address': 'كوم أمبو، محافظة أسوان',
        'phone': '0973556677',
        'latitude': 24.4752,
        'longitude': 32.9525,
        'urgentBloodTypes': ['B-', 'O-'],
        'requiredUnits': 5,
        'distanceKm': 45.0,
        'isVerified': true,
        'workingHours': '24 ساعة / 7 أيام',
        'stock': {'B-': 1, 'O-': 0, 'A+': 12},
        'stockStatusLabel': 'حرج',
        'stockPercent': 29,
      },
      {
        'id': 'hosp_5',
        'name': 'بنك دم مستشفى الحميات',
        'address': 'منطقة الحميات، أسوان',
        'phone': '0972112233',
        'latitude': 24.0811,
        'longitude': 32.8900,
        'urgentBloodTypes': ['O-', 'AB+'],
        'requiredUnits': 2,
        'distanceKm': 1.9,
        'isVerified': true,
        'workingHours': '24 ساعة / 7 أيام',
        'stock': {'O-': 1, 'AB+': 4, 'B+': 9},
        'stockStatusLabel': 'حرج',
        'stockPercent': 29,
      },
    ];

    for (var h in hospitals) {
      await hospitalsBox.put(h['id'], jsonEncode(h));
    }

    // 2. Seed Users
    const saltDemo = 'salt_ahmed_123';
    const saltAdmin = 'salt_admin_999';
    const saltStaff = 'salt_staff_555';

    final users = [
      {
        'id': 'user_donor_1',
        'name': 'أحمد مصطفى التوني',
        'phone': '01012345678',
        'passwordHash': _hashPassword('12345678', saltDemo),
        'passwordSalt': saltDemo,
        'role': 'donor',
        'bloodType': 'O-',
        'city': 'أسوان',
        'area': 'حي العقاد',
        'age': 28,
        'weightKg': 75.0,
        'lastDonationDate': '15 يناير 2024',
        'donationCount': 6,
        'totalPoints': 450,
        'isAvailable': true,
        'isVerified': true,
        'staffApprovalStatus': 'none',
        'createdAt': '2023-01-10T10:00:00Z',
      },
      {
        'id': 'user_admin_1',
        'name': 'مسؤول المنظومة (الأدمن)',
        'phone': '01000000000',
        'passwordHash': _hashPassword('admin1234', saltAdmin),
        'passwordSalt': saltAdmin,
        'role': 'admin',
        'bloodType': 'O+',
        'city': 'أسوان',
        'area': 'الديوان العام',
        'age': 35,
        'weightKg': 80.0,
        'lastDonationDate': '',
        'donationCount': 0,
        'totalPoints': 0,
        'isAvailable': false,
        'isVerified': true,
        'staffApprovalStatus': 'approved',
        'createdAt': '2023-01-01T00:00:00Z',
      },
      {
        'id': 'user_staff_1',
        'name': 'د. هاني عبد الرحيم',
        'phone': '01111111111',
        'passwordHash': _hashPassword('staff1234', saltStaff),
        'passwordSalt': saltStaff,
        'role': 'donor',
        'bloodType': 'A+',
        'city': 'أسوان',
        'area': 'مستشفى أسوان الجامعي',
        'age': 40,
        'weightKg': 78.0,
        'lastDonationDate': '',
        'donationCount': 2,
        'totalPoints': 150,
        'isAvailable': true,
        'isVerified': false,
        'staffApprovalStatus': 'pending',
        'staffTitle': 'استشاري بنك الدم',
        'createdAt': '2024-02-01T12:00:00Z',
      },
    ];

    for (var u in users) {
      await usersBox.put(u['id'], jsonEncode(u));
    }

    // 3. Seed Blood Requests
    final requests = [
      {
        'id': 'req_1',
        'hospitalId': 'hosp_1',
        'hospitalName': 'مستشفى أسوان الجامعي',
        'patientName': 'حالة طارئة - قسم الجراحة',
        'bloodType': 'O-',
        'unitsNeeded': 3,
        'unitsCollected': 1,
        'urgencyLevel': 'حرجة جداً (طوارئ وعناية مركزة)',
        'locationAddress': 'طريق المطار، مدينة أسوان',
        'contactPhone': '01012345678',
        'notes': 'مطلوبة فوراً لعملية جراحية عاجلة بالدور الثاني.',
        'createdAt': 'منذ 14 دقيقة',
        'isFulfilled': false,
        'status': 'active',
        'doctorName': 'د. محمود أخواني',
        'patientRoom': 'العناية المركزة - غرفة 4',
        'distanceKm': 2.4,
        'createdBy': 'user_admin_1',
        'deadline': '2024-02-28T18:00:00Z',
      },
      {
        'id': 'req_2',
        'hospitalId': 'hosp_2',
        'hospitalName': 'مستشفى أسوان التخصصي بالصداقة',
        'patientName': 'قسم الأطفال الباسل',
        'bloodType': 'A+',
        'unitsNeeded': 2,
        'unitsCollected': 2,
        'urgencyLevel': 'عاجل خلال 24 ساعة',
        'locationAddress': 'حي الصداقة الجديدة',
        'contactPhone': '01098765432',
        'notes': 'حالة نقل دم دورية.',
        'createdAt': 'منذ ساعتين',
        'isFulfilled': true,
        'status': 'active',
        'doctorName': 'د. محمد إبراهيم',
        'patientRoom': 'قسم الأطفال',
        'distanceKm': 5.1,
        'createdBy': 'user_admin_1',
        'deadline': '2024-02-29T12:00:00Z',
      },
      {
        'id': 'req_3',
        'hospitalId': 'hosp_4',
        'hospitalName': 'مستشفى كوم أمبو المركزي',
        'patientName': 'حادث طريق السادات',
        'bloodType': 'A+',
        'unitsNeeded': 4,
        'unitsCollected': 0,
        'urgencyLevel': 'حرجة جداً (طوارئ وعناية مركزة)',
        'locationAddress': 'كوم أمبو، أسوان',
        'contactPhone': '01122334455',
        'notes': 'تتطلب تدخلاً جراحياً عاجلاً لإصابة بليغة.',
        'createdAt': 'بانتظار الاعتماد',
        'isFulfilled': false,
        'status': 'pending',
        'doctorName': 'د. حسام حسن',
        'patientRoom': 'الطوارئ',
        'distanceKm': 45.0,
        'createdBy': 'user_donor_1',
        'deadline': '2024-03-01T10:00:00Z',
      },
    ];

    for (var r in requests) {
      await requestsBox.put(r['id'], jsonEncode(r));
    }

    // 4. Seed Donations
    final donations = [
      {
        'id': 'don_1',
        'requestId': 'req_1',
        'donorId': 'user_donor_1',
        'status': 'confirmed',
        'verificationCode': 'ASW-DONOR-8942',
        'createdAt': '15 يناير 2024',
      },
      {
        'id': 'don_2',
        'requestId': 'req_2',
        'donorId': 'user_donor_1',
        'status': 'completed',
        'verificationCode': 'ASW-DONOR-7714',
        'createdAt': '10 أكتوبر 2023',
      },
    ];

    for (var d in donations) {
      await donationsBox.put(d['id'], jsonEncode(d));
    }

    // 5. Seed Notifications
    final notifications = [
      {
        'id': 'notif_1',
        'userId': 'user_donor_1',
        'type': 'criticalRequest',
        'title': 'نداء استغاثة عاجل لفصيلة O-',
        'body': 'مطلوب 3 أكياس دم عاجلة في مستشفى أسوان الجامعي.',
        'isRead': false,
        'relatedRequestId': 'req_1',
        'createdAt': 'منذ 14 دقيقة',
        'hospitalName': 'مستشفى أسوان الجامعي',
        'distanceText': 'يبعد 2.4 كم',
      },
      {
        'id': 'notif_2',
        'userId': 'user_donor_1',
        'type': 'thanks',
        'title': 'شهادة شكر وتقدير',
        'body': 'شكراً لتبرعك السابقة في مستشفى أسوان الجامعي.',
        'isRead': true,
        'relatedRequestId': 'don_1',
        'createdAt': '15 يناير 2024',
      },
      {
        'id': 'notif_3',
        'userId': 'user_donor_1',
        'type': 'medicalUpdate',
        'title': 'تحديث بنوك الدم بأسوان',
        'body': 'تم توفير المخزون الاستراتيجي لفصائل A+ و O+ بنجاح.',
        'isRead': true,
        'createdAt': 'أمس',
      },
      {
        'id': 'notif_4',
        'userId': 'user_donor_1',
        'type': 'fieldCampaign',
        'title': 'حملة تبرع كورنيش النيل',
        'body': 'انضم إلينا في حملة التبرع الميدانية أمام مستشفى الصداقة.',
        'isRead': false,
        'createdAt': 'قبل 3 أيام',
      },
    ];

    for (var n in notifications) {
      await notificationsBox.put(n['id'], jsonEncode(n));
    }

    await settingsBox.put('seeded_v1', true);
  }
}
