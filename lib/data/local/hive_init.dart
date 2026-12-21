import 'package:hive_flutter/hive_flutter.dart';
import 'seed_data.dart';

class HiveInit {
  static const String usersBox = 'users';
  static const String hospitalsBox = 'hospitals';
  static const String requestsBox = 'blood_requests';
  static const String donationsBox = 'donations';
  static const String notificationsBox = 'notifications';
  static const String settingsBox = 'settings';

  static Future<void> init([String? customPath]) async {
    if (customPath != null) {
      Hive.init(customPath);
    } else {
      try {
        await Hive.initFlutter();
      } catch (_) {
        Hive.init('./hive_cache');
      }
    }

    if (!Hive.isBoxOpen(usersBox)) await Hive.openBox<String>(usersBox);
    if (!Hive.isBoxOpen(hospitalsBox)) await Hive.openBox<String>(hospitalsBox);
    if (!Hive.isBoxOpen(requestsBox)) await Hive.openBox<String>(requestsBox);
    if (!Hive.isBoxOpen(donationsBox)) await Hive.openBox<String>(donationsBox);
    if (!Hive.isBoxOpen(notificationsBox)) await Hive.openBox<String>(notificationsBox);
    if (!Hive.isBoxOpen(settingsBox)) await Hive.openBox<dynamic>(settingsBox);

    await SeedData.seedIfNeeded();
  }
}
