import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/theme/app_theme.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:lifehub/features/become/become_screen.dart';
import 'package:lifehub/features/dashboard/dashboard_screen.dart';
import 'package:lifehub/features/tasks/tasks_screen.dart';
import 'package:lifehub/features/journal/journal_screen.dart';
import 'package:lifehub/features/finance/finance_screen.dart';
import 'package:lifehub/features/calendar/calendar_screen.dart';
import 'package:lifehub/features/profile/profile_screen.dart';
import 'package:lifehub/features/habits/habits_screen.dart';
import 'package:lifehub/shared/widgets/global_app_bar.dart';
import 'package:lifehub/features/finance/financial_plans_screen.dart';
import 'package:lifehub/shared/widgets/animated_route.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/features/auth/auth_screen.dart';
import 'package:lifehub/features/onboarding/onboarding_screen.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'shared/widgets/no_internet_screen.dart';
import 'dart:io';
import 'package:lifehub/core/utils/notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final supabaseAuthProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

final connectivityProvider = StreamProvider<ConnectivityResult>((ref) {
  return Connectivity().onConnectivityChanged.map((list) => list.first);
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  print('Device timezone: ${DateTime.now().timeZoneName}');
  print('tz.local before set: ${tz.local}');
  tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));
  print('tz.local after set: ${tz.local}');
  await Supabase.initialize(
    url: 'https://zalgcahioxlekhpxknvx.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InphbGdjYWhpb3hsZWtocHhrbnZ4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTI5MTY5MTksImV4cCI6MjA2ODQ5MjkxOX0.Jzm92M5om8V1BAChRuRcAFZSW34cqbqmNX0uxWlKRso',
  );
  await HiveService.initialize();
  await NotificationService().init();
  await NotificationService().requestPermissions();
  runApp(const ProviderScope(child: LifeHubApp()));
}

class LifeHubApp extends ConsumerWidget {
  const LifeHubApp({super.key});

  Future<bool> _needsOnboarding() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return false;
      final res = await Supabase.instance.client
          .from('user_settings')
          .select('onboarding_complete')
          .eq('user_id', user.id)
          .maybeSingle();
      return res == null || res['onboarding_complete'] != true;
    } on SocketException catch (_) {
      rethrow;
    } catch (e) {
      throw Exception('Failed to check onboarding: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);
    final authState = ref.watch(supabaseAuthProvider);
    final session = Supabase.instance.client.auth.currentSession;
    final connectivity = ref.watch(connectivityProvider);
    return MaterialApp(
      title: 'LifeHub',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        // Show a full-screen NoInternetScreen if offline
        final isOffline = connectivity.asData?.value == ConnectivityResult.none;
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            if (isOffline == true)
              Positioned.fill(
                child: NoInternetScreen(
                  onRefresh: () {
                    // Force a rebuild to re-check connectivity
                    (context as Element).markNeedsBuild();
                  },
                ),
              ),
          ],
        );
      },
      home: authState.when(
        data: (state) {
          if (session == null) {
            return const AuthScreen();
          } else {
            // Check onboarding status
            return FutureBuilder<bool>(
              future: _needsOnboarding(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  if (snapshot.error is SocketException) {
                    return NoInternetScreen(
                      onRefresh: () {
                        (context as Element).markNeedsBuild();
                      },
                    );
                  }
                  return Scaffold(
                    body: Center(child: Text('Error: \n${snapshot.error}')),
                  );
                }
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.data == true) {
                  return const OnboardingScreen();
                } else {
                  return const MainScreen();
                }
              },
            );
          }
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text('Auth error: $e'))),
      ),
      debugShowCheckedModeBanner: false,
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/dashboard': (context) => const MainScreen(),
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<String> _screenTitles = [
    'Dashboard',
    'Tasks',
    'Journal',
    'Finance',
  ];

  @override
  Widget build(BuildContext context) {
    // Inject the navigation callback into DashboardScreen
    final screens = [
      DashboardScreen(
        onNavigate: (int index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      const TasksScreen(),
      const JournalScreen(),
      const FinanceScreen(),
    ];
    return Scaffold(
      appBar: _currentIndex == 0
          ? GlobalAppBar(
              title: _screenTitles[_currentIndex],
              showNavigationMenu: true,
              navigationItems: const [
                NavigationMenuItem(
                  value: 'calendar',
                  label: 'Calendar',
                  icon: Icons.calendar_month,
                ),

                NavigationMenuItem(
                  value: 'profile',
                  label: 'Profile & Settings',
                  icon: Icons.person,
                ),
                NavigationMenuItem(
                  value: 'financial_plans',
                  label: 'Financial Plans',
                  icon: Icons.flag,
                ),
                NavigationMenuItem(
                  value: 'become',
                  label: 'Become',
                  icon: Icons.psychology,
                ),
              ],
              onNavigationItemSelected: (value) {
                switch (value) {
                  case 'calendar':
                    Navigator.of(
                      context,
                    ).push(AnimatedRoute.fade(const CalendarScreen()));
                    break;
                  case 'habits':
                    Navigator.of(
                      context,
                    ).push(AnimatedRoute.fade(const HabitsScreen()));
                    break;
                  case 'profile':
                    Navigator.of(
                      context,
                    ).push(AnimatedRoute.fade(const ProfileScreen()));
                    break;
                  case 'financial_plans':
                    Navigator.of(
                      context,
                    ).push(AnimatedRoute.fade(const FinancialPlansScreen()));
                    break;
                  case 'become':
                    Navigator.of(
                      context,
                    ).push(AnimatedRoute.fade(const BecomeScreen()));
                }
              },
            )
          : null,
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_outlined),
            selectedIcon: Icon(Icons.task),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book),
            label: 'Journal',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Finance',
          ),
        ],
      ),
    );
  }
}
