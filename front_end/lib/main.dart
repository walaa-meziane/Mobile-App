import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_theme.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/hydration_provider.dart';
import 'core/providers/ble_provider.dart';
import 'core/providers/theme_provider.dart';
import 'package:easy_localization/easy_localization.dart';

import 'features/splash/splash_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/hydration/hydration_screen.dart';
import 'features/history/history_screen.dart';
import 'features/bracelet/bracelet_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/settings/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      useOnlyLangCode: true,
      child: const SmartHydrationApp(),
    ),
  );
}

class SmartHydrationApp extends StatelessWidget {
  const SmartHydrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HydrationProvider()),
        ChangeNotifierProvider(create: (_) => BleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Smart Dehydration',
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            theme: buildLightTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: themeProvider.themeMode,
            initialRoute: '/',
            routes: {
              '/':          (_) => const SplashScreen(),
              '/auth':      (_) => const AuthScreen(),
              '/home':      (_) => const MainShell(),
              '/bracelet':  (_) => const BraceletScreen(),
              '/history':   (_) => const HistoryScreen(),
              '/profile':   (_) => const ProfileScreen(),
              '/settings':  (_) => const SettingsScreen(),
            },
          );
        },
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  List<double> _pendingLogs = []; // individual pending water entries

  @override
  void initState() {
    super.initState();
    _loadPendingLogs();
  }

  Future<void> _loadPendingLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? saved = prefs.getStringList('pending_logs');
    if (saved != null) {
      setState(() {
        _pendingLogs = saved.map((s) => double.tryParse(s) ?? 0.0).toList();
      });
    }
  }

  Future<void> _savePendingLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> toSave = _pendingLogs.map((d) => d.toString()).toList();
    await prefs.setStringList('pending_logs', toSave);
  }

  double get _pendingWaterMl =>
      _pendingLogs.fold(0.0, (sum, v) => sum + v);

  List<_NavItem> get _navItems => [
    _NavItem(icon: Icons.home_rounded,      label: 'home'.tr()),
    _NavItem(icon: Icons.bar_chart_rounded, label: 'history'.tr()),
    _NavItem(icon: Icons.person_rounded,    label: 'profile'.tr()),
    _NavItem(icon: Icons.settings_rounded,  label: 'settings'.tr()),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            pendingWaterMl: _pendingWaterMl,
            pendingLogs: List.unmodifiable(_pendingLogs),
            onAddPending: (ml) {
              setState(() => _pendingLogs.add(ml));
              _savePendingLogs();
            },
            onRemovePendingAt: (index) {
              setState(() => _pendingLogs.removeAt(index));
              _savePendingLogs();
            },
            onClearPending: () {
              setState(() => _pendingLogs.clear());
              _savePendingLogs();
            },
          ),
          const HistoryScreen(isMain: true),
          const ProfileScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        navItems: _navItems,
        onTap: (i) => setState(() => _currentIndex = i),
        onAiTap: () async {
          // Capture provider + session state BEFORE the async gap
          final hydrationProvider = context.read<HydrationProvider>();
          final hadSession = hydrationProvider.currentSession != null;

          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HydrationScreen(
                pendingWaterMl: _pendingWaterMl,
              ),
            ),
          );
          // Only clear pending logs if a NEW session was created
          // (user didn't just press back without completing the flow)
          if (!mounted) return;
          final hasNewSession =
              !hadSession && hydrationProvider.currentSession != null;
          if (hasNewSession) {
            setState(() => _pendingLogs.clear());
            _savePendingLogs();
          }
        },

      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> navItems;
  final ValueChanged<int> onTap;
  final VoidCallback onAiTap;

  const _BottomNav({
    required this.currentIndex,
    required this.navItems,
    required this.onTap,
    required this.onAiTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: AppColors.borderOf(context),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 80,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ...List.generate(2, (i) => _buildTab(context, i)),

              // ✅ زر START في المنتصف — أيقونة play_arrow الأصلية
              Expanded(
                child: GestureDetector(
                  onTap: onAiTap,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary
                                  .withValues(alpha: 0.45),
                              blurRadius: 18,
                              spreadRadius: 2,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        // ✅ أيقونة START الأصلية
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'START',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              ...List.generate(2, (i) => _buildTab(context, i + 2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, int i) {
    final selected = i == currentIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                navItems[i].icon,
                size: 22,
                color: selected
                    ? AppColors.primary
                    : AppColors.textMutedOf(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              navItems[i].label,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.normal,
                color: selected
                    ? AppColors.primary
                    : AppColors.textMutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}