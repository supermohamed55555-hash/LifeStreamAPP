import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/local/hive_init.dart';
import '../data/repositories/user_repository.dart';
import '../models/user_model.dart';
import 'load_status.enum.dart';

class AuthProvider extends ChangeNotifier {
  final UserRepository _userRepo = UserRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'admin';
  bool get isGuest => _currentUser == null;

  bool _onboardingSeen = false;
  bool get onboardingSeen => _onboardingSeen;

  AuthProvider() {
    restoreSession();
  }

  Future<void> restoreSession() async {
    _status = LoadStatus.loading;
    notifyListeners();

    try {
      final settingsBox = Hive.box(HiveInit.settingsBox);
      _onboardingSeen = settingsBox.get('onboarding_seen', defaultValue: false);

      final currentUserId = settingsBox.get('current_user_id');
      if (currentUserId != null) {
        _currentUser = await _userRepo.getUserById(currentUserId);
      }

      // If no session found, default to demo donor so app works seamlessly with existing UI screens
      if (_currentUser == null) {
        _currentUser = await _userRepo.getUserById('user_donor_1');
        if (_currentUser != null) {
          await settingsBox.put('current_user_id', _currentUser!.id);
        }
      }

      _status = LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل استعادة الجلسة: $e';
      notifyListeners();
    }
  }

  Future<void> setOnboardingSeen(bool seen) async {
    _onboardingSeen = seen;
    final settingsBox = Hive.box(HiveInit.settingsBox);
    await settingsBox.put('onboarding_seen', seen);
    notifyListeners();
  }

  Future<bool> register({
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
      _errorMessage = null;
      final user = await _userRepo.register(
        name: name,
        phone: phone,
        password: password,
        bloodType: bloodType,
        city: city,
        area: area,
        age: age,
        weightKg: weightKg,
      );

      _currentUser = user;
      if (user != null) {
        final settingsBox = Hive.box(HiveInit.settingsBox);
        await settingsBox.put('current_user_id', user.id);
      }

      _status = LoadStatus.data;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String phone, String password) async {
    try {
      _errorMessage = null;
      final user = await _userRepo.login(phone, password);
      _currentUser = user;
      if (user != null) {
        final settingsBox = Hive.box(HiveInit.settingsBox);
        await settingsBox.put('current_user_id', user.id);
      }
      _status = LoadStatus.data;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    final settingsBox = Hive.box(HiveInit.settingsBox);
    await settingsBox.delete('current_user_id');
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? bloodType,
    String? city,
    String? area,
    int? age,
    double? weightKg,
  }) async {
    if (_currentUser == null) return;
    try {
      _currentUser = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        phone: phone ?? _currentUser!.phone,
        bloodType: bloodType ?? _currentUser!.bloodType,
        city: city ?? _currentUser!.city,
        area: area ?? _currentUser!.area,
        age: age ?? _currentUser!.age,
        weightKg: weightKg ?? _currentUser!.weightKg,
      );
      await _userRepo.updateProfile(_currentUser!);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> setAvailability(bool isAvailable) async {
    if (_currentUser == null) return;
    try {
      _currentUser = _currentUser!.copyWith(isAvailable: isAvailable);
      await _userRepo.setAvailability(_currentUser!.id, isAvailable);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> reload() async {
    await restoreSession();
  }
}
