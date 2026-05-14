import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BracelatData {
  final double capacitance;
  final double skinTemp;
  final double conductance;
  final double humidity;
  final double ambientTemp;

  const BracelatData({
    required this.capacitance,
    required this.skinTemp,
    required this.conductance,
    required this.humidity,
    required this.ambientTemp,
  });

  String get weather {
    if (ambientTemp < 15) return 'Cold';
    if (ambientTemp > 30) return 'Hot';
    return 'Normal';
  }
}

class BleService {
  static const String serviceUuid     = 'c46bb7f3-5714-4626-8059-f108cf205ebb';
  static const String sensorCharUuid  = '37d5c3b7-f32d-4192-bc70-5da51525710b';
  static const String vibrateCharUuid = 'f12f8996-f25b-42ed-948e-23dc1ea9dc63';

  BluetoothDevice? _device;
  BluetoothCharacteristic? _sensorChar;
  BluetoothCharacteristic? _vibrateChar;
  StreamSubscription<List<int>>? _notifySub;

  final _dataController = StreamController<BracelatData>.broadcast();
  Stream<BracelatData> get sensorStream => _dataController.stream;

  bool get isConnected => _device?.isConnected ?? false;
  String? get deviceName => _device?.platformName;

  // ── SCAN ──────────────────────────────────────────────────

  Stream<List<ScanResult>> scan() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
    return FlutterBluePlus.scanResults;
  }

  Future<void> stopScan() => FlutterBluePlus.stopScan();

  // ── CONNECT ───────────────────────────────────────────────

  Future<void> connect(BluetoothDevice device) async {
    _device = device;
    await device.connect(autoConnect: false);

    final services = await device.discoverServices();

    for (final service in services) {
      if (service.serviceUuid.toString().toLowerCase() ==
          serviceUuid.toLowerCase()) {
        for (final char in service.characteristics) {
          final uuid = char.characteristicUuid.toString().toLowerCase();

          if (uuid == sensorCharUuid.toLowerCase()) {
            _sensorChar = char;
            await char.setNotifyValue(true);
            _notifySub = char.onValueReceived.listen(_onRawData);
          }

          if (uuid == vibrateCharUuid.toLowerCase()) {
            _vibrateChar = char;
          }
        }
      }
    }
  }

  // ── DISCONNECT ────────────────────────────────────────────

  Future<void> disconnect() async {
    await _notifySub?.cancel();
    _notifySub = null;
    _sensorChar = null;
    _vibrateChar = null;
    await _device?.disconnect();
    _device = null;
  }

  // ── LED ON ✅ ─────────────────────────────────────────────

  Future<void> sendLedOn() async {
    if (_vibrateChar == null) return;
    final command = utf8.encode("VIBRATE");
    await _vibrateChar!.write(command, withoutResponse: false);
  }

  // ── PARSE DATA ────────────────────────────────────────────

  void _onRawData(List<int> raw) {
    try {
      final str = String.fromCharCodes(raw).trim();
      final parts = str.split(',');
      if (parts.length < 5) return;

      // Parse key:value format — works for both old and new ESP32 format
      final Map<String, double> values = {};
      for (final part in parts) {
        final colonIndex = part.indexOf(':');
        if (colonIndex == -1) continue;
        final key = part.substring(0, colonIndex).trim().toLowerCase();
        final val = double.tryParse(part.substring(colonIndex + 1).trim());
        if (val != null) values[key] = val;
      }

      // New ESP32 format keys
      final skinTemp    = values['bodytemp'];
      final ambientTemp = values['airtemp'];
      final humidity    = values['humidity'];
      final conductance = values['gsr'];
      final capacitance = values['capac'];

      if (skinTemp == null || ambientTemp == null ||
          humidity == null || conductance == null ||
          capacitance == null) return;

      _dataController.add(BracelatData(
        capacitance:  capacitance,
        skinTemp:     skinTemp,
        conductance:  conductance,
        humidity:     humidity,
        ambientTemp:  ambientTemp,
      ));
    } catch (_) {}
  }

  // ── DISPOSE ───────────────────────────────────────────────

  void dispose() {
    _notifySub?.cancel();
    _dataController.close();
  }
}