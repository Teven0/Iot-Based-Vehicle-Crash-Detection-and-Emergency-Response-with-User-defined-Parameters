import 'dart:async';
import 'motion_data_source.dart';
import 'ble_service.dart';
import 'dataset_logger.dart';

class Esp32BleMotionSource implements MotionDataSource {
  final BleService _bleService = BleService();

  final String vehicleType;
  late final DatasetLogger _logger;

  Esp32BleMotionSource({required this.vehicleType}) {
    _logger = DatasetLogger(
      sessionId: DateTime.now().millisecondsSinceEpoch.toString(),
    );
  }

  final StreamController<MotionSample> _controller =
      StreamController<MotionSample>.broadcast();

  StreamSubscription<List<int>>? _sub;

  // ================= BUFFER (FIX) =================
  String _buffer = "";

  // ================= CALIBRATION =================
  double _offsetAx = 0;
  double _offsetAy = 0;
  double _offsetAz = 0;

  bool _calibrated = false;
  bool _started = false;

  String _currentLabel = "normal";

  String get currentLabel => _currentLabel;

  void setLabelNormal() => _currentLabel = "normal";
  void setLabelCrash() => _currentLabel = "crash";
  void setLabel(String value) => _currentLabel = value;

  @override
  Stream<MotionSample> get motionStream => _controller.stream;

  // ================= START =================
  @override
  Future<void> start() async {
    if (_started) return;

    final stream = _bleService.stream;
    if (stream == null) {
      throw Exception("BLE stream is not available. Connect first.");
    }

    await _sub?.cancel();

    _sub = stream.listen((raw) {
      final chunk = String.fromCharCodes(raw);

      // 🔥 Append chunk to buffer
      _buffer += chunk;

      // 🔥 Process complete lines
      while (_buffer.contains('\n')) {
        final index = _buffer.indexOf('\n');

        final line = _buffer.substring(0, index).trim();
        _buffer = _buffer.substring(index + 1);

        _handleLine(line);
      }
    });

    _started = true;
  }

  // ================= HANDLE LINE =================
  void _handleLine(String line) {
    // DEBUG (optional)
    // print("LINE: $line");

    final parts = line.split(',');

    if (parts.length != 6) {
      print("INVALID LINE: $line");
      return;
    }

    try {
      final axRaw = double.parse(parts[0]);
      final ayRaw = double.parse(parts[1]);
      final azRaw = double.parse(parts[2]);
      final gxRaw = double.parse(parts[3]);
      final gyRaw = double.parse(parts[4]);
      final gzRaw = double.parse(parts[5]);

      final ax = axRaw - (_calibrated ? _offsetAx : 0);
      final ay = ayRaw - (_calibrated ? _offsetAy : 0);
      final az = azRaw - (_calibrated ? _offsetAz : 0);
      
        // convert to real units FIRST
        final axG = ax / 16384.0;
        final ayG = ay / 16384.0;
        final azG = az / 16384.0;

        final gxD = gxRaw / 131.0;
        final gyD = gyRaw / 131.0;
        final gzD = gzRaw / 131.0;

        final sample = MotionSample(
          ax: axG,
          ay: ayG,
          az: azG,
          gx: gxD,
          gy: gyD,
          gz: gzD,
        );

      _controller.add(sample);

      _logger.log(
        ax: sample.ax,
        ay: sample.ay,
        az: sample.az,
        gx: sample.gx,
        gy: sample.gy,
        gz: sample.gz,
        label: _currentLabel,
        vehicleType: vehicleType,
      );
    } catch (e) {
      print("PARSE ERROR: $line");
    }
  }

  // ================= STOP =================
  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _started = false;
    _buffer = "";
  }

  // ================= CALIBRATE =================
  Future<void> calibrate() async {
    final stream = _bleService.stream;
    if (stream == null) {
      throw Exception("BLE not connected");
    }

    int count = 0;
    double sumAx = 0, sumAy = 0, sumAz = 0;

    late StreamSubscription<List<int>> tempSub;

    String tempBuffer = "";

    tempSub = stream.listen((raw) {
      final chunk = String.fromCharCodes(raw);
      tempBuffer += chunk;

      while (tempBuffer.contains('\n')) {
        final index = tempBuffer.indexOf('\n');
        final line = tempBuffer.substring(0, index).trim();

        tempBuffer = tempBuffer.substring(index + 1);

        final parts = line.split(',');

        if (parts.length != 6) continue;

        try {
          sumAx += double.parse(parts[0]);
          sumAy += double.parse(parts[1]);
          sumAz += double.parse(parts[2]);
          count++;
        } catch (_) {}
      }
    });

    await Future.delayed(const Duration(seconds: 2));
    await tempSub.cancel();

    if (count == 0) {
      throw Exception("No sensor samples received during calibration.");
    }

    _offsetAx = sumAx / count;
    _offsetAy = sumAy / count;
    _offsetAz = sumAz / count;
    _calibrated = true;

    print("CALIBRATED: $_offsetAx, $_offsetAy, $_offsetAz");
  }

  void resetCalibration() {
    _offsetAx = 0;
    _offsetAy = 0;
    _offsetAz = 0;
    _calibrated = false;
  }

  bool get isCalibrated => _calibrated;
}