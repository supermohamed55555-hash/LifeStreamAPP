import 'package:flutter/foundation.dart';
import '../data/repositories/user_repository.dart';
import '../models/user_model.dart';
import 'load_status.enum.dart';

class StaffProvider extends ChangeNotifier {
  final UserRepository _userRepo = UserRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<UserModel> _pendingStaff = [];
  List<UserModel> get pendingStaff => _pendingStaff;

  StaffProvider() {
    loadPendingStaff();
  }

  Future<void> loadPendingStaff() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _pendingStaff = await _userRepo.getPendingStaff();
      _status = _pendingStaff.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل الكوادر الطبية المعلقة: $e';
      notifyListeners();
    }
  }

  Future<void> approveStaff(String userId) async {
    try {
      await _userRepo.updateStaffStatus(userId, 'approved');
      _pendingStaff.removeWhere((u) => u.id == userId);
      _status = _pendingStaff.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل اعتماد الكادر الطبي: $e';
      notifyListeners();
    }
  }

  Future<void> rejectStaff(String userId) async {
    try {
      await _userRepo.updateStaffStatus(userId, 'rejected');
      _pendingStaff.removeWhere((u) => u.id == userId);
      _status = _pendingStaff.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل رفض الكادر الطبي: $e';
      notifyListeners();
    }
  }

  Future<void> reload() async {
    await loadPendingStaff();
  }
}
