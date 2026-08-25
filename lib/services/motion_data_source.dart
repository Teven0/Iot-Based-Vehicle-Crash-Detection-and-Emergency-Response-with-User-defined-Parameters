import 'dart:async';

class MotionSample {
  final double ax;
  final double ay;
  final double az;

  final double gx;
  final double gy;
  final double gz;

  MotionSample({
    required this.ax,
    required this.ay,
    required this.az,
    required this.gx,
    required this.gy,
    required this.gz,
  });
}

abstract class MotionDataSource {
  Stream<MotionSample> get motionStream;

  Future<void> start();

  Future<void> stop();
}