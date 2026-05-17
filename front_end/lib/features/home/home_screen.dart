import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/utils/advice_translator.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  final double pendingWaterMl;
  final List<double> pendingLogs;
  final ValueChanged<double>? onAddPending;
  final ValueChanged<int>? onRemovePendingAt;
  final VoidCallback? onClearPending;
  // Keep for back-compat (unused now)
  final ValueChanged<double>? onPendingWaterChanged;

  const HomeScreen({
    super.key,
    this.pendingWaterMl = 0,
    this.pendingLogs = const [],
    this.onAddPending,
    this.onRemovePendingAt,
    this.onClearPending,
    this.onPendingWaterChanged,
  });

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
    });
  }

  void _animateRing(double newPercent) {
    if ((newPercent - _lastPercent).abs() < 0.001) return;
    _ringAnimation = Tween<double>(
      begin: _lastPercent,
      end: newPercent,
    ).animate(CurvedAnimation(
        parent: _ringController, curve: Curves.easeOutCubic));
    _ringController..reset()..forward();
    _lastPercent = newPercent;
  }

  @override
  void dispose() {
    _ringController.dispose();
    super.dispose();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'greeting_morning'.tr();
    if (h < 17) return 'greeting_afternoon'.tr();
    return 'greeting_evening'.tr();
  }

  Future<void> _handleWaterLog(double ml) async {
    final hydration = context.read<HydrationProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (hydration.currentSession != null) {
      final ok = await hydration.logWater(ml);
      if (ok && mounted) {
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(
          content: Text('✅ ${ml.toInt()} ${'water_logged'.tr()}'),
          backgroundColor: AppColors.hydrated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ));
      }
    } else {
      widget.onAddPending?.call(ml);
      final newTotal = widget.pendingWaterMl + ml;
      messenger.clearSnackBars();
      messenger.showSnackBar(SnackBar(
        content: Text(
          '💧 ${ml.toInt()} ${'water_added'.tr()} (${newTotal.toInt()} ${'water_total'.tr()}) — ${'water_pending_msg'.tr()}',
        ),
        backgroundColor: AppColors.primaryOf(context),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble       = context.watch<BleProvider>();
    final profile   = auth.profile;
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final primary   = AppColors.primaryOf(context);
    final pendingWater = widget.pendingWaterMl;

    final totalWater = hydration.waterConsumedToday + pendingWater;
    final totalProgress = hydration.recommendedGoal > 0
        ? (totalWater / hydration.recommendedGoal).clamp(0.0, 1.0)
        : 0.0;
    _animateRing(totalProgress);

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: () async {
            await hydration.loadDashboard(profile: auth.profile);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── HEADER ────────────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 48, height: 48,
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
                          Text(_greeting(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(profile?.username ?? 'greeting_default'.tr(),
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
                    GestureDetector(
                      onTap: () {
                        context.read<ThemeProvider>().toggle();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceOf(context),
                          border: Border.all(
                            color: AppColors.borderOf(context),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          size: 18,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                              ble.isConnected ? 'connected'.tr() : 'connect'.tr(),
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
                          SizedBox(
                            width: 120, height: 120,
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
                                      Text('of'.tr(),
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
                                Text('hydration_status'.tr(),
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${(totalWater / 1000).toStringAsFixed(1)} ${'liter_short'.tr()}',
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                  Text(
                                    '${'of'.tr()} ${(hydration.recommendedGoal / 1000).toStringAsFixed(1)} ${'liter_short'.tr()} ${'goal'.tr().toLowerCase()}',
                                    style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'daily_goal_reset'.tr(),
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 10),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ble.isConnected && ble.latestData != null
                                    ? Wrap(
                                        spacing: 12,
                                        runSpacing: 8,
                                        children: [
                                          _SensorTile(
                                            icon: Icons.thermostat_rounded,
                                            label: 'skin_temp'.tr(),
                                            value:
                                                '${ble.latestData!.skinTemp.toStringAsFixed(1)}°C',
                                          ),
                                          _SensorTile(
                                            icon: Icons.water_drop_rounded,
                                            label: 'humidity'.tr(),
                                            value:
                                                '${ble.latestData!.humidity.toStringAsFixed(0)}%',
                                          ),
                                        ])
                                    : Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons
                                                  .bluetooth_disabled_rounded,
                                              size: 13,
                                              color: Colors.white70,
                                            ),
                                            SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                'connect_to_see_data'.tr(),
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11,
                                                  height: 1.4,
                                                ),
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

                // ── QUICK LOG ─────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text('quick_log'.tr(),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            color: AppColors.textPrimaryOf(context),
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (hydration.currentSession != null) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => const _WaterLogsSheet(),
                              );
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'edit'.tr(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => _PendingWaterEditSheet(
                                  logs: widget.pendingLogs,
                                  onRemoveAt: (i) =>
                                      widget.onRemovePendingAt?.call(i),
                                  onClearAll: () =>
                                      widget.onClearPending?.call(),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'edit'.tr(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      hydration.currentSession != null
                          ? '${(hydration.recommendedGoal - totalWater).clamp(0, double.infinity).toStringAsFixed(0)} ${'ml_remaining'.tr()}'
                          : '${pendingWater.toInt()} ${'ml_pending'.tr()}',
                      style: TextStyle(
                        fontSize: 12,
                        color: hydration.currentSession != null
                            ? AppColors.textMutedOf(context)
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                if (hydration.currentSession == null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      'log_water_now'.tr(),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.warning),
                    ),
                  ),

                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedBuilder(
                    animation: _ringAnimation,
                    builder: (context, _) => LinearProgressIndicator(
                      value: _ringAnimation.value,
                      minHeight: 6,
                      backgroundColor: primary.withValues(alpha: 0.12),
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
                          onTap: () => _handleWaterLog(ml),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 28),

                // ── LAST RESULTS — دائماً يظهر ────────────────────────────
                Text('last_analysis_results'.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.textPrimaryOf(context),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 12),
                if (hydration.lastResult != null) ...[
                  Row(
                    children: [
                      Expanded(child: _ResultSquare(
                        label: 'body'.tr(),
                        status: hydration.lastResult!.bodyStatus.tr(),
                        percentage: hydration.lastResult!.bodyPercentage,
                        icon: Icons.accessibility_new_rounded,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: _ResultSquare(
                        label: 'skin'.tr(),
                        status: hydration.lastResult!.skinStatus.tr(),
                        percentage: hydration.lastResult!.skinPercentage,
                        icon: Icons.fingerprint_rounded,
                      )),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardOf(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.borderOf(context), width: 0.5),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_rounded,
                            size: 16, color: AppColors.warning),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            getLocalizedAdvice(
                              finalStatus: hydration.lastResult!.finalStatus,
                              bodyStatus: hydration.lastResult!.bodyStatus,
                              skinStatus: hydration.lastResult!.skinStatus,
                              bodyPercentage: hydration.lastResult!.bodyPercentage,
                              remainingWaterMl: hydration.lastResult!.remainingWaterMl,
                            ),
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else
                  // ✅ Placeholder إذا لا توجد نتائج
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.cardOf(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.borderOf(context), width: 0.5),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.insights_rounded,
                          size: 40,
                          color: AppColors.textMutedOf(context)
                              .withValues(alpha: 0.3)),
                        const SizedBox(height: 8),
                        Text('no_analysis_yet'.tr(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'run_ai_to_see'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMutedOf(context)
                                .withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 28),

                // ── FEATURES ─────────────────────────────────────────────
                Text('features'.tr(),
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
                  children: [
                    _FeatureCard(
                      icon: Icons.history_rounded,
                      title: 'history'.tr(),
                      subtitle: 'Past records',
                      color: Color(0xFF6C63FF),
                      route: '/history',
                    ),
                    _FeatureCard(
                      icon: Icons.person_rounded,
                      title: 'profile'.tr(),
                      subtitle: 'My info',
                      color: Color(0xFFFF9500),
                      route: '/profile',
                    ),
                    _FeatureCard(
                      icon: Icons.bluetooth_rounded,
                      title: 'bracelet_status'.tr().replaceAll(' Status', ''),
                      subtitle: 'BLE connect',
                      color: Color(0xFF34C759),
                      route: '/bracelet',
                    ),
                    _FeatureCard(
                      icon: Icons.settings_rounded,
                      title: 'settings'.tr(),
                      subtitle: 'Preferences',
                      color: Color(0xFFFF6B6B),
                      route: '/settings',
                    ),
                  ],
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// RESULT SQUARE
// ═══════════════════════════════════════════════════════════════════════════

class _ResultSquare extends StatelessWidget {
  final String label;
  final String status;
  final double percentage;
  final IconData icon;
  final bool isMain;

  const _ResultSquare({
    required this.label,
    required this.status,
    required this.percentage,
    required this.icon,
    this.isMain = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 12),
          Text('${percentage.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(label.toUpperCase(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: 0.5,
            ),
          ),
        ],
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
  const _SensorTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 13, color: Colors.white70),
          const SizedBox(width: 4),
          Text(label,
              style:
                  const TextStyle(color: Colors.white70, fontSize: 11)),
        ]),
        const SizedBox(height: 2),
        Text(value,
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
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.93)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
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
                color: primary.withValues(alpha: 0.25), width: 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.water_drop_rounded, size: 22, color: primary),
              const SizedBox(height: 4),
              Text('${widget.ml.toInt()} ${'ml'.tr()}',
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
              color: AppColors.borderOf(context), width: 0.5),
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
                Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle,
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

class _WaterLogsSheet extends StatelessWidget {
  const _WaterLogsSheet();

  @override
  Widget build(BuildContext context) {
    final hydration = context.watch<HydrationProvider>();
    final session = hydration.currentSession;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'water_logs'.tr(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 16),
          if (session == null || session.logs.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  'no_water_logs_yet'.tr(),
                  style: TextStyle(color: AppColors.textMutedOf(context)),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: session.logs.length,
                itemBuilder: (context, index) {
                  // Show newest first
                  final log = session.logs[session.logs.length - 1 - index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderOf(context), width: 0.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.water_drop_rounded, color: AppColors.hydrated, size: 24),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${log.amount.toInt()} ml',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimaryOf(context),
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                DateFormat('HH:mm').format(log.time.toLocal()),
                                style: TextStyle(
                                  color: AppColors.textMutedOf(context),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dehydrated),
                          onPressed: () async {
                            await hydration.undoWater(logId: log.id);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PENDING WATER EDIT SHEET
// ═══════════════════════════════════════════════════════════════════════════

class _PendingWaterEditSheet extends StatefulWidget {
  final List<double> logs;
  final ValueChanged<int>? onRemoveAt;
  final VoidCallback? onClearAll;

  const _PendingWaterEditSheet({
    required this.logs,
    this.onRemoveAt,
    this.onClearAll,
  });

  @override
  State<_PendingWaterEditSheet> createState() =>
      _PendingWaterEditSheetState();
}

class _PendingWaterEditSheetState extends State<_PendingWaterEditSheet> {
  // Local mutable copy — so the sheet updates instantly without waiting for parent
  late final List<double> _localLogs;

  @override
  void initState() {
    super.initState();
    _localLogs = List<double>.from(widget.logs);
  }

  void _removeAt(int realIndex) {
    setState(() => _localLogs.removeAt(realIndex));
    widget.onRemoveAt?.call(realIndex);
    if (_localLogs.isEmpty && mounted) Navigator.pop(context);
  }

  void _clearAll() {
    widget.onClearAll?.call();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    final lang    = Localizations.localeOf(context).languageCode;
    final total   = _localLogs.fold(0.0, (s, v) => s + v);

    final String title = lang == 'ar'
        ? 'تعديل الماء المعلّق'
        : lang == 'fr' ? "Modifier l'eau en attente" : 'Edit Pending Water';
    final String clearLabel = lang == 'ar'
        ? 'مسح الكل'
        : lang == 'fr' ? 'Tout effacer' : 'Clear All';
    final String emptyLabel = lang == 'ar'
        ? 'لا يوجد ماء مسجّل'
        : lang == 'fr' ? 'Aucune eau enregistrée' : 'No water logged yet';
    final String totalLabel = lang == 'ar'
        ? 'الإجمالي'
        : lang == 'fr' ? 'Total' : 'Total';

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title + total badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.3,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Text(
                  '$totalLabel: ${total.toInt()} ml',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // List
          Expanded(
            child: _localLogs.isEmpty
                ? Center(
                    child: Text(
                      emptyLabel,
                      style: TextStyle(
                        color: AppColors.textMutedOf(context),
                        fontSize: 14,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _localLogs.length,
                    itemBuilder: (ctx, index) {
                      // Newest first
                      final realIndex = _localLogs.length - 1 - index;
                      final ml = _localLogs[realIndex];
                      return AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: AppColors.borderOf(context),
                                width: 0.5),
                          ),
                          child: Row(
                            children: [
                              // Water icon
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.water_drop_rounded,
                                    color: primary, size: 18),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                '${ml.toInt()} ml',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              const Spacer(),
                              // Red trash icon — instant local delete
                              GestureDetector(
                                onTap: () => _removeAt(realIndex),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.dehydrated
                                        .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.dehydrated,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Clear all button
          if (_localLogs.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _clearAll,
                icon: const Icon(Icons.delete_sweep_rounded,
                    color: AppColors.dehydrated, size: 18),
                label: Text(
                  clearLabel,
                  style: const TextStyle(
                    color: AppColors.dehydrated,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(
                      color: AppColors.dehydrated, width: 1.2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

