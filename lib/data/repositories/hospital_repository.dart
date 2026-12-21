import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/hospital_model.dart';
import '../local/hive_init.dart';

class HospitalRepository {
  Box<String> get _box => Hive.box<String>(HiveInit.hospitalsBox);

  Future<List<HospitalModel>> getHospitals() async {
    try {
      if (_box.isEmpty) return [];
      return _box.values.map((raw) => HospitalModel.fromMap(jsonDecode(raw))).toList();
    } catch (e) {
      throw 'فشل تحميل بيانات المستشفيات: $e';
    }
  }

  Future<HospitalModel?> getHospitalById(String id) async {
    try {
      final raw = _box.get(id);
      if (raw == null) return null;
      return HospitalModel.fromMap(jsonDecode(raw));
    } catch (e) {
      return null;
    }
  }

  Future<void> saveHospital(HospitalModel hospital) async {
    try {
      await _box.put(hospital.id, jsonEncode(hospital.toMap()));
    } catch (e) {
      throw 'فشل حفظ بيانات المستشفى: $e';
    }
  }
}
