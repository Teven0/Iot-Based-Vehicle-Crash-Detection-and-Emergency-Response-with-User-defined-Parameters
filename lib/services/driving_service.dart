import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class DrivingService {
  // =========================
  // 🔍 CHECK STATUS
  // =========================
  static Future<bool> isRunning() async {
    return FlutterForegroundTask.isRunningService;
  }

  // =========================
  // 🚀 START (CLEAN START)
  // =========================
  static Future<void> start({
    required String uid,
    required String familyId,
    required String name,
    required String vehicleType,
  }) async {
    // 🔥 FORCE STOP FIRST (VERY IMPORTANT)
    await stop();

    // small delay to ensure service fully stops
    await Future.delayed(const Duration(milliseconds: 300));

    // save data
    await FlutterForegroundTask.saveData(key: 'uid', value: uid);
    await FlutterForegroundTask.saveData(key: 'familyId', value: familyId);
    await FlutterForegroundTask.saveData(key: 'name', value: name);
    await FlutterForegroundTask.saveData(key: 'vehicleType', value: vehicleType);

    // start fresh service
    await FlutterForegroundTask.startService(
      notificationTitle: 'Driving Mode Active',
      notificationText: 'Crash monitoring running...',
      callback: startCallback,
    );

    // wait a bit to stabilize
    await Future.delayed(const Duration(milliseconds: 300));
  }

  // =========================
  // 🛑 STOP (SAFE STOP)
  // =========================
  static Future<void> stop() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();

      // allow system to fully stop
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  // =========================
  // 🔄 UPDATE NOTIFICATION
  // =========================
  static Future<void> updateNotification(String title, String text) async {
    if (!await FlutterForegroundTask.isRunningService) return;

    await FlutterForegroundTask.updateService(
      notificationTitle: title,
      notificationText: text,
    );
  }
}

// =========================
// 🔧 CALLBACK ENTRY
// =========================
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(DrivingTaskHandler());
}

// =========================
// 🔄 TASK HANDLER
// =========================
class DrivingTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {
    // keep-alive (your crash monitor runs in UI isolate)
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp("/");
  }
}