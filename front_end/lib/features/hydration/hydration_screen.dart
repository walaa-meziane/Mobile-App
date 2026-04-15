import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../models/hydration_models.dart';
import '../../widgets/custom_button.dart';

class HydrationScreen extends StatefulWidget {
  const HydrationScreen({super.key});

  @override
  State<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends State<HydrationScreen> {
  // Form values
  String _activity = 'Moderate';
  String _weather = 'Normal';
  final _waterCtrl = TextEditingController(text: '1500');

  // Sensor values (from BLE or manual)
  bool _useManualSensors = true;
  final _capCtrl      = TextEditingController(text: '45.0');
  final _skinTempCtrl = TextEditingController(text: '32.5');
  final _condCtrl     = TextEditingController(text: '0.8');
  final _humCtrl      = TextEditingController(text: '55.0');
  final _ambTempCtrl  = TextEditingController(text: '25.0');

  AnalysisResult? _result;

  @override
  void dispose() {
    _waterCtrl.dispose();
    _capCtrl.dispose();
    _skinTempCtrl.dispose();
    _condCtrl.dispose();
    _humCtrl.dispose();
    _ambTempCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final hydration = context.read<HydrationProvider>();
    final ble = context.read<BleProvider>();

    double cap, skinTemp, cond, hum, ambTemp;

    if (!_useManualSensors && ble.latestData != null) {
      final d = ble.latestData!;
      cap = d.capacitance;
      skinTemp = d.skinTemp;
      cond = d.conductance;
      hum = d.humidity;
      ambTemp = d.ambientTemp;
    } else {
      cap      = double.tryParse(_capCtrl.text)      ?? 45;
      skinTemp = double.tryParse(_skinTempCtrl.text) ?? 32.5;
      cond     = double.tryParse(_condCtrl.text)     ?? 0.8;
      hum      = double.tryParse(_humCtrl.text)      ?? 55;
      ambTemp  = double.tryParse(_ambTempCtrl.text)  ?? 25;
    }

    final water = double.tryParse(_waterCtrl.text) ?? 1500;
    final now = DateTime.now();
    final timeOfDay = now.hour + now.minute / 60.0;

    final result = await hydration.analyzeFinal(
      physicalActivity: _activity,
      waterConsumedToday: water,
      weather: _weather,
      electricalCapacitance: cap,
      skinTemperature: skinTemp,
      skinConductance: cond,
      ambientHumidity: hum,
      ambientTemperature: ambTemp,
      timeOfDay: timeOfDay,
    );

    setState(() => _result = result);

    // Trigger bracelet vibration if dehydrated
    if (result?.vibrate == true && ble.isConnected) {
      await ble.sendVibrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hydration = context.watch<HydrationProvider>();
    final ble = context.watch<BleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analysis',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (hydration.currentSession == null)
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final ok = await hydration.startSession(_activity);
                if (ok && mounted) {
                  messenger.showSnackBar(const SnackBar(
                    content: Text('Session started ✅'),
                    backgroundColor: AppColors.hydrated,
                  ));
                }
              },
              icon: const Icon(Icons.play_arrow_rounded,
                  color: AppColors.hydrated, size: 18),
              label: const Text('Start Session',
                  style: TextStyle(color: AppColors.hydrated, fontSize: 12)),
            )
          else
            TextButton.icon(
              onPressed: () async {
                await hydration.endSession();
              },
              icon: const Icon(Icons.stop_rounded,
                  color: AppColors.dehydrated, size: 18),
              label: const Text('End Session',
                  style: TextStyle(color: AppColors.dehydrated, fontSize: 12)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── BODY INPUTS ──────────────────────────────────────────────────
            _SectionCard(
              title: 'Body Parameters',
              icon: Icons.person_rounded,
              child: Column(
                children: [
                  _ChoiceRow(
                    label: 'Activity Level',
                    choices: const ['Low', 'Moderate', 'High'],
                    selected: _activity,
                    onChanged: (v) => setState(() => _activity = v),
                  ),
                  const SizedBox(height: 16),
                  _ChoiceRow(
                    label: 'Weather',
                    choices: const ['Cold', 'Normal', 'Hot'],
                    selected: _weather,
                    onChanged: (v) => setState(() => _weather = v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _waterCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Water consumed today (ml)',
                      prefixIcon: Icon(Icons.water_drop_rounded,
                          color: AppColors.primary),
                      suffixText: 'ml',
                      suffixStyle: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── SENSOR INPUTS ────────────────────────────────────────────────
            _SectionCard(
              title: 'Skin Sensor Data',
              icon: Icons.sensors_rounded,
              trailing: ble.isConnected
                  ? GestureDetector(
                      onTap: () =>
                          setState(() => _useManualSensors = !_useManualSensors),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (!_useManualSensors
                                  ? AppColors.hydrated
                                  : AppColors.surface)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: !_useManualSensors
                                ? AppColors.hydrated
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          !_useManualSensors
                              ? '⚡ Live BLE'
                              : 'Use BLE',
                          style: TextStyle(
                            fontSize: 11,
                            color: !_useManualSensors
                                ? AppColors.hydrated
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    )
                  : null,
              child: !_useManualSensors && ble.latestData != null
                  ? _LiveSensorDisplay(data: ble.latestData!)
                  : Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: _SensorField(
                                    ctrl: _capCtrl,
                                    label: 'Capacitance (pF)')),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _SensorField(
                                    ctrl: _skinTempCtrl,
                                    label: 'Skin Temp (°C)')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                                child: _SensorField(
                                    ctrl: _condCtrl,
                                    label: 'Conductance (µS)')),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _SensorField(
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

            // ── ANALYZE BUTTON ───────────────────────────────────────────────
            AppButton(
              label: 'Run AI Analysis',
              icon: Icons.auto_awesome_rounded,
              isLoading: hydration.isLoading,
              onPressed: _analyze,
            ),

            // ── RESULT ───────────────────────────────────────────────────────
            if (_result != null) ...[
              const SizedBox(height: 24),
              _ResultCard(result: _result!),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── SUBWIDGETS ─────────────────────────────────────────────────────────────────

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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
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

class _ChoiceRow extends StatelessWidget {
  final String label;
  final List<String> choices;
  final String selected;
  final ValueChanged<String> onChanged;

  const _ChoiceRow({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 8),
        Row(
          children: choices.map((c) {
            final sel = c == selected;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(c),
                child: Container(
                  margin:
                      EdgeInsets.only(right: c != choices.last ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: sel
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          sel ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Text(
                    c,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: sel
                          ? Colors.white
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SensorField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  const _SensorField({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(fontSize: 12),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}

class _LiveSensorDisplay extends StatelessWidget {
  final dynamic data;
  const _LiveSensorDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _Tile('Capacitance', '${data.capacitance.toStringAsFixed(1)} pF'),
        _Tile('Skin Temp', '${data.skinTemp.toStringAsFixed(1)} °C'),
        _Tile('Conductance', '${data.conductance.toStringAsFixed(2)} µS'),
        _Tile('Humidity', '${data.humidity.toStringAsFixed(0)} %'),
        _Tile('Ambient', '${data.ambientTemp.toStringAsFixed(1)} °C'),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  const _Tile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final AnalysisResult result;
  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final mainColor = statusColor(result.finalStatus);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: mainColor.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: mainColor.withValues(alpha: 0.12),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Icon(statusIcon(result.finalStatus),
                    size: 32, color: mainColor),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Final Fusion Result',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    Text(
                      result.finalStatus,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: mainColor,
                      ),
                    ),
                  ],
                ),
                if (result.vibrate) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.dehydrated.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.vibration_rounded,
                            size: 14, color: AppColors.dehydrated),
                        SizedBox(width: 4),
                        Text('Alert',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.dehydrated)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ResultTile(
                        label: 'Body Model',
                        status: result.bodyStatus,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ResultTile(
                        label: 'Skin Model',
                        status: result.skinStatus,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Remaining',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 12)),
                        Text(
                          '${result.remainingWaterMl.toStringAsFixed(0)} ml',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Advice',
                              style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12)),
                          Text(
                            result.advice,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13),
                          ),
                        ],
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

class _ResultTile extends StatelessWidget {
  final String label;
  final String status;
  const _ResultTile({required this.label, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 11)),
          const SizedBox(height: 4),
          Text(status,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
        ],
      ),
    );
  }
}
