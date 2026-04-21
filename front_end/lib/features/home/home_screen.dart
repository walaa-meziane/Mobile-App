import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../widgets/status_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ringController;
  late Animation<double> _ringAnimation;
  double _lastPercent = 0;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _ringAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final hydration = context.read<HydrationProvider>();
      hydration.loadDashboard(profile: auth.profile);
      hydration.refreshCurrentSession();
    });
  }

  void _animateRing(double newPercent) {
    if ((newPercent - _lastPercent).abs() < 0.001) return;
    _ringAnimation = Tween<double>(
      begin: _lastPercent,
      end: newPercent,
    ).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );
    _ringController
      ..reset()
      ..forward();
    _lastPercent = newPercent;
  }

  @override
  void dispose() {
    _ringController.dispose();
    super.dispose();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble       = context.watch<BleProvider>();
    final profile   = auth.profile;
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final primary   = AppColors.primaryOf(context);

    _animateRing(hydration.progressPercent);

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: () async {
            await hydration.loadDashboard(profile: auth.profile);
            await hydration.refreshCurrentSession();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── HEADER ───────────────────────────────────────────────
                Row(
                  children: [
                    // Avatar
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryOf(context),
                            AppColors.secondaryOf(context),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          profile?.username.isNotEmpty == true
                              ? profile!.username[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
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
                            _greeting(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            profile?.username ?? 'there',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // BLE chip
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/bracelet'),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: ble.isConnected
                              ? AppColors.hydrated.withValues(alpha: 0.12)
                              : AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: ble.isConnected
                                ? AppColors.hydrated
                                : AppColors.borderOf(context),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              ble.isConnected
                                  ? Icons.bluetooth_connected_rounded
                                  : Icons.bluetooth_rounded,
                              size: 14,
                              color: ble.isConnected
                                  ? AppColors.hydrated
                                  : AppColors.textMutedOf(context),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              ble.isConnected ? 'Connected' : 'Connect',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: ble.isConnected
                                    ? AppColors.hydrated
                                    : AppColors.textMutedOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── HYDRATION CARD ────────────────────────────────────────
                AnimatedBuilder(
                  animation: _ringAnimation,
                  builder: (context, _) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? const [Color(0xFF0A3056), Color(0xFF0A84FF)]
                              : const [Color(0xFF7DD3F0), Color(0xFF50AFCC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.35),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Ring
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CircularProgressIndicator(
                                  value: _ringAnimation.value,
                                  strokeWidth: 10,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.15),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          Colors.white),
                                  strokeCap: StrokeCap.round,
                                ),
                                Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${(_ringAnimation.value * 100).toStringAsFixed(0)}%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const Text(
                                        'of goal',
                                        style: TextStyle(
                                          color: Colors.white60,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${(hydration.waterConsumedToday / 1000).toStringAsFixed(1)} L',
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  'of ${(hydration.recommendedGoal / 1000).toStringAsFixed(1)} L goal',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Sensor row
                                ble.isConnected && ble.latestData != null
                                    ? Row(
                                        children: [
                                          _SensorTile(
                                            icon: Icons.thermostat_rounded,
                                            label: 'Skin Temp',
                                            value:
                                                '${ble.latestData!.skinTemp.toStringAsFixed(1)}°C',
                                          ),
                                          const SizedBox(width: 18),
                                          _SensorTile(
                                            icon: Icons.water_drop_rounded,
                                            label: 'Humidity',
                                            value:
                                                '${ble.latestData!.humidity.toStringAsFixed(0)}%',
                                          ),
                                        ],
                                      )
                                    : Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.bluetooth_disabled_rounded,
                                              size: 13,
                                              color: Colors.white70,
                                            ),
                                            SizedBox(width: 5),
                                            Text(
                                              'Connect bracelet\nto see data',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 11,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // ── SESSION STATUS ────────────────────────────────────────
                if (hydration.currentSession == null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOf(context).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primaryOf(context).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.play_circle_outline_rounded,
                                color: AppColors.primaryOf(context), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'No active session',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Start a session to track your hydration and run AI Analysis.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _StartSessionButton(),
                      ],
                    ),
                  ),
                // ── QUICK LOG ─────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quick Log',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: AppColors.textPrimaryOf(context),
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      '${(hydration.recommendedGoal - hydration.waterConsumedToday).clamp(0, double.infinity).toStringAsFixed(0)} ml remaining',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedBuilder(
                    animation: _ringAnimation,
                    builder: (context, _) => LinearProgressIndicator(
                      value: _ringAnimation.value,
                      minHeight: 6,
                      backgroundColor:
                          primary.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(primary),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [100.0, 250.0, 500.0].map((ml) {
                    return Expanded(
                      child: Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        child: _WaterButton(
                          ml: ml,
                          onTap: () async {
                            final messenger =
                                ScaffoldMessenger.of(context);
                            if (hydration.currentSession == null) {
                              messenger.showSnackBar(const SnackBar(
                                content: Text(
                                    'Start a session from AI Analysis first.'),
                                backgroundColor: AppColors.warning,
                              ));
                              return;
                            }
                            final ok = await hydration.logWater(ml);
                            if (ok && mounted) {
                              messenger.showSnackBar(SnackBar(
                                content: Text(
                                    '✅ ${ml.toInt()} ml logged!'),
                                backgroundColor: AppColors.hydrated,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12)),
                              ));
                            }
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 28),

                // ── FEATURE CARDS ─────────────────────────────────────────
                Text(
                  'Features',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.textPrimaryOf(context),
                    letterSpacing: -0.2,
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
                  children: const [
                    _FeatureCard(
                      icon: Icons.biotech_rounded,
                      title: 'AI Analysis',
                      subtitle: 'Fusion result',
                      color: Color(0xFF50AFCC),
                      route: '/hydration',
                    ),
                    _FeatureCard(
                      icon: Icons.history_rounded,
                      title: 'History',
                      subtitle: 'Past records',
                      color: Color(0xFF6C63FF),
                      route: '/history',
                    ),
                    _FeatureCard(
                      icon: Icons.person_rounded,
                      title: 'Profile',
                      subtitle: 'My info',
                      color: Color(0xFFFF9500),
                      route: '/profile',
                    ),
                    _FeatureCard(
                      icon: Icons.settings_rounded,
                      title: 'Settings',
                      subtitle: 'Preferences',
                      color: Color(0xFF34C759),
                      route: '/settings',
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── LAST ANALYSIS ─────────────────────────────────────────
                if (hydration.lastResult != null) ...[
                  Text(
                    'Last Analysis',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardOf(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.borderOf(context), width: 0.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                              status: hydration.lastResult!.finalStatus,
                            ),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13,
                              color: AppColors.textMutedOf(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          hydration.lastResult!.advice,
                          style: TextStyle(
                            color: AppColors.textMutedOf(context),
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SENSOR TILE
// ═══════════════════════════════════════════════════════════════════════════

class _SensorTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SensorTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: Colors.white70),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// WATER BUTTON
// ═══════════════════════════════════════════════════════════════════════════

class _WaterButton extends StatefulWidget {
  final double ml;
  final VoidCallback onTap;

  const _WaterButton({required this.ml, required this.onTap});

  @override
  State<_WaterButton> createState() => _WaterButtonState();
}

class _WaterButtonState extends State<_WaterButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.93).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: primary.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.water_drop_rounded, size: 22, color: primary),
              const SizedBox(height: 4),
              Text(
                '${widget.ml.toInt()} ml',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FEATURE CARD
// ═══════════════════════════════════════════════════════════════════════════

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
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.borderOf(context),
            width: 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 26, color: color),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimaryOf(context),
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// START SESSION BUTTON
// ═══════════════════════════════════════════════════════════════════════════

class _StartSessionButton extends StatefulWidget {
  const _StartSessionButton();

  @override
  State<_StartSessionButton> createState() => _StartSessionButtonState();
}

class _StartSessionButtonState extends State<_StartSessionButton> {
  String _activity = 'Moderate';
  bool _loading = false;

  Future<void> _start() async {
    setState(() => _loading = true);
    final hydration = context.read<HydrationProvider>();
    final ble = context.read<BleProvider>();

    double? ambientTemp;
    double? ambientHum;
    if (ble.isConnected && ble.latestData != null) {
      ambientTemp = ble.latestData!.ambientTemp;
      ambientHum  = ble.latestData!.humidity;
    }

    final ok = await hydration.startSession(
      activityLevel: _activity,
      ambientTemperature: ambientTemp,
      ambientHumidity: ambientHum,
    );

    setState(() => _loading = false);

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Session started! Activity: $_activity'),
          backgroundColor: AppColors.hydrated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    } else if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hydration.error ?? 'Failed to start session',
          ),
          backgroundColor: AppColors.dehydrated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Activity selector
        Text(
          'Activity Level',
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textMutedOf(context),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: ['Low', 'Moderate', 'High'].map((a) {
            final sel = a == _activity;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _activity = a),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin:
                      EdgeInsets.only(right: a != 'High' ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: sel
                        ? primary
                        : AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: sel
                          ? primary
                          : AppColors.borderOf(context),
                    ),
                  ),
                  child: Text(
                    a,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel
                          ? Colors.white
                          : AppColors.textMutedOf(context),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),

        // Start button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _loading ? null : _start,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.play_arrow_rounded, size: 20),
            label: Text(
              _loading ? 'Starting...' : 'Start Session',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}