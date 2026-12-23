import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifestream/core/theme.dart';
import 'package:lifestream/data/local/hive_init.dart';
import 'package:lifestream/features/requests/create_request_screen.dart';
import 'package:lifestream/models/blood_request_model.dart';
import 'package:lifestream/models/hospital_model.dart';
import 'package:lifestream/models/user_model.dart';
import 'package:lifestream/providers/auth_provider.dart';
import 'package:lifestream/providers/hospitals_provider.dart';
import 'package:lifestream/providers/load_status.enum.dart';
import 'package:lifestream/providers/requests_provider.dart';
import 'package:lifestream/widgets/empty_view.dart';
import 'package:lifestream/widgets/error_view.dart';
import 'package:lifestream/widgets/loading_view.dart';
import 'package:provider/provider.dart';

class _StubHospitalsProvider extends ChangeNotifier implements HospitalsProvider {
  LoadStatus _status;
  final String? _errorMessage;
  List<HospitalModel> _hospitals;
  int reloadCalls = 0;

  _StubHospitalsProvider({
    required LoadStatus status,
    String? errorMessage,
    List<HospitalModel> hospitals = const [],
  })  : _status = status,
        _errorMessage = errorMessage,
        _hospitals = hospitals;

  @override
  LoadStatus get status => _status;

  @override
  String? get errorMessage => _errorMessage;

  @override
  List<HospitalModel> get hospitals => _hospitals;

  @override
  HospitalModel? getById(String id) => null;

  @override
  Future<void> loadHospitals() async {}

  @override
  Future<void> reload() async {
    reloadCalls++;
    _status = LoadStatus.data;
    _hospitals = const [
      HospitalModel(
        id: 'hosp_1',
        name: 'مستشفى أسوان الجامعي',
        address: 'طريق المطار، مدينة أسوان',
        phone: '0972345678',
        latitude: 24.0889,
        longitude: 32.8998,
        urgentBloodTypes: ['O-'],
        requiredUnits: 3,
        distanceKm: 2.4,
      ),
    ];
    notifyListeners();
  }
}

class _StubAuthProvider extends ChangeNotifier implements AuthProvider {
  final UserModel? _user;

  _StubAuthProvider({UserModel? user}) : _user = user;

  @override
  UserModel? get currentUser => _user;

  @override
  bool get isGuest => _user == null;

  @override
  bool get isLoggedIn => _user != null;

  @override
  bool get isAdmin => _user?.role == 'admin';

  @override
  String? get errorMessage => null;

  @override
  bool get onboardingSeen => true;

  @override
  LoadStatus get status => LoadStatus.data;

  @override
  Future<bool> login(String phone, String password) async => true;

  @override
  Future<void> logout() async {}

  @override
  Future<bool> register({
    required String name,
    required String phone,
    required String password,
    required String bloodType,
    required String city,
    String area = 'حي العقاد',
    int age = 25,
    double weightKg = 70.0,
  }) async =>
      true;

  @override
  Future<void> reload() async {}

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> setAvailability(bool isAvailable) async {}

  @override
  Future<void> setOnboardingSeen(bool seen) async {}

  @override
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? bloodType,
    String? city,
    String? area,
    int? age,
    double? weightKg,
  }) async {}
}

class _StubRequestsProvider extends ChangeNotifier implements RequestsProvider {
  final bool shouldSucceed;
  final Completer<bool>? pendingCompleter;
  final List<BloodRequestModel> _active;

  _StubRequestsProvider({
    this.shouldSucceed = true,
    this.pendingCompleter,
    List<BloodRequestModel> active = const [],
  }) : _active = active;

  @override
  LoadStatus get status => LoadStatus.data;

  @override
  String? get errorMessage =>
      shouldSucceed ? null : 'فشل الاتصال بقاعدة البيانات المحلية';

  @override
  List<BloodRequestModel> get requests => _active;

  @override
  List<BloodRequestModel> get pendingRequests => const [];

  @override
  List<BloodRequestModel> activeRequests([String? bloodTypeFilter]) => _active;

  @override
  Map<String, dynamic> get adminKpis => const {};

  @override
  Map<String, dynamic> get homeStats => const {};

  @override
  Future<void> approveRequest(String id) async {}

  @override
  Future<bool> createRequest({
    required String hospitalId,
    required String hospitalName,
    required String patientName,
    required String bloodType,
    required int unitsNeeded,
    required String urgencyLevel,
    required String locationAddress,
    required String contactPhone,
    required String notes,
    required String createdBy,
    bool isAdmin = false,
  }) async {
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    return shouldSucceed;
  }

