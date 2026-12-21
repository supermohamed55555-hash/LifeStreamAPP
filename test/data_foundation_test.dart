import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifestream/data/local/hive_init.dart';
import 'package:lifestream/providers/auth_provider.dart';
import 'package:lifestream/providers/requests_provider.dart';
import 'package:lifestream/providers/donors_provider.dart';
import 'package:lifestream/providers/donations_provider.dart';
import 'package:lifestream/providers/notifications_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await HiveInit.init('./test_hive_cache');
  });

  tearDownAll(() async {
    try {
      await Hive.deleteFromDisk();
    } catch (_) {}
  });

  test('AuthProvider register, duplicate phone check, and login', () async {
    final auth = AuthProvider();
    await auth.restoreSession();

    const phone = '01234567890';
    const pass = 'password123';

    // Register new user
    final success = await auth.register(
      name: 'تجربة اختبار',
      phone: phone,
      password: pass,
      bloodType: 'A+',
      city: 'أسوان',
    );
    expect(success, isTrue);
    expect(auth.isLoggedIn, isTrue);

    // Duplicate phone check
    final duplicate = await auth.register(
      name: 'مكرر',
      phone: phone,
      password: pass,
      bloodType: 'B+',
      city: 'أسوان',
    );
    expect(duplicate, isFalse);
    expect(auth.errorMessage, contains('مسجل مسبقاً'));

    // Logout
    await auth.logout();
    expect(auth.isLoggedIn, isFalse);

    // Login wrong password
    final wrongLogin = await auth.login(phone, 'wrongpass');
    expect(wrongLogin, isFalse);

    // Login success
    final correctLogin = await auth.login(phone, pass);
    expect(correctLogin, isTrue);
    expect(auth.currentUser?.phone, phone);
  });

  test('RequestsProvider create request, approve, and notifications', () async {
    final requestsProv = RequestsProvider();
    await requestsProv.loadRequests();

    final initialCount = requestsProv.requests.length;

    // Create pending request
    final created = await requestsProv.createRequest(
      hospitalId: 'hosp_1',
      hospitalName: 'مستشفى أسوان الجامعي',
      patientName: 'مريض اختبار',
      bloodType: 'O-',
      unitsNeeded: 2,
      urgencyLevel: 'عاجل',
      locationAddress: 'أسوان',
      contactPhone: '01011112222',
      notes: 'ملاحظات اختبار',
      createdBy: 'user_admin_1',
      isAdmin: false,
    );

    expect(created, isTrue);
    expect(requestsProv.requests.length, initialCount + 1);

    final pending = requestsProv.pendingRequests.last;
    expect(pending.status, 'pending');

    // Approve request
    await requestsProv.approveRequest(pending.id);
    final approved = requestsProv.requestById(pending.id);
    expect(approved?.status, 'active');
  });

  test('DonorsProvider search donors', () async {
    final donorsProv = DonorsProvider();
    await donorsProv.loadDonors();

    expect(donorsProv.donors, isNotEmpty);
    final results = donorsProv.searchDonors(bloodType: 'O-');
    expect(results, isNotEmpty);
  });

  test('DonationsProvider respond to request and double response blocked', () async {
    final donationsProv = DonationsProvider();
    await donationsProv.loadDonations();

    const reqId = 'req_1';
    const donorId = 'user_donor_1';

    // Respond first time
    await donationsProv.respondToRequest(requestId: reqId, donorId: donorId);
    // Duplicate response
    final res2 = await donationsProv.respondToRequest(requestId: reqId, donorId: donorId);
    expect(res2, isFalse);
    expect(donationsProv.errorMessage, contains('مسبقاً'));
  });

  test('NotificationsProvider mark read and delete', () async {
    final notifProv = NotificationsProvider();
    await notifProv.loadNotifications();

    if (notifProv.notifications.isNotEmpty) {
      final n = notifProv.notifications.first;
      await notifProv.markRead(n.id, true);
      final updated = notifProv.notifications.firstWhere((item) => item.id == n.id);
      expect(updated.isRead, isTrue);

      await notifProv.delete(n.id);
      expect(notifProv.notifications.any((item) => item.id == n.id), isFalse);
    }
  });
}
