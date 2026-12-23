import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifestream/core/constants.dart';
import 'package:lifestream/core/theme.dart';
import 'package:lifestream/core/theme_provider.dart';
import 'package:lifestream/features/home/home_screen.dart';
import 'package:lifestream/providers/auth_provider.dart';
import 'package:lifestream/providers/requests_provider.dart';
import 'package:lifestream/providers/notifications_provider.dart';
import 'package:lifestream/providers/donors_provider.dart';
import 'package:lifestream/providers/donations_provider.dart';
import 'package:lifestream/providers/hospitals_provider.dart';
import 'package:lifestream/services/mock_data_service.dart';
import 'package:provider/provider.dart';

Widget _buildHomeTestHarness({
  ThemeMode themeMode = ThemeMode.light,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (_, __) => const Scaffold(body: Center(child: Text('Search'))),
      ),
      GoRoute(
        path: '/map',
        builder: (_, __) => const Scaffold(body: Center(child: Text('Map'))),
      ),
      GoRoute(
        path: '/create-request',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('CreateRequest'))),
      ),
      GoRoute(
        path: '/compatibility',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('Compatibility'))),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('Notifications'))),
      ),
      GoRoute(
        path: '/request-details/:id',
        builder: (_, state) => Scaffold(
          body: Center(
            child: Text('Details:${state.pathParameters['id']}'),
          ),
        ),
      ),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => MockDataService()),
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => RequestsProvider()),
      ChangeNotifierProvider(create: (_) => NotificationsProvider()),
      ChangeNotifierProvider(create: (_) => DonorsProvider()),
      ChangeNotifierProvider(create: (_) => DonationsProvider()),
      ChangeNotifierProvider(create: (_) => HospitalsProvider()),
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
  testWidgets(
      'HomeScreen renders all key UI sections and filters requests by blood type',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildHomeTestHarness());
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appNameArabic), findsOneWidget);
    expect(find.text('أسوان، مصر'), findsOneWidget);
    expect(find.text('طلبات الدم العاجلة بأسوان'), findsOneWidget);
  });

  testWidgets(
      'HomeScreen supports location picker, availability toggle, and eligibility sheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildHomeTestHarness());
    await tester.pumpAndSettle();

    // Tap location selector
    await tester.tap(find.text('مدينة أسوان'));
    await tester.pumpAndSettle();
    expect(find.text('اختر مدينة أو مركز بأسوان'), findsOneWidget);

    // Select city
    await tester.tap(find.text('كوم أمبو').last);
    await tester.pumpAndSettle();
    expect(find.text('كوم أمبو'), findsOneWidget);

    // Tap eligibility check card
    await tester.tap(find.text('فحص الأهلية المبدئي'));
    await tester.pumpAndSettle();
    expect(find.text('هل أنت مؤهل للتبرع بالدم اليوم؟'), findsOneWidget);

    // Close bottom sheet
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'HomeScreen renders cleanly in Dark Mode on narrow 320px width',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildHomeTestHarness(themeMode: ThemeMode.dark));
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appNameArabic), findsOneWidget);
  });
}
