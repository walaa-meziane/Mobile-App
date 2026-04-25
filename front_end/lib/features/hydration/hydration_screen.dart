import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../models/hydration_models.dart';
import '../../widgets/custom_button.dart';

class HydrationScreen extends StatefulWidget {
  final double pendingWaterMl;
  final bool autoStart;
  const HydrationScreen({
    super.key,
    this.pendingWaterMl = 0,
    this.autoStart = false,
  });

  @override
  State<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends State<HydrationScreen>
    with SingleTickerProviderStateMixin {
  bool _useManualSensors = true;
  final _capCtrl      = TextEditingController(text: '45.0');
  final _skinTempCtrl = TextEditingController(text: '32.5');
  final _condCtrl     = TextEditingController(text: '0.8');
  final _humCtrl      = TextEditingController(text: '55.0');
  final _ambTempCtrl  = TextEditingController(text: '25.0');

  AnalysisResult? _result;
  late AnimationController _resultCtrl;
  late Animation<double> _resultAnim;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _resultCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _resultAnim = CurvedAnimation(
      parent: _resultCtrl,
      curve: Curves.easeOutCubic,
    );
    // Auto-show activity sheet when opened from home START button
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _analyze());
    }
  }

  @override
  void dispose() {
    _capCtrl.dispose();
    _skinTempCtrl.dispose();
    _condCtrl.dispose();
    _humCtrl.dispose();
    _ambTempCtrl.dispose();
    _resultCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToResults() {
    Future.delayed(const Duration(milliseconds: 450), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _analyze() async {
    final ble = context.read<BleProvider>();

    // ✅ Always ask for physical activity level before running analysis
    final started = await _showActivitySheet();
    if (!started) return;

    // ✅ If bracelet connected → use live sensor data automatically
    if (ble.isConnected && ble.latestData != null) {
      await _runAnalysisWithBLE(ble.latestData!);
    } else {
      // ✅ No bracelet → show options (manual / connect / later)
      await _showBleOptionsSheet();
    }
  }

  // ✅ تشغيل AI بقيم السوار تلقائياً
  Future<void> _runAnalysisWithBLE(dynamic bleData) async {
    final hydration = context.read<HydrationProvider>();

    final result = await hydration.analyzeFinal(
      electricalCapacitance: bleData.capacitance,
      skinTemperature:       bleData.skinTemp,
      skinConductance:       bleData.conductance,
      ambientHumidity:       bleData.humidity,
      ambientTemperature:    bleData.ambientTemp,
    );

    if (result != null && mounted) {
      setState(() => _result = result);
      _resultCtrl..reset()..forward();
      _scrollToResults();
    }

    final ble = context.read<BleProvider>();
    if (result?.vibrate == true && ble.isConnected) {
      await ble.sendVibrate();
    }
  }

  // ✅ تشغيل AI بقيم يدوية
  Future<void> _runAnalysisManual() async {
    final hydration = context.read<HydrationProvider>();

    final cap      = double.tryParse(_capCtrl.text)      ?? 45;
    final skinTemp = double.tryParse(_skinTempCtrl.text) ?? 32.5;
    final cond     = double.tryParse(_condCtrl.text)     ?? 0.8;
    final hum      = double.tryParse(_humCtrl.text)      ?? 55;
    final ambTemp  = double.tryParse(_ambTempCtrl.text)  ?? 25;

    final result = await hydration.analyzeFinal(
      electricalCapacitance: cap,
      skinTemperature:       skinTemp,
      skinConductance:       cond,
      ambientHumidity:       hum,
      ambientTemperature:    ambTemp,
    );

    if (result != null && mounted) {
      setState(() => _result = result);
      _resultCtrl..reset()..forward();
      _scrollToResults();
    }
  }

  // ✅ Activity Bottom Sheet
  Future<bool> _showActivitySheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ActivityBottomSheet(
        pendingWaterMl: widget.pendingWaterMl,
      ),
    );
    return result == true;
  }

  // ✅ BLE Options Sheet — إذا السوار غير متصل
  Future<void> _showBleOptionsSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BleOptionsSheet(
        onManual: () async {
          Navigator.pop(context);
          // أظهر حقول الإدخال اليدوي
          setState(() => _useManualSensors = true);
          await _runAnalysisManual();
        },
        onConnectBle: () {
          Navigator.pop(context);
          Navigator.pushNamed(context, '/bracelet');
        },
        onDoLater: () {
          Navigator.pop(context);
          // فقط أغلق الـ sheet — session تبقى
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble       = context.watch<BleProvider>();
    final profile   = auth.profile;

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: AppColors.textPrimaryOf(context),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── HEADER ──────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('AI Analysis',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  // ✅ BLE status badge بدل Active badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: ble.isConnected
                          ? AppColors.hydrated.withValues(alpha: 0.10)
                          : AppColors.warning.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ble.isConnected
                            ? AppColors.hydrated
                            : AppColors.warning,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ble.isConnected
                              ? Icons.bluetooth_connected_rounded
                              : Icons.bluetooth_disabled_rounded,
                          size: 12,
                          color: ble.isConnected
                              ? AppColors.hydrated
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          ble.isConnected ? 'Bracelet On' : 'No Bracelet',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ble.isConnected
                                ? AppColors.hydrated
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── YOUR INFO CARD ───────────────────────────────────────────
              _SectionCard(
                title: 'Your Info',
                icon: Icons.person_rounded,
                child: profile == null
                    ? const Center(
                        child: Text('Loading profile...',
                          style: TextStyle(color: Colors.grey)))
                    : Row(
                        children: [
                          _InfoChip(
                            icon: Icons.person_rounded,
                            label: 'Gender',
                            value: profile.gender ?? '—',
                          ),
                          const SizedBox(width: 10),
                          _InfoChip(
                            icon: Icons.monitor_weight_rounded,
                            label: 'Weight',
                            value: profile.weight != null
                                ? '${profile.weight!.toStringAsFixed(0)} kg'
                                : '—',
                          ),
                          const SizedBox(width: 10),
                          _InfoChip(
                            icon: Icons.cake_rounded,
                            label: 'Age',
                            value: profile.age != null
                                ? '${profile.age} y'
                                : '—',
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 14),

              // ── SESSION INFO ─────────────────────────────────────────────
              if (hydration.currentSession != null)
                _SectionCard(
                  title: 'Session Info',
                  icon: Icons.tune_rounded,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _SessionInfoTile(
                              icon: Icons.directions_run_rounded,
                              label: 'Activity',
                              value: hydration.currentSession!.activityLevel,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SessionInfoTile(
                              icon: Icons.wb_sunny_rounded,
                              label: 'Weather',
                              value: hydration.currentSession!.weather,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryOf(context)
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.water_drop_rounded,
                              color: AppColors.primaryOf(context),
                              size: 20),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Water consumed today',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMutedOf(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${hydration.waterConsumedToday.toStringAsFixed(0)} ml',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Icon(Icons.lock_rounded, size: 14,
                              color: AppColors.textMutedOf(context)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              if (hydration.currentSession != null)
                const SizedBox(height: 14),

              // ── SENSOR CARD ──────────────────────────────────────────────
              _SectionCard(
                title: 'Sensor Data',
                icon: Icons.sensors_rounded,
                trailing: ble.isConnected
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.hydrated.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.hydrated.withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bluetooth_connected_rounded,
                              size: 12, color: AppColors.hydrated),
                            SizedBox(width: 4),
                            Text('Live BLE',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.hydrated,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GestureDetector(
                        onTap: () => setState(
                          () => _useManualSensors = !_useManualSensors),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.4)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.edit_rounded,
                                size: 12, color: AppColors.warning),
                              SizedBox(width: 4),
                              Text('Manual',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                child: ble.isConnected && ble.latestData != null
                    ? _LiveSensorDisplay(data: ble.latestData!)
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: _SensorField(
                                ctrl: _capCtrl,
                                label: 'Capacitance (pF)')),
                              const SizedBox(width: 12),
                              Expanded(child: _SensorField(
                                ctrl: _skinTempCtrl,
                                label: 'Skin Temp (°C)')),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: _SensorField(
                                ctrl: _condCtrl,
                                label: 'Conductance (µS)')),
                              const SizedBox(width: 12),
                              Expanded(child: _SensorField(
                                ctrl: _humCtrl,
                                label: 'Humidity (%)')),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _SensorField(
                            ctrl: _ambTempCtrl,
                            label: 'Ambient Temp (°C)'),
                        ],
                      ),
              ),

              const SizedBox(height: 20),

              // ── RUN BUTTON ───────────────────────────────────────────────
              AppButton(
                label: hydration.currentSession == null
                    ? 'Start & Run AI Analysis'
                    : ble.isConnected
                        ? 'Run AI Analysis (Auto)'
                        : 'Run AI Analysis',
                icon: Icons.auto_awesome_rounded,
                isLoading: hydration.isLoading,
                onPressed: _analyze,
              ),

              // ── RESULT ───────────────────────────────────────────────────
              if (_result != null) ...[
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _resultAnim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                    ).animate(_resultAnim),
                    child: _ResultCard(result: _result!),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context, '/home', (route) => false,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOf(context),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.home_rounded, size: 20),
                    label: const Text('Save & Go Home',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// BLE OPTIONS SHEET ✅ جديد
// ═══════════════════════════════════════════════════════════════════════════

class _BleOptionsSheet extends StatelessWidget {
  final VoidCallback onManual;
  final VoidCallback onConnectBle;
  final VoidCallback onDoLater;

  const _BleOptionsSheet({
    required this.onManual,
    required this.onConnectBle,
    required this.onDoLater,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24, 16, 24,
        MediaQuery.of(context).viewInsets.bottom.clamp(0.0, double.infinity) + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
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

          // Title
          Text('Bracelet Not Connected',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text('How would you like to proceed?',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 24),

          // Connect BLE
          _OptionTile(
            icon: Icons.bluetooth_rounded,
            iconColor: AppColors.hydrated,
            title: 'Connect Bracelet',
            subtitle: 'Connect your ESP32 bracelet for accurate readings',
            onTap: onConnectBle,
          ),
          const SizedBox(height: 12),

          // Manual
          _OptionTile(
            icon: Icons.edit_rounded,
            iconColor: AppColors.primaryOf(context),
            title: 'Enter Manually',
            subtitle: 'Type sensor values manually',
            onTap: onManual,
          ),
          const SizedBox(height: 12),

          // Do it Later
          _OptionTile(
            icon: Icons.access_time_rounded,
            iconColor: AppColors.textMutedOf(context),
            title: 'Do it Later',
            subtitle: 'Continue without skin analysis for now',
            onTap: onDoLater,
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderOf(context), width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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
            ),
            Icon(Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textMutedOf(context)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ACTIVITY BOTTOM SHEET
// ═══════════════════════════════════════════════════════════════════════════

class _ActivityBottomSheet extends StatefulWidget {
  final double pendingWaterMl;
  const _ActivityBottomSheet({this.pendingWaterMl = 0});

  @override
  State<_ActivityBottomSheet> createState() => _ActivityBottomSheetState();
}

class _ActivityBottomSheetState extends State<_ActivityBottomSheet> {
  String _selected = 'Moderate';
  bool _loading = false;

  final _activities = [
    {'label': 'Low',      'icon': Icons.self_improvement_rounded,
     'desc': 'Desk work, rest'},
    {'label': 'Moderate', 'icon': Icons.directions_walk_rounded,
     'desc': 'Walking, light exercise'},
    {'label': 'High',     'icon': Icons.fitness_center_rounded,
     'desc': 'Running, intense workout'},
  ];

  Future<void> _start() async {
    setState(() => _loading = true);
    final hydration = context.read<HydrationProvider>();
    final ble = context.read<BleProvider>();

    // ✅ If session already exists → skip startSession to preserve water log
    if (hydration.currentSession != null) {
      setState(() => _loading = false);
      if (mounted) Navigator.pop(context, true);
      return;
    }

    double? ambientTemp;
    double? ambientHum;
    if (ble.isConnected && ble.latestData != null) {
      ambientTemp = ble.latestData!.ambientTemp;
      ambientHum  = ble.latestData!.humidity;
    }

    final ok = await hydration.startSession(
      activityLevel: _selected,
      ambientTemperature: ambientTemp,
      ambientHumidity: ambientHum,
      pendingWaterMl: widget.pendingWaterMl,
    );

    setState(() => _loading = false);
    if (mounted) Navigator.pop(context, ok);
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24, 16, 24,
        MediaQuery.of(context).viewInsets.bottom.clamp(0.0, double.infinity) + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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

          Text('Choose Activity Level',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text('This helps calculate your daily water goal accurately',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 24),

          ..._activities.map((a) {
            final label = a['label'] as String;
            final icon  = a['icon'] as IconData;
            final desc  = a['desc'] as String;
            final sel   = label == _selected;

            return GestureDetector(
              onTap: () => setState(() => _selected = label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: sel
                      ? primary.withValues(alpha: 0.10)
                      : AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel ? primary : AppColors.borderOf(context),
                    width: sel ? 1.5 : 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: sel
                            ? primary.withValues(alpha: 0.15)
                            : AppColors.borderOf(context)
                                .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 22,
                        color: sel
                            ? primary
                            : AppColors.textMutedOf(context)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: sel
                                  ? primary
                                  : AppColors.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(desc,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sel)
                      Icon(Icons.check_circle_rounded,
                        color: primary, size: 22),
                  ],
                ),
              ),
            );
          }),

          if (widget.pendingWaterMl > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.hydrated.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.hydrated.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.water_drop_rounded,
                    size: 16, color: AppColors.hydrated),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.pendingWaterMl.toInt()} ml will be logged automatically',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.hydrated,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _start,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.play_arrow_rounded, size: 22),
              label: Text(
                _loading ? 'Starting...' : 'Start & Run Analysis',
                style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SESSION INFO TILE
// ═══════════════════════════════════════════════════════════════════════════

class _SessionInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SessionInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryOf(context).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryOf(context)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMutedOf(context))),
              Text(value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// INFO CHIP
// ═══════════════════════════════════════════════════════════════════════════

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryOf(context).withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.primaryOf(context).withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.primaryOf(context)),
            const SizedBox(height: 4),
            Text(value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            Text(label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMutedOf(context))),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SECTION CARD
// ═══════════════════════════════════════════════════════════════════════════

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderOf(context), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryOf(context)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16,
                  color: AppColors.primaryOf(context)),
              ),
              const SizedBox(width: 10),
              Text(title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.1,
                ),
              ),
              if (trailing != null) ...[const Spacer(), trailing!],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SENSOR FIELD
// ═══════════════════════════════════════════════════════════════════════════

class _SensorField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;

  const _SensorField({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(
        color: AppColors.textPrimaryOf(context), fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: AppColors.textMutedOf(context), fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.primaryOf(context), width: 1.5),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LIVE SENSOR DISPLAY
// ═══════════════════════════════════════════════════════════════════════════

class _LiveSensorDisplay extends StatelessWidget {
  final dynamic data;
  const _LiveSensorDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10, runSpacing: 10,
      children: [
        _SensorTile('Capacitance',
            '${data.capacitance.toStringAsFixed(1)} pF'),
        _SensorTile('Skin Temp',
            '${data.skinTemp.toStringAsFixed(1)} °C'),
        _SensorTile('Conductance',
            '${data.conductance.toStringAsFixed(2)} µS'),
        _SensorTile('Humidity',
            '${data.humidity.toStringAsFixed(0)} %'),
        _SensorTile('Ambient',
            '${data.ambientTemp.toStringAsFixed(1)} °C'),
      ],
    );
  }
}

class _SensorTile extends StatelessWidget {
  final String label;
  final String value;
  const _SensorTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryOf(context).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
            style: TextStyle(
              fontSize: 10,
              color: AppColors.textMutedOf(context))),
          const SizedBox(height: 2),
          Text(value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// RESULT CARD + RINGS + CONFIDENCE — نفس الكود السابق
// ═══════════════════════════════════════════════════════════════════════════

class _ResultCard extends StatelessWidget {
  final AnalysisResult result;
  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final mainColor = statusColor(result.finalStatus);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: mainColor.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: mainColor.withValues(alpha: 0.12),
            blurRadius: 20, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: mainColor.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mainColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon(result.finalStatus),
                    size: 26, color: mainColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Final Result',
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 11,
                          fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(result.finalStatus,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: mainColor,
                          letterSpacing: -0.3)),
                    ],
                  ),
                ),
                if (result.vibrate)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.dehydrated.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.dehydrated
                            .withValues(alpha: 0.4)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.vibration_rounded,
                          size: 13, color: AppColors.dehydrated),
                        SizedBox(width: 4),
                        Text('Alert',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dehydrated)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _HydrationRing(
                      label: 'Body',
                      status: result.bodyStatus,
                      percentage: result.bodyPercentage,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _HydrationRing(
                      label: 'Skin',
                      status: result.skinStatus,
                      percentage: result.skinPercentage,
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                _HydrationRing(
                  label: 'Final Hydration',
                  status: result.finalStatus,
                  percentage: result.finalPercentage,
                  size: 120, isLarge: true,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOf(context)
                        .withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primaryOf(context)
                          .withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.water_drop_rounded,
                          size: 20,
                          color: AppColors.primaryOf(context)),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Water Still Needed',
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 12)),
                          Text(
                            '${result.remainingWaterMl.toStringAsFixed(0)} ml',
                            style: TextStyle(
                              color: AppColors.primaryOf(context),
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                              letterSpacing: -0.3)),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Goal',
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 11)),
                          Text(
                            '${result.recommendedGoalMl.toStringAsFixed(0)} ml',
                            style: TextStyle(
                              color: AppColors.textPrimaryOf(context),
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderOf(context), width: 0.5)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_rounded,
                        size: 16, color: AppColors.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(result.advice,
                          style: TextStyle(
                            color: AppColors.textPrimaryOf(context),
                            fontSize: 13, height: 1.5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _ConfidenceBar(
                      label: 'Body AI',
                      confidence: result.bodyConfidence,
                      color: statusColor(result.bodyStatus),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _ConfidenceBar(
                      label: 'Skin AI',
                      confidence: result.skinConfidence,
                      color: statusColor(result.skinStatus),
                    )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HydrationRing extends StatelessWidget {
  final String label;
  final String status;
  final double percentage;
  final double size;
  final bool isLarge;

  const _HydrationRing({
    required this.label,
    required this.status,
    required this.percentage,
    this.size = 90,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final value = (percentage / 100).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: size, height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(width: size, height: size,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: isLarge ? 10 : 8,
                    color: color.withValues(alpha: 0.15),
                  ),
                ),
                SizedBox(width: size, height: size,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: isLarge ? 10 : 8,
                    color: color,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${percentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: isLarge ? 22 : 16,
                        fontWeight: FontWeight.w800,
                        color: color)),
                    if (isLarge)
                      Text(status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: color)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context))),
          if (!isLarge)
            Text(status,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _ConfidenceBar extends StatelessWidget {
  final String label;
  final double confidence;
  final Color color;

  const _ConfidenceBar({
    required this.label,
    required this.confidence,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMutedOf(context),
              fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (confidence / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 4),
          Text('${confidence.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color)),
        ],
      ),
    );
  }
}