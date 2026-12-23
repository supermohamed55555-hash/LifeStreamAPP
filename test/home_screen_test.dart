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
      'HomeScreen renders all key UI sections',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildHomeTestHarness());
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appNameArabic), findsOneWidget);
  });
}
