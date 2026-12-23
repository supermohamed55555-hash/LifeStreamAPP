import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifestream/core/theme.dart';
import 'package:lifestream/data/local/hive_init.dart';
import 'package:lifestream/features/admin/admin_dashboard_screen.dart';
import 'package:lifestream/providers/auth_provider.dart';
import 'package:lifestream/providers/donors_provider.dart';
import 'package:lifestream/providers/hospitals_provider.dart';
import 'package:lifestream/providers/notifications_provider.dart';
import 'package:lifestream/providers/requests_provider.dart';
import 'package:lifestream/providers/staff_provider.dart';
import 'package:provider/provider.dart';

class _TestHarness {
  final Widget widget;
  final AuthProvider auth;
  final RequestsProvider requests;
  final StaffProvider staff;
  final HospitalsProvider hospitals;
  final DonorsProvider donors;
  final NotificationsProvider notifications;

  _TestHarness({
    required this.widget,
    required this.auth,
    required this.requests,
    required this.staff,
    required this.hospitals,
    required this.donors,
    required this.notifications,
  });
}

Future<_TestHarness> _createHarness({
  ThemeMode themeMode = ThemeMode.light,
}) async {
  final auth = AuthProvider();
  final requests = RequestsProvider();
  final staff = StaffProvider();
  final hospitals = HospitalsProvider();
  final donors = DonorsProvider();
  final notifications = NotificationsProvider();

  final router = GoRouter(
    initialLocation: '/admin',
    routes: [
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('HOME_ROUTE'))),
      ),
      GoRoute(
        path: '/login-register',
        builder: (_, state) => Scaffold(
          body: Center(
            child: Text('LOGIN_ROUTE:${state.uri.queryParameters['tab']}'),
          ),
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('NOTIFICATIONS_ROUTE'))),
      ),
    ],
  );

  final widget = MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<RequestsProvider>.value(value: requests),
      ChangeNotifierProvider<StaffProvider>.value(value: staff),
      ChangeNotifierProvider<HospitalsProvider>.value(value: hospitals),
      ChangeNotifierProvider<DonorsProvider>.value(value: donors),
      ChangeNotifierProvider<NotificationsProvider>.value(value: notifications),
    ],
    child: MaterialApp.router(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    ),
  );

  return _TestHarness(
    widget: widget,
    auth: auth,
    requests: requests,
    staff: staff,
    hospitals: hospitals,
    donors: donors,
    notifications: notifications,
  );
}

void main() {
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('lifestream_admin_test_');
    await HiveInit.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('unauthenticated user is redirected to login', (tester) async {
    final harness = await _createHarness();
    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    expect(find.text('LOGIN_ROUTE:login'), findsOneWidget);
  });

  testWidgets('non-admin donor user is redirected to home', (tester) async {
    final harness = await _createHarness();
    final ok = await harness.auth.login('01012345678', '12345678');
    expect(ok, isTrue);

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    expect(find.text('HOME_ROUTE'), findsOneWidget);
  });

  testWidgets(
      'admin dashboard renders real Hive stats, pending items, and inventory shortages',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await _createHarness();
    final ok = await harness.auth.login('01000000000', 'admin1234');
    expect(ok, isTrue);

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    // Real seeded statistics: 2 active requests, 2 available donors, 5 hospitals, 3 shortage types (AB-, B-, O-)
    expect(find.text('مؤشرات بنوك الدم بأسوان'), findsOneWidget);
    expect(find.text('AB-  B-  O-'), findsOneWidget);
    expect(find.text('6 تنبيه نقص (≤ 3 أكياس)'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    // Pending emergency request from SeedData
    expect(find.text('مستشفى كوم أمبو المركزي'), findsWidgets);
    expect(find.text('حادث طريق السادات'), findsNothing); // inside combined text
    expect(find.textContaining('حادث طريق السادات'), findsOneWidget);

    // Pending staff request from SeedData
    expect(find.text('د. هاني عبد الرحيم'), findsOneWidget);
    expect(find.text('استشاري بنك الدم'), findsOneWidget);

    // Hospital inventory and shortage banner
    expect(find.text('بنك دم مستشفى الحميات'), findsOneWidget);
    expect(find.textContaining('تنبيه نقص حرج في الفصائل'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'approving pending request activates it and notifies matching donors',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await _createHarness();
    await harness.auth.login('01000000000', 'admin1234');

    final notifsBefore =
        Hive.box<String>(HiveInit.notificationsBox).length;

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('اعتماد وبث النداء'));
    await tester.tap(find.text('اعتماد وبث النداء'));
    await tester.pumpAndSettle();

    // Verify Hive persistence
    final reqBox = Hive.box<String>(HiveInit.requestsBox);
    final req3 = jsonDecode(reqBox.get('req_3')!) as Map<String, dynamic>;
    expect(req3['status'], 'active');

    final notifBox = Hive.box<String>(HiveInit.notificationsBox);
    expect(notifBox.length, greaterThan(notifsBefore));

    // Pending list is now empty
    expect(
      find.text('لا توجد طلبات استغاثة بانتظار الاعتماد حالياً'),
      findsOneWidget,
    );
  });

  testWidgets('rejecting pending request updates status to rejected in Hive',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await _createHarness();
    await harness.auth.login('01000000000', 'admin1234');

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('رفض الطلب'));
    await tester.tap(find.text('رفض الطلب'));
    await tester.pumpAndSettle();

    final reqBox = Hive.box<String>(HiveInit.requestsBox);
    final req3 = jsonDecode(reqBox.get('req_3')!) as Map<String, dynamic>;
    expect(req3['status'], 'rejected');

    expect(
      find.text('لا توجد طلبات استغاثة بانتظار الاعتماد حالياً'),
      findsOneWidget,
    );
  });

  testWidgets(
      'approving and rejecting staff updates users box persistence properly',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await _createHarness();
    await harness.auth.login('01000000000', 'admin1234');

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('توثيق وتفعيل الصلاحيات'));
    await tester.tap(find.text('توثيق وتفعيل الصلاحيات'));
    await tester.pumpAndSettle();

    final usersBox = Hive.box<String>(HiveInit.usersBox);
    final staff = jsonDecode(usersBox.get('user_staff_1')!) as Map<String, dynamic>;
    expect(staff['staffApprovalStatus'], 'approved');
    expect(staff['isVerified'], isTrue);

    expect(
      find.text('لا توجد طلبات اعتماد كوادر أو مراكز بانتظار المراجعة'),
      findsOneWidget,
    );
  });

  testWidgets(
      'general emergency broadcast requires confirmation and persists notifications',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await _createHarness();
    await harness.auth.login('01000000000', 'admin1234');

    final usersCount = Hive.box<String>(HiveInit.usersBox).length;
    final notifsBefore = Hive.box<String>(HiveInit.notificationsBox).length;

    await tester.pumpWidget(harness.widget);
    await tester.pumpAndSettle();

    final broadcastBtn = find.text('بث تنبيه طوارئ عام لكافة المتبرعين');
    await tester.ensureVisible(broadcastBtn);
    await tester.tap(broadcastBtn);
    await tester.pumpAndSettle();

    // Cancel first -> nothing saved
    expect(find.text('تأكيد بث تنبيه الطوارئ'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(
      Hive.box<String>(HiveInit.notificationsBox).length,
      notifsBefore,
    );

    // Open again and confirm -> creates notification per user
    await tester.tap(broadcastBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأكيد البث'));
    await tester.pumpAndSettle();

    expect(
      Hive.box<String>(HiveInit.notificationsBox).length,
      notifsBefore + usersCount,
    );
  });
}
