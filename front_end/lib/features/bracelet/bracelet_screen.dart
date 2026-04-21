import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/ble_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../widgets/custom_button.dart';

class BraceletScreen extends StatefulWidget {
  const BraceletScreen({super.key});

  @override
  State<BraceletScreen> createState() => _BraceletScreenState();
}

class _BraceletScreenState extends State<BraceletScreen> {
  StreamSubscription? _scanSub;

  @override
  void dispose() {
    _scanSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ble = context.watch<BleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bracelet',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (ble.isConnected)
            TextButton.icon(
              onPressed: () => ble.disconnect(),
              icon: const Icon(Icons.bluetooth_disabled_rounded,
                  color: AppColors.dehydrated, size: 18),
              label: const Text('Disconnect',
                  style:
                      TextStyle(color: AppColors.dehydrated, fontSize: 12)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _ConnectionCard(ble: ble),
            const SizedBox(height: 20),
            if (ble.isConnected) ...[
              _LiveSensorCard(ble: ble),
              const SizedBox(height: 16),
              AppButton(
                label: 'Analyze Now',
                icon: Icons.auto_awesome_rounded,
                onPressed: () => _analyzeFromBle(context, ble),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Test Vibration',
                icon: Icons.vibration_rounded,
                color: AppColors.warning,
                onPressed: () => ble.sendVibrate(),
              ),
            ],
            if (!ble.isConnected) ...[
              const SizedBox(height: 8),
              if (ble.status == BleStatus.scanning ||
                  ble.scanResults.isNotEmpty)
                _ScanResultsList(ble: ble),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _analyzeFromBle(BuildContext context, BleProvider ble) async {
    if (ble.latestData == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No sensor data received yet.'),
        backgroundColor: AppColors.warning,
      ));
      return;
    }
    final d = ble.latestData!;
    final hydration = context.read<HydrationProvider>();
    final result = await hydration.analyzeFinal(
      electricalCapacitance: d.capacitance,
      skinTemperature: d.skinTemp,
      skinConductance: d.conductance,
      ambientHumidity: d.humidity,
      ambientTemperature: d.ambientTemp,
    );
    if (result != null && result.vibrate && ble.isConnected) {
      await ble.sendVibrate();
    }
    if (context.mounted) {
      final surfaceColor = AppColors.surfaceOf(context);
      showModalBottomSheet(
        context: context,
        backgroundColor: surfaceColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _QuickResultSheet(result: result),
      );
    }
  }
}

// ── SUBWIDGETS ─────────────────────────────────────────────────────────────────

class _ConnectionCard extends StatelessWidget {
  final BleProvider ble;
  const _ConnectionCard({required this.ble});

  @override
  Widget build(BuildContext context) {
    final isConnected = ble.isConnected;
    final isScanning = ble.status == BleStatus.scanning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isConnected
              ? [
                  const Color(0xFF003D1A),
                  AppColors.hydrated.withValues(alpha: 0.5)
                ]
              : [AppColors.cardOf(context), AppColors.surfaceOf(context)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isConnected
              ? AppColors.hydrated
              : AppColors.borderOf(context),
          width: isConnected ? 1.5 : 0.5,
        ),
      ),
      child: Column(
        children: [
          Icon(
            isConnected
                ? Icons.watch_rounded
                : Icons.bluetooth_searching_rounded,
            size: 52,
            color: isConnected
                ? AppColors.hydrated
                : AppColors.textMutedOf(context),
          ),
          const SizedBox(height: 12),
          Text(
            isConnected
                ? ble.deviceName ?? 'Bracelet Connected'
                : isScanning
                    ? 'Scanning for Bracelet…'
                    : 'Not Connected',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isConnected
                  ? AppColors.hydrated
                  : AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isConnected
                ? 'Receiving live sensor data'
                : 'Tap Scan to find your ESP32 bracelet',
            style: TextStyle(
                color: AppColors.textMutedOf(context), fontSize: 13),
          ),
          if (!isConnected) ...[
            const SizedBox(height: 20),
            AppButton(
              label: isScanning ? 'Scanning…' : 'Scan for Bracelet',
              icon: isScanning
                  ? Icons.stop_rounded
                  : Icons.bluetooth_searching_rounded,
              isLoading: isScanning,
              onPressed: isScanning
                  ? () => ble.stopScan()
                  : () => ble.startScan(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScanResultsList extends StatelessWidget {
  final BleProvider ble;
  const _ScanResultsList({required this.ble});

  @override
  Widget build(BuildContext context) {
    if (ble.scanResults.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Searching for devices…',
              style: TextStyle(color: AppColors.textMutedOf(context))),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Found Devices',
          style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimaryOf(context),
              fontSize: 15),
        ),
        const SizedBox(height: 12),
        ...ble.scanResults.map(
          (r) => ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppColors.borderOf(context)),
            ),
            tileColor: AppColors.cardOf(context),
            leading: const Icon(Icons.watch_rounded,
                color: AppColors.primary),
            title: Text(
              r.device.platformName.isNotEmpty
                  ? r.device.platformName
                  : 'Unknown Device',
              style: TextStyle(color: AppColors.textPrimaryOf(context)),
            ),
            subtitle: Text(
              r.device.remoteId.str,
              style: TextStyle(
                  color: AppColors.textMutedOf(context), fontSize: 11),
            ),
            trailing: ElevatedButton(
              onPressed: () => ble.connect(r.device),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: const Text('Connect'),
            ),
          ),
        ),
      ],
    );
  }
}

class _LiveSensorCard extends StatelessWidget {
  final BleProvider ble;
  const _LiveSensorCard({required this.ble});

  @override
  Widget build(BuildContext context) {
    final d = ble.latestData;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderOf(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sensors_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Live Sensor Readings',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimaryOf(context)),
              ),
              const Spacer(),
              if (d != null)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.hydrated,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (d == null)
            Center(
              child: Text(
                'Waiting for data from bracelet…',
                style: TextStyle(color: AppColors.textMutedOf(context)),
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _SensorTile(
                    'Capacitance',
                    '${d.capacitance.toStringAsFixed(1)} pF',
                    Icons.electric_bolt_rounded),
                _SensorTile(
                    'Skin Temp',
                    '${d.skinTemp.toStringAsFixed(1)} °C',
                    Icons.thermostat_rounded),
                _SensorTile(
                    'Conductance',
                    '${d.conductance.toStringAsFixed(2)} µS',
                    Icons.waterfall_chart_rounded),
                _SensorTile(
                    'Humidity',
                    '${d.humidity.toStringAsFixed(0)} %',
                    Icons.water_drop_rounded),
                _SensorTile(
                    'Ambient Temp',
                    '${d.ambientTemp.toStringAsFixed(1)} °C',
                    Icons.wb_sunny_rounded),
              ],
            ),
        ],
      ),
    );
  }
}

class _SensorTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _SensorTile(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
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
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimaryOf(context))),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickResultSheet extends StatelessWidget {
  final dynamic result;
  const _QuickResultSheet({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text('Analysis failed',
              style:
                  TextStyle(color: AppColors.textMutedOf(context))),
        ),
      );
    }
    final color = statusColor(result.finalStatus);
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderOf(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Icon(statusIcon(result.finalStatus), size: 48, color: color),
          const SizedBox(height: 12),
          Text(result.finalStatus,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color)),
          const SizedBox(height: 8),
          Text(result.advice,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textMutedOf(context), fontSize: 14)),
          const SizedBox(height: 20),
          Text(
            'Remaining: ${result.remainingWaterMl.toStringAsFixed(0)} ml',
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
