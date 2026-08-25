import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'motion_data_source.dart';

class PhoneMotionSource implements MotionDataSource {
  final _controller = StreamController<MotionSample>.broadcast();

  StreamSubscription? _accelSub;
  StreamSubscription? _gyroSub;

  double ax = 0;
  double ay = 0;
  double az = 0;

  double gx = 0;
  double gy = 0;
  double gz = 0;

  @override
  Stream<MotionSample> get motionStream => _controller.stream;

  @override
  Future<void> start() async {
    _accelSub = accelerometerEventStream().listen((event) {
      ax = event.x;
      ay = event.y;
      az = event.z;

      _emitSample();
    });

    _gyroSub = gyroscopeEventStream().listen((event) {
      gx = event.x;
      gy = event.y;
      gz = event.z;

      _emitSample();
    });
  }

  void _emitSample() {
    _controller.add(
      MotionSample(
        ax: ax,
        ay: ay,
        az: az,
        gx: gx,
        gy: gy,
        gz: gz,
      ),
    );
  }

  @override
  Future<void> stop() async {
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
  }
}