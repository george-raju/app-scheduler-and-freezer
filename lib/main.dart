import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_block_provider.dart';
import 'providers/schedule_provider.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/app_list_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/report_screen.dart';
import 'screens/device_usage_screen.dart';
import 'services/notification_service.dart';
import 'providers/settings_provider.dart';
import 'screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const FreezeSchedulerApp());
}

/// Provides the current user role down the widget tree.
class UserRoleProvider extends ChangeNotifier {
  UserRole? _role;
  UserRole? get role => _role;
  bool get isParent => _role == UserRole.parent;

  void login(UserRole role) {
    _role = role;
    notifyListeners();
  }

  void logout() {
    _role = null;
    notifyListeners();
  }
}

class FreezeSchedulerApp extends StatelessWidget {
  const FreezeSchedulerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserRoleProvider()),
        ChangeNotifierProvider(
          create: (_) => AppBlockProvider()..loadInstalledApps(),
        ),
        ChangeNotifierProvider(
          create: (_) => ScheduleProvider()..loadSchedules(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider()..loadSettings(),
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Freeze Scheduler',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF6C63FF),
          scaffoldBackgroundColor: const Color(0xFF0F0F1A),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0F0F1A),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
          ),
          cardTheme: CardThemeData(
            color: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          colorSchemeSeed: const Color(0xFF6C63FF),
        ),
        home: const _AuthGate(),
        routes: {
          '/apps': (_) => const AppListScreen(),
          '/schedules': (_) => const ScheduleScreen(),
          '/settings': (_) => const SettingsScreen(),
          '/reports': (_) => const ReportScreen(),
          '/device_usage': (_) => const DeviceUsageScreen(),
        },
      ),
    );
  }
}

/// Shows onboarding on first launch. Then shows login if not authenticated.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _isLoading = true;
  bool _seenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkFirstRun();
  }

  Future<void> _checkFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    _seenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    setState(() => _seenOnboarding = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
        ),
      );
    }

    if (!_seenOnboarding) {
      return OnboardingScreen(onComplete: _completeOnboarding);
    }

    final roleProvider = context.watch<UserRoleProvider>();
    if (roleProvider.role == null) {
      return LoginScreen(onLogin: (role) => roleProvider.login(role));
    }

    return const DashboardScreen();
  }
}
