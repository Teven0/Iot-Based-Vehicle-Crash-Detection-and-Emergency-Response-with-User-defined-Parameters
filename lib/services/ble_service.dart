import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleService {
  static final BleService _instance = BleService._internal();
  factory BleService() => _instance;
  BleService._internal();

  BluetoothDevice? device;
  BluetoothCharacteristic? characteristic;

  final String serviceUuid = "12345678-1234-1234-1234-1234567890ab";
  final String charUuid = "abcdefab-1234-1234-1234-abcdefabcdef";

  Stream<List<int>>? _stream;

  bool _isScanning = false;
  bool _isConnecting = false;
  StreamSubscription<List<ScanResult>>? _scanSub;

  Stream<List<int>>? get stream => _stream;

  Future<void> startScan(Function(BluetoothDevice) onFound) async {
    if (_isScanning || _isConnecting) return;

    _isScanning = true;
    await stopScan();

    _scanSub = FlutterBluePlus.scanResults.listen((results) async {
      for (final r in results) {
        final name = r.device.platformName;

        if (name == "SafetyESP32") {
          if (_isConnecting) return;

          _isConnecting = true;
          _isScanning = false;

          await stopScan();
          onFound(r.device);
          return;
        }
      }
    });

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 6),
      androidUsesFineLocation: true,
    );
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}

    await _scanSub?.cancel();
    _scanSub = null;
    _isScanning = false;
  }

  Future<void> connect(BluetoothDevice dev) async {
    device = dev;

    try {
      await device!.disconnect();
    } catch (_) {}

    await device!.connect(
      timeout: const Duration(seconds: 12),
      autoConnect: false,
    );

    final services = await device!.discoverServices();

    characteristic = null;
    _stream = null;

    for (final s in services) {
      if (s.uuid.toString().toLowerCase() == serviceUuid.toLowerCase()) {
        for (final c in s.characteristics) {
          if (c.uuid.toString().toLowerCase() == charUuid.toLowerCase()) {
            characteristic = c;
            await characteristic!.setNotifyValue(true);

            // IMPORTANT: make it broadcast so calibrate + monitoring
            // can both listen safely
            _stream = characteristic!.lastValueStream.asBroadcastStream();
            break;
          }
        }
      }
    }

    _isConnecting = false;

    if (characteristic == null || _stream == null) {
      throw Exception("ESP32 service/characteristic not found.");
    }
  }

  Future<void> disconnect() async {
    try {
      await characteristic?.setNotifyValue(false);
    } catch (_) {}

    try {
      await device?.disconnect();
    } catch (_) {}

    characteristic = null;
    device = null;
    _stream = null;
    _isConnecting = false;
    _isScanning = false;
  }

  Map<String, double> parseData(List<int> data) {
    try {
      final str = utf8.decode(data).trim();
      final parts = str.split(',');

      if (parts.length != 6) return {};

      return {
        'ax': double.tryParse(parts[0]) ?? 0,
        'ay': double.tryParse(parts[1]) ?? 0,
        'az': double.tryParse(parts[2]) ?? 0,
        'gx': double.tryParse(parts[3]) ?? 0,
        'gy': double.tryParse(parts[4]) ?? 0,
        'gz': double.tryParse(parts[5]) ?? 0,
      };
    } catch (_) {
      return {};
    }
  }
}
