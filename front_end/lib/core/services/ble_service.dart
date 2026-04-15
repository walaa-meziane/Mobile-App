import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// BLE sensor data packet from the ESP32 bracelet.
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
}

/// Manages the BLE connection to the ESP32 Smart Hydration Bracelet.
///
/// UUIDs below must match the firmware running on the ESP32.
/// Replace with your actual service/characteristic UUIDs.
class BleService {
  // ──────────────────────────────────────────────────────── UUIDs (to match ESP32 firmware)
  static const String serviceUuid      = '0000ffe0-0000-1000-8000-00805f9b34fb';
  static const String sensorCharUuid   = '0000ffe1-0000-1000-8000-00805f9b34fb';
  static const String vibrateCharUuid  = '0000ffe2-0000-1000-8000-00805f9b34fb';

  BluetoothDevice? _device;
  BluetoothCharacteristic? _sensorChar;
  BluetoothCharacteristic? _vibrateChar;
  StreamSubscription<List<int>>? _notifySub;

  final _dataController = StreamController<BracelatData>.broadcast();
  Stream<BracelatData> get sensorStream => _dataController.stream;

  bool get isConnected => _device?.isConnected ?? false;
  String? get deviceName => _device?.platformName;

  // ── SCAN ───────────────────────────────────────────────────────────────────

  /// Returns a stream of scan results for 5 seconds.
  Stream<List<ScanResult>> scan() {
    FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 5),
      withServices: [Guid(serviceUuid)],
    );
    return FlutterBluePlus.scanResults;
  }

  Future<void> stopScan() => FlutterBluePlus.stopScan();

  // ── CONNECT ────────────────────────────────────────────────────────────────

  Future<void> connect(BluetoothDevice device) async {
    _device = device;
    await device.connect(timeout: const Duration(seconds: 12));

    final services = await device.discoverServices();
    for (final svc in services) {
      if (svc.serviceUuid == Guid(serviceUuid)) {
        for (final char in svc.characteristics) {
          if (char.characteristicUuid == Guid(sensorCharUuid)) {
            _sensorChar = char;
          }
          if (char.characteristicUuid == Guid(vibrateCharUuid)) {
            _vibrateChar = char;
          }
        }
      }
    }

    if (_sensorChar != null && _sensorChar!.properties.notify) {
      await _sensorChar!.setNotifyValue(true);
      _notifySub = _sensorChar!.lastValueStream.listen(_handleSensorData);
    }
  }

  // ── DATA PARSING ───────────────────────────────────────────────────────────

  /// ESP32 sends 5 × 4-byte little-endian floats:
  /// [capacitance, skinTemp, skinConductance, humidity, ambientTemp]
  void _handleSensorData(List<int> bytes) {
    if (bytes.length < 20) return;
    final bd = ByteData.view(Uint8List.fromList(bytes).buffer);
    _dataController.add(BracelatData(
      capacitance:  bd.getFloat32(0,  Endian.little),
      skinTemp:     bd.getFloat32(4,  Endian.little),
      conductance:  bd.getFloat32(8,  Endian.little),
      humidity:     bd.getFloat32(12, Endian.little),
      ambientTemp:  bd.getFloat32(16, Endian.little),
    ));
  }

  // ── COMMANDS ───────────────────────────────────────────────────────────────

  /// Trigger vibration on the bracelet (dehydration alert).
  Future<void> sendVibrate() async {
    if (_vibrateChar != null) {
      await _vibrateChar!.write([0x01], withoutResponse: false);
    }
  }

  // ── DISCONNECT ─────────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    await _notifySub?.cancel();
    _notifySub = null;
    await _device?.disconnect();
    _device = null;
    _sensorChar = null;
    _vibrateChar = null;
  }

  void dispose() {
    _notifySub?.cancel();
    _dataController.close();
  }
}
