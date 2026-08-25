import 'dart:async';
import 'dart:math';
import 'motion_data_source.dart';
import 'package:flutter/foundation.dart';

enum CrashSeverity { light, heavy }



class CrashMonitor {
  final MotionDataSource dataSource;
  final String vehicleType;
  final VoidCallback onCrashDetected;

  StreamSubscription? _motionSub;

  // ================= Sensitivity (Slider) =================
  double sensitivity = 0.1;

  void setSensitivity(double value) {
    sensitivity = value.clamp(0.0, 1.0);
  }

  // ================= Crash Score =================
  double computeCrashScore(
    double deltaAccel,
    double deltaGyro,
    double accelStd,
    double gyroStd,
  ) {
    return (deltaAccel * 2.0) +
        (deltaGyro * 1.5) +
        (accelStd * 1.0) +
        (gyroStd * 1.0);
  }

  // ================= Buffers =================
  final List<double> _accelBuffer = [];
  final List<double> _gyroBuffer = [];
  final int bufferSize = 10;

  // ================= Hit Tracking =================
  int _consecutiveHits = 0;
  DateTime _lastHitTime = DateTime.now();
  final int requiredHits = 3;

  CrashMonitor({
    required this.dataSource,
    required this.vehicleType,
    required this.onCrashDetected,
  });

  Future<void> start() async {
    _motionSub = dataSource.motionStream.listen(_process);
  }

  Future<void> stop() async {
    await _motionSub?.cancel();
  }

  // ================= MAIN PROCESS =================
  void _process(MotionSample data) {
    final accelMag = sqrt(
      data.ax * data.ax +
      data.ay * data.ay +
      data.az * data.az,
    );

    final gyroMag = sqrt(
      data.gx * data.gx +
      data.gy * data.gy +
      data.gz * data.gz,
    );

    _accelBuffer.add(accelMag);
    _gyroBuffer.add(gyroMag);

    if (_accelBuffer.length > bufferSize) _accelBuffer.removeAt(0);
    if (_gyroBuffer.length > bufferSize) _gyroBuffer.removeAt(0);

    if (_accelBuffer.length < bufferSize) return;

    final prevAccel = _accelBuffer[_accelBuffer.length - 2];
    final prevGyro = _gyroBuffer[_gyroBuffer.length - 2];

    final deltaAccel = (accelMag - prevAccel).abs();
    final deltaGyro = (gyroMag - prevGyro).abs();

    final accelStd = _std(_accelBuffer);
    final gyroStd = _std(_gyroBuffer);

    // ===== Decision Tree =====
    final decisionResult = vehicleType == 'motorcycle'
        ? _motorcycleDecisionWithSeverity(
            accelMag, gyroMag, deltaAccel, deltaGyro, accelStd, gyroStd)
        : _carDecisionWithSeverity(
            accelMag, gyroMag, deltaAccel, deltaGyro, accelStd, gyroStd);

    // ===== Score Layer =====
    final score = computeCrashScore(
      deltaAccel,
      deltaGyro,
      accelStd,
      gyroStd,
    );

    final threshold = 6.0 - (sensitivity * 4.0);

    final treeCrash = decisionResult != null;
    final scoreCrash = score > threshold;

    final isCrash = treeCrash && scoreCrash;
    final severity = decisionResult;

    // ===== Heavy Crash Override =====
    final finalCrash =
        (severity == CrashSeverity.heavy && treeCrash) ? true : isCrash;

    // ===== Hit Logic =====
    final now = DateTime.now();

    if (finalCrash) {
      if (now.difference(_lastHitTime).inMilliseconds > 50) {
        _consecutiveHits++;
        _lastHitTime = now;
      }
    } else {
      _consecutiveHits = 0;
    }

    // ===== Trigger =====
    if (_consecutiveHits >= requiredHits) {
      _consecutiveHits = 0;
      onCrashDetected();
    }
  }

  // ================= STANDARD DEVIATION =================
  double _std(List<double> values) {
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance = values
            .map((v) => pow(v - mean, 2))
            .reduce((a, b) => a + b) /
        values.length;
    return sqrt(variance);
  }

  // ================= CAR DECISION TREE =================
  CrashSeverity? _carDecisionWithSeverity(
    double accel,
    double gyro,
    double deltaAccel,
    double deltaGyro,
    double accelStd,
    double gyroStd,
  ) {
    final accelMagG = accel;
    final gyroMagDps = gyro;

    bool treeCrash = false;

    if (accelMagG <= 0.03) {
      if (accelStd <= 0.03) {
        if (gyroStd <= 0.19) {
          treeCrash = true;
        } else {
          if (gyroMagDps <= 2.58) {
            treeCrash = false;
          } else {
            treeCrash = true;
          }
        }
      } else {
        if (gyroStd <= 0.11) {
          treeCrash = false;
        } else {
          treeCrash = true;
        }
      }
    } else {
      if (gyroStd <= 0.15) {
        if (deltaAccel <= 0.5) {
          treeCrash = false;
        } else {
          treeCrash = true;
        }
      } else {
        treeCrash = true;
      }
    }

    if (!treeCrash) return null;

    if (deltaAccel > 3.0 || deltaGyro > 200) {
      return CrashSeverity.heavy;
    }

    return CrashSeverity.light;
  }

  // ================= MOTORCYCLE DECISION TREE =================
  CrashSeverity? _motorcycleDecisionWithSeverity(
    double accel,
    double gyro,
    double deltaAccel,
    double deltaGyro,
    double accelStd,
    double gyroStd,
  ) {
    bool treeCrash = false;

    if (deltaAccel > 1.2) {
      if (gyroStd > 0.3) {
        treeCrash = true;
      } else {
        if (deltaGyro > 100) {
          treeCrash = true;
        } else {
          treeCrash = false;
        }
      }
    } else {
      if (accelStd > 0.4) {
        treeCrash = true;
      } else {
        treeCrash = false;
      }
    }

    if (!treeCrash) return null;

    if (deltaAccel > 4.0 || deltaGyro > 300) {
      return CrashSeverity.heavy;
    }

    return CrashSeverity.light;
  }
}