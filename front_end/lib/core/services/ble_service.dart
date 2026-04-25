import 'dart:async';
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

  // ── SCAN ────────────────────────────────────────────────────────────────

  Stream<List<ScanResult>> scan() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
    return FlutterBluePlus.scanResults;
  }

  Future<void> stopScan() => FlutterBluePlus.stopScan();

  // ── CONNECT ──────────────────────────────────────────────────────────────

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

  // ── DISCONNECT ───────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    await _notifySub?.cancel();
    _notifySub = null;
    _sensorChar = null;
    _vibrateChar = null;
    await _device?.disconnect();
    _device = null;
  }

  // ── VIBRATE ──────────────────────────────────────────────────────────────

  Future<void> sendVibrate() async {
    if (_vibrateChar == null) return;
    await _vibrateChar!.write([0x01], withoutResponse: false);
  }

  // ── PARSE DATA ───────────────────────────────────────────────────────────
  // ✅ ESP32 يرسل:
  // "Body Temp :36.5,Air Temp :25.0,Air Humidity :55.0,skin conductance :0.80,Electrical Capacitance :45.00"

  void _onRawData(List<int> raw) {
    try {
      final str = String.fromCharCodes(raw).trim();

      // ✅ استخرج القيم بعد الـ ':'
      final parts = str.split(',');
      if (parts.length < 5) return;

      double? parseValue(String part) {
        final colonIndex = part.indexOf(':');
        if (colonIndex == -1) return null;
        return double.tryParse(part.substring(colonIndex + 1).trim());
      }

      final skinTemp    = parseValue(parts[0]); // Body Temp
      final ambientTemp = parseValue(parts[1]); // Air Temp
      final humidity    = parseValue(parts[2]); // Air Humidity
      final conductance = parseValue(parts[3]); // Skin Conductance
      final capacitance = parseValue(parts[4]); // Electrical Capacitance

      if (skinTemp == null || ambientTemp == null ||
          humidity == null || conductance == null || capacitance == null) {
        return;
      }

      final data = BracelatData(
        capacitance:  capacitance,
        skinTemp:     skinTemp,
        conductance:  conductance,
        humidity:     humidity,
        ambientTemp:  ambientTemp,
      );

      _dataController.add(data);
    } catch (_) {
      // نتجاهل أي بيانات تالفة
    }
  }

  // ── DISPOSE ──────────────────────────────────────────────────────────────

  void dispose() {
    _notifySub?.cancel();
    _dataController.close();
  }
}