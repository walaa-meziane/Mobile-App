import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../models/hydration_models.dart';
import '../../widgets/custom_button.dart';

class HydrationScreen extends StatefulWidget {
  const HydrationScreen({super.key});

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
  }

  @override
  void dispose() {
    _capCtrl.dispose();
    _skinTempCtrl.dispose();
    _condCtrl.dispose();
    _humCtrl.dispose();
    _ambTempCtrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final hydration = context.read<HydrationProvider>();
    final ble = context.read<BleProvider>();

    // تحقق من وجود session نشطة
    if (hydration.currentSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please start a session first!'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    double cap, skinTemp, cond, hum, ambTemp;

    if (!_useManualSensors && ble.latestData != null) {
      final d = ble.latestData!;
      cap      = d.capacitance;
      skinTemp = d.skinTemp;
      cond     = d.conductance;
      hum      = d.humidity;
      ambTemp  = d.ambientTemp;
    } else {
      cap      = double.tryParse(_capCtrl.text)      ?? 45;
      skinTemp = double.tryParse(_skinTempCtrl.text) ?? 32.5;
      cond     = double.tryParse(_condCtrl.text)     ?? 0.8;
      hum      = double.tryParse(_humCtrl.text)      ?? 55;
      ambTemp  = double.tryParse(_ambTempCtrl.text)  ?? 25;
    }

    // ✅ نرسل Skin data فقط - Body data من session تلقائياً
    final result = await hydration.analyzeFinal(
      electricalCapacitance: cap,
      skinTemperature:       skinTemp,
      skinConductance:       cond,
      ambientHumidity:       hum,
      ambientTemperature:    ambTemp,
    );

    if (result != null) {
      setState(() => _result = result);
      _resultCtrl
        ..reset()
        ..forward();
    }

    if (result?.vibrate == true && ble.isConnected) {
      await ble.sendVibrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble       = context.watch<BleProvider>();
    final profile   = auth.profile;

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── HEADER ──────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'AI Analysis',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: hydration.currentSession == null
                          ? AppColors.dehydrated.withValues(alpha: 0.10)
                          : AppColors.hydrated.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hydration.currentSession == null
                            ? AppColors.dehydrated
                            : AppColors.hydrated,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: hydration.currentSession == null
                              ? AppColors.dehydrated
                              : AppColors.hydrated,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hydration.currentSession == null
                              ? 'No Session'
                              : 'Active',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: hydration.currentSession == null
                                ? AppColors.dehydrated
                                : AppColors.hydrated,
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
                        child: Text(
                          'Loading profile...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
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

              // ── SESSION INFO CARD ────────────────────────────────────────
              _SectionCard(
                title: 'Session Info',
                icon: Icons.tune_rounded,
                child: hydration.currentSession == null
                    ? _NoSessionWidget()
                    : Column(
                        children: [
                          // Activity & Weather (read-only من session)
                          Row(
                            children: [
                              Expanded(
                                child: _SessionInfoTile(
                                  icon: Icons.directions_run_rounded,
                                  label: 'Activity',
                                  value: hydration
                                      .currentSession!.activityLevel,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SessionInfoTile(
                                  icon: Icons.wb_sunny_rounded,
                                  label: 'Weather',
                                  value:
                                      hydration.currentSession!.weather,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Water consumed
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
                                Icon(
                                  Icons.water_drop_rounded,
                                  color: AppColors.primaryOf(context),
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Water consumed today',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMutedOf(
                                            context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${hydration.waterConsumedToday.toStringAsFixed(0)} ml',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            AppColors.primaryOf(context),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.lock_rounded,
                                  size: 14,
                                  color: AppColors.textMutedOf(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 14),

              // ── SENSOR CARD ──────────────────────────────────────────────
              _SectionCard(
                title: 'Sensor Data',
                icon: Icons.sensors_rounded,
                trailing: ble.isConnected
                    ? GestureDetector(
                        onTap: () => setState(
                          () => _useManualSensors = !_useManualSensors,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (!_useManualSensors
                                    ? AppColors.hydrated
                                    : AppColors.primaryOf(context))
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: !_useManualSensors
                                  ? AppColors.hydrated
                                  : AppColors.borderOf(context),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                !_useManualSensors
                                    ? Icons.bluetooth_connected_rounded
                                    : Icons.bluetooth_rounded,
                                size: 12,
                                color: !_useManualSensors
                                    ? AppColors.hydrated
                                    : AppColors.primaryOf(context),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                !_useManualSensors ? 'Live BLE' : 'Use BLE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: !_useManualSensors
                                      ? AppColors.hydrated
                                      : AppColors.primaryOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bluetooth_disabled_rounded,
                              size: 12,
                              color: AppColors.warning,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Manual',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                child: !_useManualSensors && ble.latestData != null
                    ? _LiveSensorDisplay(data: ble.latestData!)
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _SensorField(
                                  ctrl: _capCtrl,
                                  label: 'Capacitance (pF)',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SensorField(
                                  ctrl: _skinTempCtrl,
                                  label: 'Skin Temp (°C)',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _SensorField(
                                  ctrl: _condCtrl,
                                  label: 'Conductance (µS)',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SensorField(
                                  ctrl: _humCtrl,
                                  label: 'Humidity (%)',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _SensorField(
                            ctrl: _ambTempCtrl,
                            label: 'Ambient Temp (°C)',
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 20),

              // ── ANALYZE BUTTON ───────────────────────────────────────────
              AppButton(
                label: 'Run AI Analysis',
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
// NO SESSION WIDGET
// ═══════════════════════════════════════════════════════════════════════════

class _NoSessionWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No active session',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Go to Home and start a session first.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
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
          color: AppColors.primaryOf(context).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryOf(context)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMutedOf(context),
                ),
              ),
              Text(
                value,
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
            color: AppColors.primaryOf(context).withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.primaryOf(context)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMutedOf(context),
              ),
            ),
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
          color: AppColors.borderOf(context),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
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
                  color: AppColors.primaryOf(context).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: AppColors.primaryOf(context),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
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
        color: AppColors.textPrimaryOf(context),
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: AppColors.textMutedOf(context),
          fontSize: 11,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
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
            color: AppColors.primaryOf(context),
            width: 1.5,
          ),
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
      spacing: 10,
      runSpacing: 10,
      children: [
        _SensorTile('Capacitance', '${data.capacitance.toStringAsFixed(1)} pF'),
        _SensorTile('Skin Temp', '${data.skinTemp.toStringAsFixed(1)} °C'),
        _SensorTile('Conductance', '${data.conductance.toStringAsFixed(2)} µS'),
        _SensorTile('Humidity', '${data.humidity.toStringAsFixed(0)} %'),
        _SensorTile('Ambient', '${data.ambientTemp.toStringAsFixed(1)} °C'),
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
          color: AppColors.primaryOf(context).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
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
// RESULT CARD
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
          color: mainColor.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: mainColor.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [

          // ── Header ──────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: mainColor.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mainColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    statusIcon(result.finalStatus),
                    size: 26,
                    color: mainColor,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Final Result',
                        style: TextStyle(
                          color: AppColors.textMutedOf(context),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        result.finalStatus,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: mainColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (result.vibrate)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dehydrated.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.dehydrated.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.vibration_rounded,
                          size: 13,
                          color: AppColors.dehydrated,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Alert',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dehydrated,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ── Body ────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [

                // ── Progress Rings: Body + Skin ──
                Row(
                  children: [
                    Expanded(
                      child: _HydrationRing(
                        label: 'Body',
                        status: result.bodyStatus,
                        percentage: result.bodyPercentage,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HydrationRing(
                        label: 'Skin',
                        status: result.skinStatus,
                        percentage: result.skinPercentage,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // ── Final Ring (كبير) ──
                _HydrationRing(
                  label: 'Final Hydration',
                  status: result.finalStatus,
                  percentage: result.finalPercentage,
                  size: 120,
                  isLarge: true,
                ),

                const SizedBox(height: 16),

                // ── Water Needed ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOf(context).withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primaryOf(context).withValues(alpha: 0.2),
                    ),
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
                        child: Icon(
                          Icons.water_drop_rounded,
                          size: 20,
                          color: AppColors.primaryOf(context),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Water Still Needed',
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${result.remainingWaterMl.toStringAsFixed(0)} ml',
                            style: TextStyle(
                              color: AppColors.primaryOf(context),
                              fontWeight: FontWeight.w800,
                              fontSize: 22,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Goal',
                            style: TextStyle(
                              color: AppColors.textMutedOf(context),
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            '${result.recommendedGoalMl.toStringAsFixed(0)} ml',
                            style: TextStyle(
                              color: AppColors.textPrimaryOf(context),
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── Advice ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.borderOf(context),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lightbulb_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          result.advice,
                          style: TextStyle(
                            color: AppColors.textPrimaryOf(context),
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── AI Confidence scores ──
                Row(
                  children: [
                    Expanded(
                      child: _ConfidenceBar(
                        label: 'Body AI',
                        confidence: result.bodyConfidence,
                        color: statusColor(result.bodyStatus),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ConfidenceBar(
                        label: 'Skin AI',
                        confidence: result.skinConfidence,
                        color: statusColor(result.skinStatus),
                      ),
                    ),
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

// ═══════════════════════════════════════════════════════════════════════════
// HYDRATION RING (Progress Ring)
// ═══════════════════════════════════════════════════════════════════════════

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
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background ring
                SizedBox(
                  width: size,
                  height: size,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: isLarge ? 10 : 8,
                    color: color.withValues(alpha: 0.15),
                  ),
                ),
                // Progress ring
                SizedBox(
                  width: size,
                  height: size,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: isLarge ? 10 : 8,
                    color: color,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                // Text inside ring
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${percentage.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: isLarge ? 22 : 16,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    if (isLarge)
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          if (!isLarge)
            Text(
              status,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CONFIDENCE BAR (AI Confidence only)
// ═══════════════════════════════════════════════════════════════════════════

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
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMutedOf(context),
              fontWeight: FontWeight.w500,
            ),
          ),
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
          Text(
            '${confidence.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}