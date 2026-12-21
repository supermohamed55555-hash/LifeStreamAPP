import 'package:flutter/foundation.dart';
import '../data/repositories/user_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../models/user_model.dart';
import '../models/notification_model.dart';
import 'load_status.enum.dart';

class DonorsProvider extends ChangeNotifier {
  final UserRepository _userRepo = UserRepository();
  final NotificationRepository _notifRepo = NotificationRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<UserModel> _donors = [];
  List<UserModel> get donors => _donors;

  DonorsProvider() {
    loadDonors();
  }

  Future<void> loadDonors() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final all = await _userRepo.getAllUsers();
      _donors = all.where((u) => u.role == 'donor' && u.isAvailable).toList();
      _status = _donors.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل المتبرعين: $e';
      notifyListeners();
    }
  }

  List<UserModel> searchDonors({String? bloodType, String? city, String? area}) {
    return _donors.where((d) {
      if (bloodType != null && bloodType.isNotEmpty && bloodType != 'الكل') {
        if (d.bloodType != bloodType) return false;
      }
      if (city != null && city.isNotEmpty && city != 'الكل') {
        if (d.city != city) return false;
      }
      if (area != null && area.isNotEmpty && area != 'الكل') {
        if (d.area != area) return false;
      }
      return true;
    }).toList();
  }

  String getPrivacyName(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0]} ${parts[1][0]}.';
    }
    return fullName;
  }

  Future<bool> requestDonation({required String donorId, required String requesterName}) async {
    try {
      final donor = await _userRepo.getUserById(donorId);
      if (donor == null) return false;

      final notif = NotificationModel(
        id: 'notif_req_don_${DateTime.now().millisecondsSinceEpoch}',
        userId: donorId,
        title: 'طلب تبرع مباشر',
        body: 'يرغب $requesterName في التواصل معك لحالة طارئة.',
        timestamp: 'الآن',
        type: 'general',
      );

      await _notifRepo.saveNotification(notif);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'فشل إرسال طلب التبرع: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> reload() async {
    await loadDonors();
  }
}
