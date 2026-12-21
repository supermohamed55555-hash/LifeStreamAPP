import 'package:flutter/foundation.dart';
import '../data/repositories/request_repository.dart';
import '../data/repositories/user_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../models/blood_request_model.dart';
import '../models/notification_model.dart';
import 'load_status.enum.dart';

class RequestsProvider extends ChangeNotifier {
  final RequestRepository _requestRepo = RequestRepository();
  final UserRepository _userRepo = UserRepository();
  final NotificationRepository _notifRepo = NotificationRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<BloodRequestModel> _requests = [];
  List<BloodRequestModel> get requests => _requests;

  RequestsProvider() {
    loadRequests();
  }

  Future<void> loadRequests() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _requests = await _requestRepo.getRequests();
      _status = _requests.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل طلبات الدم: $e';
      notifyListeners();
    }
  }

  List<BloodRequestModel> activeRequests([String? bloodTypeFilter]) {
    final active = _requests.where((r) => r.status == 'active').toList();
    if (bloodTypeFilter == null || bloodTypeFilter.isEmpty || bloodTypeFilter == 'الكل') {
      return active;
    }
    return active.where((r) => r.bloodType == bloodTypeFilter).toList();
  }

  List<BloodRequestModel> myRequests(String userId) {
    return _requests.where((r) => r.createdBy == userId).toList();
  }

  List<BloodRequestModel> get pendingRequests {
    return _requests.where((r) => r.status == 'pending').toList();
  }

  BloodRequestModel? requestById(String id) {
    try {
      return _requests.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<bool> createRequest({
    required String hospitalId,
    required String hospitalName,
    required String patientName,
    required String bloodType,
    required int unitsNeeded,
    required String urgencyLevel,
    required String locationAddress,
    required String contactPhone,
    required String notes,
    required String createdBy,
    bool isAdmin = false,
  }) async {
    try {
      final id = 'req_${DateTime.now().millisecondsSinceEpoch}';
      final request = BloodRequestModel(
        id: id,
        hospitalId: hospitalId,
        hospitalName: hospitalName,
        patientName: patientName,
        bloodType: bloodType,
        unitsNeeded: unitsNeeded,
        unitsCollected: 0,
        urgencyLevel: urgencyLevel,
        locationAddress: locationAddress,
        contactPhone: contactPhone,
        notes: notes,
        createdAt: 'الآن',
        status: isAdmin ? 'active' : 'pending',
        createdBy: createdBy,
        deadline: DateTime.now().add(const Duration(hours: 48)).toIso8601String(),
      );

      await _requestRepo.saveRequest(request);
      _requests.add(request);
      _status = LoadStatus.data;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'فشل إنشاء الطلب: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> approveRequest(String id) async {
    try {
      await _requestRepo.updateStatus(id, 'active');
      final index = _requests.indexWhere((r) => r.id == id);
      if (index != -1) {
        _requests[index] = _requests[index].copyWith(status: 'active');
      }

      // Notify donors with same blood type
      final req = requestById(id);
      if (req != null) {
        final allUsers = await _userRepo.getAllUsers();
        for (var donor in allUsers) {
          if (donor.bloodType == req.bloodType && donor.role == 'donor') {
            final notif = NotificationModel(
              id: 'notif_${DateTime.now().millisecondsSinceEpoch}_${donor.id}',
              userId: donor.id,
              title: 'نداء استغاثة عاجل لفصيلة ${req.bloodType}',
              body: 'مطلوب ${req.unitsNeeded} أكياس في ${req.hospitalName}.',
              timestamp: 'الآن',
              type: 'criticalRequest',
              relatedRequestId: req.id,
              hospitalName: req.hospitalName,
              distanceText: 'يبعد ${req.distanceKm} كم',
            );
            await _notifRepo.saveNotification(notif);
          }
        }
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل اعتماد الطلب: $e';
      notifyListeners();
    }
  }

  Future<void> rejectRequest(String id) async {
    try {
      await _requestRepo.updateStatus(id, 'rejected');
      final index = _requests.indexWhere((r) => r.id == id);
      if (index != -1) {
        _requests[index] = _requests[index].copyWith(status: 'rejected');
      }

      final req = requestById(id);
      if (req != null && req.createdBy.isNotEmpty) {
        final notif = NotificationModel(
          id: 'notif_rej_${DateTime.now().millisecondsSinceEpoch}',
          userId: req.createdBy,
          title: 'تحديث بخصوص طلب الدم',
          body: 'نعتذر، لم يتم اعتماد طلب الدم الخاص بـ ${req.hospitalName}.',
          timestamp: 'الآن',
          type: 'general',
          relatedRequestId: req.id,
        );
        await _notifRepo.saveNotification(notif);
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل رفض الطلب: $e';
      notifyListeners();
    }
  }

  Map<String, dynamic> get homeStats {
    final activeCount = _requests.where((r) => r.status == 'active').length;
    return {
      'activeRequests': activeCount,
      'donorsCount': 3420,
      'successfulDonations': 1250,
      'areasCovered': 7,
    };
  }

  Map<String, dynamic> get adminKpis {
    return {
      'activeRequests': _requests.where((r) => r.status == 'active').length,
      'registeredDonors': 3420,
      'criticalShortages': 2,
      'hospitalsCount': 6,
      'pendingApprovals': pendingRequests.length,
    };
  }

  Future<void> reload() async {
    await loadRequests();
  }
}
