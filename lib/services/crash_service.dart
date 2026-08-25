import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class CrashService {
  StreamSubscription? _accelerometerSubscription;
  StreamSubscription? _gyroscopeSubscription;

  final double accelThreshold = 30.0; // Adjust sensitivity
  final double gyroThreshold = 15.0;  // Adjust sensitivity

  bool _alertTriggered = false;

  // Callback to call when a crash is detected
  final VoidCallback onCrashDetected;

  CrashService({required this.onCrashDetected});

  // =============================
  // START MONITORING
  // =============================
  void startMonitoring() {
    // Accelerometer (non-deprecated)
    _accelerometerSubscription =
        accelerometerEventStream().listen((event) {
      double totalAcceleration = sqrt(
        event.x * event.x +
            event.y * event.y +
            event.z * event.z,
      );

      if (totalAcceleration > accelThreshold && !_alertTriggered) {
        _triggerAlert();
      }
    });

    // Gyroscope (non-deprecated)
    _gyroscopeSubscription =
        gyroscopeEventStream().listen((event) {
      double rotation = sqrt(
        event.x * event.x +
            event.y * event.y +
            event.z * event.z,
      );

      if (rotation > gyroThreshold && !_alertTriggered) {
        _triggerAlert();
      }
    });
  }

  // =============================
  // STOP MONITORING
  // =============================
  void stopMonitoring() {
    _accelerometerSubscription?.cancel();
    _gyroscopeSubscription?.cancel();
  }

  // =============================
  // INTERNAL: Handle Crash Trigger
  // =============================
  void _triggerAlert() {
    _alertTriggered = true;

    // Call dashboard to show countdown dialog
    onCrashDetected();

    // Reset after 10 seconds to prevent spam
    Future.delayed(const Duration(seconds: 10), () {
      _alertTriggered = false;
    });
  }
}