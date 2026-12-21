import 'package:flutter/foundation.dart';
import '../data/repositories/donation_repository.dart';
import '../data/repositories/request_repository.dart';
import '../models/donation_model.dart';
import 'load_status.enum.dart';

class DonationsProvider extends ChangeNotifier {
  final DonationRepository _donationRepo = DonationRepository();
  final RequestRepository _requestRepo = RequestRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<DonationModel> _donations = [];
  List<DonationModel> get donations => _donations;

  DonationsProvider() {
    loadDonations();
  }

  Future<void> loadDonations() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _donations = await _donationRepo.getDonations();
      _status = _donations.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل سجل التبرعات: $e';
      notifyListeners();
    }
  }

  List<DonationModel> historyForCurrentUser(String userId) {
    return _donations.where((d) => d.donorId == userId).toList();
  }

  DonationModel? donationById(String id) {
    try {
      return _donations.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<bool> respondToRequest({required String requestId, required String donorId}) async {
    try {
      _errorMessage = null;
      // Check duplicate response
      final existing = _donations.any((d) => d.requestId == requestId && d.donorId == donorId && d.status != 'cancelled');
      if (existing) {
        _errorMessage = 'لقد قمت بالاستجابة لهذه الاستغاثة مسبقاً';
        notifyListeners();
        return false;
      }

      final codeNum = 1000 + DateTime.now().millisecond % 9000;
      final verificationCode = 'ASW-DONOR-$codeNum';
      final id = 'don_${DateTime.now().millisecondsSinceEpoch}';

      final donation = DonationModel(
        id: id,
        requestId: requestId,
        donorId: donorId,
        status: 'confirmed',
        verificationCode: verificationCode,
        createdAt: 'اليوم',
      );

      await _donationRepo.saveDonation(donation);
      _donations.add(donation);

      // Recalculate units collected for the request
      final req = await _requestRepo.getRequestById(requestId);
      if (req != null) {
        final newCollected = req.unitsCollected + 1;
        await _requestRepo.updateUnitsCollected(requestId, newCollected);
      }

      _status = LoadStatus.data;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'فشل الاستجابة للاستغاثة: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> cancelDonation(String donationId) async {
    try {
      final donation = donationById(donationId);
      if (donation == null || donation.status == 'cancelled') return;

      await _donationRepo.updateStatus(donationId, 'cancelled');
      final index = _donations.indexWhere((d) => d.id == donationId);
      if (index != -1) {
        _donations[index] = _donations[index].copyWith(status: 'cancelled');
      }

      // Recalculate units collected
      final req = await _requestRepo.getRequestById(donation.requestId);
      if (req != null && req.unitsCollected > 0) {
        await _requestRepo.updateUnitsCollected(donation.requestId, req.unitsCollected - 1);
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل إلغاء التبرع: $e';
      notifyListeners();
    }
  }

  Map<String, dynamic> myStats(String userId) {
    final userDonations = historyForCurrentUser(userId).where((d) => d.status != 'cancelled').toList();
    return {
      'totalDonations': userDonations.length,
      'livesSaved': userDonations.length * 3,
    };
  }

  Future<void> reload() async {
    await loadDonations();
  }
}
