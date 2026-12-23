import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/notification_model.dart';
import '../local/hive_init.dart';

class NotificationRepository {
  Box<String> get _box => Hive.box<String>(HiveInit.notificationsBox);

  Future<List<NotificationModel>> getNotifications() async {
    try {
      if (_box.isEmpty) return [];
      return _box.values.map((raw) => NotificationModel.fromMap(jsonDecode(raw))).toList();
    } catch (e) {
      throw 'فشل تحميل الإشعارات: $e';
    }
  }

  Future<void> saveNotification(NotificationModel notification) async {
    try {
      await _box.put(notification.id, jsonEncode(notification.toMap()));
    } catch (e) {
      throw 'فشل حفظ الإشعار: $e';
    }
  }

  Future<void> markRead(String id, bool isRead) async {
    try {
      final raw = _box.get(id);
      if (raw != null) {
        final map = jsonDecode(raw);
        map['isRead'] = isRead;
        await _box.put(id, jsonEncode(map));
      }
    } catch (e) {
      throw 'فشل تحديث حالة قراءة الإشعار: $e';
    }
  }

  Future<void> deleteNotification(String id) async {
    try {
      await _box.delete(id);
    } catch (e) {
      throw 'فشل حذف الإشعار: $e';
    }
  }
}
