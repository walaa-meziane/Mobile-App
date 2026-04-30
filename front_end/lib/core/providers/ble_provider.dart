import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../services/ble_service.dart';

enum BleStatus { idle, scanning, connected, disconnected, error }

class BleProvider extends ChangeNotifier {
  final BleService _ble = BleService();

  BleStatus _status = BleStatus.idle;
  List<ScanResult> _scanResults = [];
  BracelatData? _latestData;
  String? _error;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BracelatData>? _dataSub;

  BleStatus get status => _status;
  List<ScanResult> get scanResults => _scanResults;
  BracelatData? get latestData => _latestData;
  String? get error => _error;
  bool get isConnected => _ble.isConnected;
  String? get deviceName => _ble.deviceName;

  // ── SCAN ──────────────────────────────────────────────────

  void startScan() {
    _status = BleStatus.scanning;
    _scanResults = [];
    _error = null;
    notifyListeners();

    _scanSub?.cancel();
    _scanSub = _ble.scan().listen(
      (results) {
        _scanResults = results;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        _status = BleStatus.error;
        notifyListeners();
      },
      onDone: () {
        if (_status == BleStatus.scanning) {
          _status = BleStatus.disconnected;
          notifyListeners();
        }
      },
    );
  }

  Future<void> stopScan() async {
    await _scanSub?.cancel();
    await _ble.stopScan();
    if (_status == BleStatus.scanning) {
      _status = BleStatus.disconnected;
      notifyListeners();
    }
  }

  // ── CONNECT ───────────────────────────────────────────────

  Future<void> connect(BluetoothDevice device) async {
    await stopScan();
    _error = null;
    notifyListeners();
    try {
      await _ble.connect(device);
      _status = BleStatus.connected;

      _dataSub?.cancel();
      _dataSub = _ble.sensorStream.listen((data) {
        _latestData = data;
        notifyListeners();
      });
      notifyListeners();
    } catch (e) {
      _error = 'Connection failed: $e';
      _status = BleStatus.error;
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    await _dataSub?.cancel();
    await _ble.disconnect();
    _latestData = null;
    _status = BleStatus.disconnected;
    notifyListeners();
  }

  // ── LED ON ✅ ─────────────────────────────────────────────

  Future<void> sendLedOn() => _ble.sendLedOn();

  @override
  void dispose() {
    _scanSub?.cancel();
    _dataSub?.cancel();
    _ble.dispose();
    super.dispose();
  }
}