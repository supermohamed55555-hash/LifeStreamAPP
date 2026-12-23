import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/user_model.dart';
import '../local/hive_init.dart';

class UserRepository {
  Box<String> get _box => Hive.box<String>(HiveInit.usersBox);

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(salt + password);
    return sha256.convert(bytes).toString();
  }

  Future<UserModel?> getUserById(String id) async {
    try {
      final raw = _box.get(id);
      if (raw == null) return null;
      return UserModel.fromMap(jsonDecode(raw));
    } catch (e) {
      return null;
    }
  }

  Future<List<UserModel>> getAllUsers() async {
    try {
      return _box.values.map((raw) => UserModel.fromMap(jsonDecode(raw))).toList();
    } catch (e) {
      return [];
    }
  }

  Future<UserModel?> register({
    required String name,
    required String phone,
    required String password,
    required String bloodType,
    required String city,
    String area = 'حي العقاد',
    int age = 25,
    double weightKg = 70.0,
  }) async {
    try {
      final existing = _box.values.any((raw) {
        final map = jsonDecode(raw);
        return map['phone'] == phone;
      });

      if (existing) {
        throw 'رقم الهاتف مسجل مسبقاً في النظام';
      }

      final id = 'user_${DateTime.now().millisecondsSinceEpoch}';
      final salt = 'salt_${DateTime.now().millisecondsSinceEpoch}';
      final passwordHash = _hashPassword(password, salt);

      final user = UserModel(
        id: id,
        name: name,
        email: '$phone@lifestream.com',
        phone: phone,
        bloodType: bloodType,
        city: city,
        area: area,
        age: age,
        weightKg: weightKg,
        passwordHash: passwordHash,
        passwordSalt: salt,
        role: 'donor',
        isAvailable: true,
        isVerified: true,
        createdAt: DateTime.now().toIso8601String(),
      );

      await _box.put(id, jsonEncode(user.toMap()));
      return user;
    } catch (e) {
      rethrow;
    }
  }

  Future<UserModel?> login(String phone, String password) async {
    try {
      for (var raw in _box.values) {
        final map = jsonDecode(raw);
        if (map['phone'] == phone) {
          final salt = map['passwordSalt'] ?? '';
          final expectedHash = _hashPassword(password, salt);
          if (expectedHash == map['passwordHash']) {
            return UserModel.fromMap(map);
          }
        }
      }
      throw 'رقم الهاتف أو كلمة المرور غير صحيحة';
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateProfile(UserModel user) async {
    try {
      await _box.put(user.id, jsonEncode(user.toMap()));
    } catch (e) {
      throw 'فشل تحديث البيانات الشخصية: $e';
    }
  }

  Future<void> setAvailability(String userId, bool isAvailable) async {
    try {
      final raw = _box.get(userId);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['isAvailable'] = isAvailable;
        await _box.put(userId, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث حالة الاستعداد: $e';
    }
  }

  Future<List<UserModel>> getPendingStaff() async {
    try {
      final users = await getAllUsers();
      return users.where((u) => u.staffApprovalStatus == 'pending').toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> updateStaffStatus(String userId, String status) async {
    try {
      final raw = _box.get(userId);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['staffApprovalStatus'] = status;
        if (status == 'approved') {
          map['isVerified'] = true;
        }
        await _box.put(userId, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث حالة الكادر الطبي: $e';
    }
  }
}
