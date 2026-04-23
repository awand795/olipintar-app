import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/register_screen.dart';
import 'presentation/screens/dashboard_screen.dart';
import 'presentation/screens/vehicle_setup_screen.dart';
import 'presentation/screens/ai_chat_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/screens/garage_details_screen.dart';
import 'presentation/screens/statistics_screen.dart';
import 'presentation/screens/fuel_history_screen.dart';
import 'presentation/screens/emergency_screen.dart';
import 'data/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  await NotificationService().init();

  runApp(const ProviderScope(child: MyApp()));
}

final _router = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
    GoRoute(path: '/vehicle-setup', builder: (context, state) => const VehicleSetupScreen()),
    GoRoute(path: '/ai-chat', builder: (context, state) => const AIChatScreen()),
    GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    GoRoute(path: '/garage-details', builder: (context, state) => const GarageDetailsScreen()),
    GoRoute(path: '/statistics', builder: (context, state) => const StatisticsScreen()),
    GoRoute(path: '/fuel-history', builder: (context, state) => const FuelHistoryScreen()),
    GoRoute(path: '/emergency', builder: (context, state) => const EmergencyScreen()),
  ],
  redirect: (context, state) {
    final session = Supabase.instance.client.auth.currentSession;
    final loggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/register';

    if (session == null) {
      return loggingIn ? null : '/login';
    }

    if (loggingIn) {
      return '/dashboard';
    }

    return null;
  },
);

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'OliPintar',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
