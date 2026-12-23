import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/blood_request_model.dart';
import '../local/hive_init.dart';

class RequestRepository {
  Box<String> get _box => Hive.box<String>(HiveInit.requestsBox);

  Future<List<BloodRequestModel>> getRequests() async {
    try {
      if (_box.isEmpty) return [];
      return _box.values.map((raw) => BloodRequestModel.fromMap(jsonDecode(raw))).toList();
    } catch (e) {
      throw 'فشل تحميل طلبات الدم: $e';
    }
  }

  Future<BloodRequestModel?> getRequestById(String id) async {
    try {
      final raw = _box.get(id);
      if (raw == null) return null;
      return BloodRequestModel.fromMap(jsonDecode(raw));
    } catch (e) {
      return null;
    }
  }

  Future<void> saveRequest(BloodRequestModel request) async {
    try {
      await _box.put(request.id, jsonEncode(request.toMap()));
    } catch (e) {
      throw 'فشل حفظ طلب الدم: $e';
    }
  }

  Future<void> updateStatus(String requestId, String status, {bool? isFulfilled}) async {
    try {
      final raw = _box.get(requestId);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['status'] = status;
        if (isFulfilled != null) {
          map['isFulfilled'] = isFulfilled;
        }
        await _box.put(requestId, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث حالة الطلب: $e';
    }
  }

  Future<void> updateUnitsCollected(String requestId, int collected) async {
    try {
      final raw = _box.get(requestId);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['unitsCollected'] = collected;
        await _box.put(requestId, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث عدد الأكياس المجمعة: $e';
    }
  }
}
