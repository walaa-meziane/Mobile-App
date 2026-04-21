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

    // اكتشاف الـ Services
    final services = await device.discoverServices();

    for (final service in services) {
      if (service.serviceUuid.toString().toLowerCase() ==
          serviceUuid.toLowerCase()) {
        for (final char in service.characteristics) {
          final uuid = char.characteristicUuid.toString().toLowerCase();

          if (uuid == sensorCharUuid.toLowerCase()) {
            _sensorChar = char;
            // تفعيل الـ Notifications لاستقبال البيانات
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
    // نرسل byte واحد = 1 لتشغيل الاهتزاز
    await _vibrateChar!.write([0x01], withoutResponse: false);
  }

  // ── PARSE DATA ───────────────────────────────────────────────────────────

  void _onRawData(List<int> raw) {
    // البيانات القادمة من ESP32 بصيغة CSV:
    // "capacitance,skinTemp,conductance,humidity,ambientTemp"
    try {
      final str = String.fromCharCodes(raw).trim();
      final parts = str.split(',');

      if (parts.length < 5) return;

      final data = BracelatData(
        capacitance:  double.parse(parts[0]),
        skinTemp:     double.parse(parts[1]),
        conductance:  double.parse(parts[2]),
        humidity:     double.parse(parts[3]),
        ambientTemp:  double.parse(parts[4]),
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