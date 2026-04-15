import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../widgets/custom_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HydrationProvider>().loadDashboard();
      context.read<HydrationProvider>().refreshCurrentSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble = context.watch<BleProvider>();
    final profile = auth.profile;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await hydration.loadDashboard();
            await hydration.refreshCurrentSession();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── HEADER ──────────────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.secondary],
                        ),
                      ),
                      child: Center(
                        child: Text(
                          profile?.username.isNotEmpty == true
                              ? profile!.username[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, ${profile?.username ?? 'there'} 👋',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'Stay hydrated today!',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    // BLE chip
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/bracelet'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ble.isConnected
                              ? AppColors.hydrated.withValues(alpha: 0.15)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: ble.isConnected
                                ? AppColors.hydrated
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.bluetooth_rounded,
                              size: 14,
                              color: ble.isConnected
                                  ? AppColors.hydrated
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ble.isConnected ? 'Connected' : 'Connect',
                              style: TextStyle(
                                fontSize: 12,
                                color: ble.isConnected
                                    ? AppColors.hydrated
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── WATER PROGRESS CARD ─────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0A3056), Color(0xFF0A84FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Ring
                      HydrationRing(
                        percent: hydration.progressPercent,
                        size: 130,
                        label:
                            '${(hydration.progressPercent * 100).toStringAsFixed(0)}%',
                        sublabel: 'of goal',
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Hydration Status',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${(hydration.waterConsumedToday / 1000).toStringAsFixed(1)} L',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'of ${(hydration.recommendedGoal / 1000).toStringAsFixed(1)} L goal',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                InfoTile(
                                  icon: Icons.thermostat_rounded,
                                  label: 'Skin Temp',
                                  value: ble.latestData != null
                                      ? '${ble.latestData!.skinTemp.toStringAsFixed(1)}°C'
                                      : '--',
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 20),
                                InfoTile(
                                  icon: Icons.water_rounded,
                                  label: 'Humidity',
                                  value: ble.latestData != null
                                      ? '${ble.latestData!.humidity.toStringAsFixed(0)}%'
                                      : '--',
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── QUICK LOG WATER ─────────────────────────────────────────
                const Text(
                  'Quick Log Water',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [100.0, 250.0, 500.0].map((ml) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _WaterButton(
                          ml: ml,
                          onTap: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            if (hydration.currentSession == null) {
                              messenger.showSnackBar(const SnackBar(
                                content: Text(
                                    'Start a session from the Analysis tab first.'),
                                backgroundColor: AppColors.warning,
                              ));
                              return;
                            }
                            final ok = await hydration.logWater(ml);
                            if (ok && mounted) {
                              messenger.showSnackBar(SnackBar(
                                content: Text('Logged ${ml.toInt()} ml 💧'),
                                backgroundColor: AppColors.hydrated,
                              ));
                            }
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // ── FEATURE CARDS ───────────────────────────────────────────
                const Text(
                  'Features',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.1,
                  children: [
                    _FeatureCard(
                      icon: Icons.biotech_rounded,
                      title: 'AI Analysis',
                      subtitle: 'Fusion result',
                      color: AppColors.primary,
                      route: '/hydration',
                    ),
                    _FeatureCard(
                      icon: Icons.history_rounded,
                      title: 'History',
                      subtitle: 'Past records',
                      color: const Color(0xFF6C63FF),
                      route: '/history',
                    ),
                    _FeatureCard(
                      icon: Icons.watch_rounded,
                      title: 'Bracelet',
                      subtitle: 'BLE sensors',
                      color: AppColors.hydrated,
                      route: '/bracelet',
                    ),
                    _FeatureCard(
                      icon: Icons.person_rounded,
                      title: 'Profile',
                      subtitle: 'My info',
                      color: AppColors.warning,
                      route: '/profile',
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── LAST ANALYSIS SUMMARY ───────────────────────────────────
                if (hydration.lastResult != null) ...[
                  const Text(
                    'Last Analysis',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                                status: hydration.lastResult!.finalStatus),
                            const Spacer(),
                            const Icon(Icons.arrow_forward_ios_rounded,
                                size: 14, color: AppColors.textMuted),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          hydration.lastResult!.advice,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── SUBWIDGETS ─────────────────────────────────────────────────────────────────

class _WaterButton extends StatelessWidget {
  final double ml;
  final VoidCallback onTap;
  const _WaterButton({required this.ml, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            const Icon(Icons.water_drop_rounded,
                size: 22, color: AppColors.primary),
            const SizedBox(height: 4),
            Text(
              '${ml.toInt()} ml',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String route;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, route),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 26, color: color),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
