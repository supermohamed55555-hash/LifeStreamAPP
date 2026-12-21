import 'package:flutter/foundation.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/user_repository.dart';
import '../models/notification_model.dart';
import 'load_status.enum.dart';

class NotificationsProvider extends ChangeNotifier {
  final NotificationRepository _notifRepo = NotificationRepository();
  final UserRepository _userRepo = UserRepository();

  LoadStatus _status = LoadStatus.loading;
  LoadStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => _notifications;

  NotificationsProvider() {
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _notifications = await _notifRepo.getNotifications();
      _status = _notifications.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _status = LoadStatus.error;
      _errorMessage = 'فشل تحميل الإشعارات: $e';
      notifyListeners();
    }
  }

  List<NotificationModel> notificationsForCurrentUser(String userId) {
    return _notifications.where((n) => n.userId == userId || n.userId.isEmpty).toList();
  }

  Map<String, int> countsPerFilter(String userId) {
    final userNotifs = notificationsForCurrentUser(userId);
    int all = userNotifs.length;
    int urgent = userNotifs.where((n) => n.type == 'criticalRequest').length;
    int medical = userNotifs.where((n) => n.type == 'medicalUpdate').length;
    int certificates = userNotifs.where((n) => n.type == 'thanks').length;

    return {
      'all': all,
      'urgent': urgent,
      'medical': medical,
      'certificates': certificates,
    };
  }

  Future<void> markRead(String id, bool isRead) async {
    try {
      await _notifRepo.markRead(id, isRead);
      final index = _notifications.indexWhere((n) => n.id == id);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: isRead);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل تحديث الإشعار: $e';
      notifyListeners();
    }
  }

  Future<void> markAllRead(String userId) async {
    try {
      final userNotifs = notificationsForCurrentUser(userId);
      for (var n in userNotifs) {
        if (!n.isRead) {
          await _notifRepo.markRead(n.id, true);
          final index = _notifications.indexWhere((item) => item.id == n.id);
          if (index != -1) {
            _notifications[index] = _notifications[index].copyWith(isRead: true);
          }
        }
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل تحديد الكل مقروء: $e';
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    try {
      await _notifRepo.deleteNotification(id);
      _notifications.removeWhere((n) => n.id == id);
      _status = _notifications.isEmpty ? LoadStatus.empty : LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل حذف الإشعار: $e';
      notifyListeners();
    }
  }

  Future<void> createBroadcast(String title, String body) async {
    try {
      final allUsers = await _userRepo.getAllUsers();
      for (var user in allUsers) {
        final notif = NotificationModel(
          id: 'broadcast_${DateTime.now().millisecondsSinceEpoch}_${user.id}',
          userId: user.id,
          title: title,
          body: body,
          timestamp: 'الآن',
          type: 'general',
        );
        await _notifRepo.saveNotification(notif);
        _notifications.add(notif);
      }
      _status = LoadStatus.data;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'فشل بث الإشعار: $e';
      notifyListeners();
    }
  }

  Future<void> reload() async {
    await loadNotifications();
  }
}
