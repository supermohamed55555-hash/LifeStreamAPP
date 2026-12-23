import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifestream/core/theme.dart';
import 'package:lifestream/core/theme_provider.dart';
import 'package:lifestream/data/local/hive_init.dart';
import 'package:lifestream/features/requests/qr_screen.dart';
import 'package:lifestream/features/requests/request_details_screen.dart';
import 'package:lifestream/providers/auth_provider.dart';
import 'package:lifestream/providers/donations_provider.dart';
import 'package:lifestream/providers/requests_provider.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

late AuthProvider _authProvider;
late RequestsProvider _requestsProvider;
late DonationsProvider _donationsProvider;

Widget _buildTestHarness({
  required String initialLocation,
  ThemeMode themeMode = ThemeMode.light,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, __) => const Scaffold(body: Center(child: Text('Home'))),
      ),
      GoRoute(
        path: '/map',
        builder: (_, __) => const Scaffold(body: Center(child: Text('Map'))),
      ),
      GoRoute(
        path: '/login-register',
        builder: (_, __) => const Scaffold(body: Center(child: Text('Login'))),
      ),
      GoRoute(
        path: '/request-details/:id',
        builder: (_, state) => RequestDetailsScreen(
          requestId: state.pathParameters['id'] ?? 'req_1',
        ),
      ),
      GoRoute(
        path: '/qr/:id',
        builder: (_, state) => QrScreen(
          requestId: state.pathParameters['id'] ?? 'don_1',
        ),
      ),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
      ChangeNotifierProvider<RequestsProvider>.value(value: _requestsProvider),
      ChangeNotifierProvider<DonationsProvider>.value(value: _donationsProvider),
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
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await HiveInit.init('./test_hive_cache_req_qr');
    _authProvider = AuthProvider();
    _requestsProvider = RequestsProvider();
    _donationsProvider = DonationsProvider();

    await Future.wait([
      _authProvider.restoreSession(),
      _requestsProvider.loadRequests(),
      _donationsProvider.loadDonations(),
    ]);
    await _authProvider.login('01012345678', '12345678');
  });

  tearDownAll(() async {
    try {
      await Hive.deleteFromDisk();
    } catch (_) {}
  });

  testWidgets(
      'RequestDetailsScreen displays real Hive request data and prevents duplicate response',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildTestHarness(initialLocation: '/request-details/req_1'),
    );
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل حالة الاستغاثة'), findsOneWidget);
    expect(find.text('مستشفى أسوان الجامعي'), findsWidgets);
    expect(find.text('O-'), findsOneWidget);
    expect(find.textContaining('تم جمع: 1 من 3'), findsOneWidget);

    // Seeded user user_donor_1 already has don_1 for req_1
    expect(find.text('عرض تصريح التبرع (QR)'), findsOneWidget);

    await tester.tap(find.text('عرض تصريح التبرع (QR)'));
    await tester.pumpAndSettle();

    expect(find.text('تأكيد الاستجابة للتبرع'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('ASW-DONOR-8942'), findsOneWidget);
  });

  testWidgets('RequestDetailsScreen shows unavailable state for missing id',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildTestHarness(initialLocation: '/request-details/does_not_exist'),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('حالة الاستغاثة غير موجودة أو غير متاحة'),
      findsOneWidget,
    );
  });

  testWidgets(
      'QrScreen copies real verification code and shows cancel confirmation dialog',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>;
        copiedText = args['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(_buildTestHarness(initialLocation: '/qr/don_1'));
    await tester.pumpAndSettle();

    expect(find.text('ASW-DONOR-8942'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);

    await tester.ensureVisible(find.text('نسخ'));
    await tester.tap(find.text('نسخ'));
    await tester.pump();
    expect(copiedText, 'ASW-DONOR-8942');
    expect(find.textContaining('تم النسخ'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('إلغاء الاستجابة (في حال تعذر الحضور)'),
      200,
    );
    await tester.tap(find.text('إلغاء الاستجابة (في حال تعذر الحضور)'));
    await tester.pumpAndSettle();

    expect(find.text('تأكيد إلغاء الاستجابة'), findsOneWidget);
  });

  testWidgets('QrScreen shows empty state when donation record does not exist',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester
        .pumpWidget(_buildTestHarness(initialLocation: '/qr/unknown_donation'));
    await tester.pumpAndSettle();

    expect(
      find.text('لم يتم العثور على سجل الاستجابة المطلوب'),
      findsOneWidget,
    );
  });

  testWidgets('Both screens render cleanly in Dark Mode without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildTestHarness(
        initialLocation: '/request-details/req_1',
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مستشفى أسوان الجامعي'), findsWidgets);

    await tester.tap(find.text('عرض تصريح التبرع (QR)'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
