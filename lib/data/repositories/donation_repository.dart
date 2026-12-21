import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/donation_model.dart';
import '../local/hive_init.dart';

class DonationRepository {
  Box<String> get _box => Hive.box<String>(HiveInit.donationsBox);

  Future<List<DonationModel>> getDonations() async {
    try {
      if (_box.isEmpty) return [];
      return _box.values.map((raw) => DonationModel.fromMap(jsonDecode(raw))).toList();
    } catch (e) {
      throw 'فشل تحميل سجل التبرعات: $e';
    }
  }

  Future<DonationModel?> getDonationById(String id) async {
    try {
      final raw = _box.get(id);
      if (raw == null) return null;
      return DonationModel.fromMap(jsonDecode(raw));
    } catch (e) {
      return null;
    }
  }

  Future<void> saveDonation(DonationModel donation) async {
    try {
      await _box.put(donation.id, jsonEncode(donation.toMap()));
    } catch (e) {
      throw 'فشل حفظ التبرع: $e';
    }
  }

  Future<void> updateStatus(String donationId, String status) async {
    try {
      final raw = _box.get(donationId);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['status'] = status;
        await _box.put(donationId, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث حالة التبرع: $e';
    }
  }
}