  @override
  Future<void> loadRequests() async {}

  @override
  List<BloodRequestModel> myRequests(String userId) => const [];

  @override
  Future<void> rejectRequest(String id) async {}

  @override
  Future<void> reload() async {}

  @override
  BloodRequestModel? requestById(String id) => null;
}

Widget _buildTestApp({
  required AuthProvider authProvider,
  required HospitalsProvider hospitalsProvider,
  required RequestsProvider requestsProvider,
  ThemeMode themeMode = ThemeMode.light,
}) {
  final router = GoRouter(
    initialLocation: '/create-request',
    routes: [
      GoRoute(
        path: '/create-request',
        builder: (_, __) => const CreateRequestScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const Scaffold(body: Center(child: Text('HomeScreen'))),
      ),
      GoRoute(
        path: '/login-register',
        builder: (_, __) => const Scaffold(body: Center(child: Text('LoginScreen'))),
      ),
      GoRoute(
        path: '/request-details/:id',
        builder: (_, state) => Scaffold(
          body: Center(child: Text('Details:${state.pathParameters['id']}')),
        ),
      ),
    ],
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<HospitalsProvider>.value(value: hospitalsProvider),
      ChangeNotifierProvider<RequestsProvider>.value(value: requestsProvider),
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
  late Directory tempHiveDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    tempHiveDir = Directory.systemTemp.createTempSync('create_req_hive_');
    await HiveInit.init(tempHiveDir.path);
  });

  tearDownAll(() async {
    try {
      await Hive.deleteFromDisk().timeout(const Duration(seconds: 1));
    } catch (_) {}
  });

  testWidgets('Handles HospitalsProvider loading, error retry, and empty states',
      (tester) async {
    final auth = _StubAuthProvider();
    final requests = _StubRequestsProvider();

    // Loading state
    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: _StubHospitalsProvider(status: LoadStatus.loading),
        requestsProvider: requests,
      ),
    );
    expect(find.byType(LoadingView), findsOneWidget);

    // Empty state
    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: _StubHospitalsProvider(status: LoadStatus.empty),
        requestsProvider: requests,
      ),
    );
    expect(find.byType(EmptyView), findsOneWidget);

    // Error state + retry recovers to data
    final errorHospitals = _StubHospitalsProvider(
      status: LoadStatus.error,
      errorMessage: 'فشل التحميل',
    );
    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: errorHospitals,
        requestsProvider: requests,
      ),
    );
    expect(find.byType(ErrorView), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(errorHospitals.reloadCalls, 1);
    expect(find.text('طلب استغاثة دم عاجل'), findsOneWidget);
  });

  testWidgets('Guest mode shows login notice and blocks submit without crashing',
      (tester) async {
    final auth = _StubAuthProvider(user: null);
    final hospitals = _StubHospitalsProvider(
      status: LoadStatus.data,
      hospitals: const [
        HospitalModel(
          id: 'hosp_1',
          name: 'مستشفى أسوان الجامعي',
          address: 'طريق المطار، مدينة أسوان',
          phone: '0972345678',
          latitude: 24.0889,
          longitude: 32.8998,
          urgentBloodTypes: ['O-'],
          requiredUnits: 3,
          distanceKm: 2.4,
        ),
      ],
    );
    final requests = _StubRequestsProvider();

    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: hospitals,
        requestsProvider: requests,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('أنت تتصفح في وضع الزائر'), findsOneWidget);

    await tester.ensureVisible(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.tap(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.pumpAndSettle();

    expect(
      find.text('يرجى تسجيل الدخول أولاً لنشر طلب استغاثة'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Persists blood request to Hive with pending status and navigates to Home',
      (tester) async {
    late AuthProvider auth;
    late HospitalsProvider hospitals;
    late RequestsProvider requests;

    await tester.runAsync(() async {
      auth = AuthProvider();
      await auth.restoreSession();
      final loggedIn = await auth.login('01012345678', '12345678');
      expect(loggedIn, isTrue);

      hospitals = HospitalsProvider();
      await hospitals.loadHospitals();

      requests = RequestsProvider();
      await requests.loadRequests();
    });
    final initialPendingCount = requests.pendingRequests.length;

    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: hospitals,
        requestsProvider: requests,
      ),
    );
    await tester.pumpAndSettle();

    // Select hospital from Hive-backed HospitalsProvider
    await tester.ensureVisible(find.text('اختر المستشفى في نطاق أسوان...'));
    await tester.tap(find.text('اختر المستشفى في نطاق أسوان...'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مستشفى أسوان الجامعي'));
    await tester.pumpAndSettle();
    expect(find.text('مستشفى أسوان الجامعي'), findsAtLeastNWidgets(1));

    // Select blood type
    await tester.ensureVisible(find.text('A+'));
    await tester.tap(find.text('A+'));
    await tester.pumpAndSettle();

    // Increment and decrement units stepper
    await tester.ensureVisible(find.byIcon(Icons.add_rounded));
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);

    // Fill contact fields
    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'مثال: د. محمود أسواني أو محمد إبراهيم'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'مثال: د. محمود أسواني أو محمد إبراهيم'),
      'د. محمود أسواني',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '01012345678'),
      '01099887766',
    );

    // Submit
    await tester.ensureVisible(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.tap(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    // Navigated to Home
    expect(find.text('HomeScreen'), findsOneWidget);

    // Verify saved in Hive even after creating a fresh RequestsProvider instance
    final freshRequestsProvider = RequestsProvider();
    await tester.runAsync(() => freshRequestsProvider.loadRequests());
    expect(freshRequestsProvider.pendingRequests.length, initialPendingCount + 1);

    final created = freshRequestsProvider.pendingRequests.firstWhere(
      (r) => r.contactPhone == '01099887766',
    );
    expect(created.hospitalId, 'hosp_1');
    expect(created.hospitalName, 'مستشفى أسوان الجامعي');
    expect(created.bloodType, 'A+');
    expect(created.unitsNeeded, 4);
    expect(created.patientName, 'د. محمود أسواني');
    expect(created.contactPhone, '01099887766');
    expect(created.status, 'pending');
    expect(created.createdBy, auth.currentUser!.id);
  });

  testWidgets('Shows loading while saving and preserves form data when save fails',
      (tester) async {
    final completer = Completer<bool>();
    final auth = _StubAuthProvider(
      user: const UserModel(
        id: 'user_donor_1',
        name: 'أحمد مصطفى التوني',
        phone: '01012345678',
        bloodType: 'O-',
        city: 'أسوان',
        role: 'donor',
      ),
    );
    final hospitals = _StubHospitalsProvider(
      status: LoadStatus.data,
      hospitals: const [
        HospitalModel(
          id: 'hosp_1',
          name: 'مستشفى أسوان الجامعي',
          address: 'طريق المطار، مدينة أسوان',
          phone: '0972345678',
          latitude: 24.0889,
          longitude: 32.8998,
          urgentBloodTypes: ['O-'],
          requiredUnits: 3,
          distanceKm: 2.4,
        ),
      ],
    );
    final requests = _StubRequestsProvider(
      shouldSucceed: false,
      pendingCompleter: completer,
    );

    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: hospitals,
        requestsProvider: requests,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('اختر المستشفى في نطاق أسوان...'));
    await tester.tap(find.text('اختر المستشفى في نطاق أسوان...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مستشفى أسوان الجامعي'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'مثال: د. محمود أسواني أو محمد إبراهيم'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'مثال: د. محمود أسواني أو محمد إبراهيم'),
      'محمد إبراهيم',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '01012345678'),
      '01055443322',
    );

    await tester.ensureVisible(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.tap(find.text('نشر طلب الاستغاثة الفوري'));
    await tester.pump();

    // Button shows loading state while saving
    expect(find.text('جاري حفظ ونشر الطلب...'), findsOneWidget);

    // Complete with failure
    completer.complete(false);
    await tester.pumpAndSettle();

    expect(
      find.text('فشل الاتصال بقاعدة البيانات المحلية'),
      findsOneWidget,
    );
    // Data is preserved
    expect(find.text('مستشفى أسوان الجامعي'), findsOneWidget);
    expect(find.text('محمد إبراهيم'), findsOneWidget);
    expect(find.text('01055443322'), findsOneWidget);
  });

  testWidgets('Renders cleanly in Dark Mode on narrow 320px width without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _StubAuthProvider();
    final hospitals = _StubHospitalsProvider(
      status: LoadStatus.data,
      hospitals: const [
        HospitalModel(
          id: 'hosp_1',
          name: 'مستشفى أسوان الجامعي',
          address: 'طريق المطار، مدينة أسوان',
          phone: '0972345678',
          latitude: 24.0889,
          longitude: 32.8998,
          urgentBloodTypes: ['O-'],
          requiredUnits: 3,
          distanceKm: 2.4,
        ),
      ],
    );
    final requests = _StubRequestsProvider();

    await tester.pumpWidget(
      _buildTestApp(
        authProvider: auth,
        hospitalsProvider: hospitals,
        requestsProvider: requests,
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('طلب استغاثة دم عاجل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
