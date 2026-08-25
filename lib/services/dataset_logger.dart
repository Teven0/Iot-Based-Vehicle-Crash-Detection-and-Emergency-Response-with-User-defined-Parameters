import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class DatasetLogger {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Group one recording session together
  final String sessionId;

  // Minimum time between logs
  final int logIntervalMs;

  DateTime _lastLogTime = DateTime.fromMillisecondsSinceEpoch(0);

  DatasetLogger({
    required this.sessionId,
    this.logIntervalMs = 100, // 10 logs/sec
  });

  Future<void> log({
    required double ax,
    required double ay,
    required double az,
    required double gx,
    required double gy,
    required double gz,
    required String label,       // "normal" or "crash"
    required String vehicleType, // "motorcycle" or "car"
  }) async {
    final now = DateTime.now();

    // Prevent too many writes
    if (now.difference(_lastLogTime).inMilliseconds < logIntervalMs) {
      return;
    }
    _lastLogTime = now;

    final accelMag = sqrt(ax * ax + ay * ay + az * az);
    final gyroMag = sqrt(gx * gx + gy * gy + gz * gz);

    try {
      await _db.collection("dataset").add({
        // raw / converted sensor values from your app
        "ax": ax,
        "ay": ay,
        "az": az,
        "gx": gx,
        "gy": gy,
        "gz": gz,

        // derived ML features
        "accel_mag": accelMag,
        "gyro_mag": gyroMag,

        // labels
        "label": label,
        "vehicleType": vehicleType,

        // metadata
        "sessionId": sessionId,
        "timestamp": FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Dataset logging error: $e");
    }
  }
}