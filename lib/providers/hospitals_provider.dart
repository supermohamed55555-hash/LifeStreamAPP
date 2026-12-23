import 'package:flutter/foundation.dart';
import '../data/repositories/hospital_repository.dart';
import '../models/hospital_model.dart';
import 'load_status.enum.dart';

class HospitalsProvider extends ChangeNotifier {
  final HospitalRepository _repo = HospitalRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<HospitalModel> _hospitals = [];
  List<HospitalModel> get hospitals => _hospitals;

  HospitalsProvider() {
    loadHospitals();
  }

  Future<void> loadHospitals() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _hospitals = await _repo.getHospitals();
      _status = _hospitals.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل المستشفيات: $e';
      notifyListeners();
    }
  }

  HospitalModel? getById(String id) {
    try {
      return _hospitals.firstWhere((h) => h.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> reload() async {
    await loadHospitals();
  }
}
