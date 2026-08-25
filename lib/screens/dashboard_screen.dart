import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/crash_monitor.dart';
import '../services/driving_service.dart';
import '../services/firestore_service.dart';
import '../services/haversine.dart';
import '../services/sms_api_service.dart';
import '../services/sms_service.dart';
import '../services/ble_service.dart';
import '../services/esp32_ble_motion_source.dart';

import 'package:vibration/vibration.dart';
import 'package:audioplayers/audioplayers.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;
  final Color? borderColor;
  final List<BoxShadow>? shadow;
  
  const _Card({
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppTheme.surface,
        borderRadius: AppTheme.r16,
        border: Border.all(color: borderColor ?? AppTheme.border),
        boxShadow: shadow ?? AppTheme.cardShadow,
      ),
      padding: padding ?? const EdgeInsets.all(20),
      child: child,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool active;
  const _StatusBadge({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppTheme.successSoft : AppTheme.surfaceAlt,
        borderRadius: AppTheme.r8,
        border: Border.all(
            color: active ? AppTheme.successLight : AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? AppTheme.success : AppTheme.textMuted,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            active ? 'ACTIVE' : 'INACTIVE',
            style: AppTheme.caps(10,
                color: active ? AppTheme.success : AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppTheme.textMuted),
          const SizedBox(width: 10),
          Text(label, style: AppTheme.body(13)),
          const Spacer(),
          Text(value,
              style: AppTheme.label(13,
                  color: valueColor ?? AppTheme.textPrimary)),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color? color;
  final bool loading;

  const _PrimaryButton({
    required this.onPressed,
    required this.label,
    this.icon,
    this.color,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = enabled ? (color ?? AppTheme.primary) : AppTheme.surfaceAlt;
    final fg = enabled ? Colors.white : AppTheme.textMuted;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppTheme.r12,
          border: Border.all(
            color: enabled
                ? (color ?? AppTheme.primary).withOpacity(0.15)
                : AppTheme.border,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: (color ?? AppTheme.primary).withOpacity(0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            else ...[
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Text(label, style: AppTheme.label(15, color: fg)),
            ],
          ],
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color? color;

  const _OutlineButton({
    required this.onPressed,
    required this.label,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.textSecond;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: AppTheme.r12,
          border: Border.all(color: AppTheme.borderStrong),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: c),
              const SizedBox(width: 8),
            ],
            Text(label, style: AppTheme.label(14, color: c)),
          ],
        ),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  bool _serviceRunning = false;
  bool _drivingBusy = false;

  
  Esp32BleMotionSource? _motionSource;

  Timer? _countdownTimer;
  int _countdown = 10;
  bool _countdownShowing = false;

  CrashMonitor? _crashMonitor;
  double sensitivity = 0.5;

  StateSetter? _dialogSetState;

  final FlutterLocalNotificationsPlugin _notifs =
      FlutterLocalNotificationsPlugin();

  final SmsApiService _smsService = SmsApiService();
  final SmsService _deviceSmsService = SmsService();
  final BleService _bleService = BleService();

  StreamSubscription? _familyCrashSub;
  bool _notifiedActive = false;
  String? _subscribedFamilyId;

  bool _bleConnected = false;
  bool _bleBusy = false;
  String _bleStatus = "Not connected";

  int _serviceSyncToken = 0;
  String _datasetMode = "normal";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = AudioPlayer();
    _syncServiceStatus();
    _initLocalNotifsIfAndroid();
    _saveFcmToken();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final title = message.notification?.title ?? "Crash Alert";
      final body =
          message.notification?.body ?? "Emergency notification received.";
      final mapsLink = message.data['mapsLink'];
      final androidDetails = AndroidNotificationDetails(
        'crash_alerts', 'Crash Alerts',
        channelDescription: 'Notifications when a crash is detected',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        styleInformation: BigTextStyleInformation(body),
      );
      final details = NotificationDetails(android: androidDetails);
      await _notifs.show(2001, title, body, details, payload: mapsLink);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _familyCrashSub?.cancel();
    _crashMonitor?.stop();
    _bleService.stopScan();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncServiceStatus(delay: const Duration(milliseconds: 300));
    }
  }

  Future<void> _initLocalNotifsIfAndroid() async {
    if (kIsWeb || !Platform.isAndroid) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifs.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) async {
        final payload = response.payload;
        if (payload != null && payload.startsWith('http')) {
          final uri = Uri.parse(payload);
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
    );
  }

  Future<void> _saveFcmToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
    }
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'fcmToken': newToken}, SetOptions(merge: true));
    });
  }

  void _setServiceRunning(bool value) {
    if (!mounted) return;
    setState(() => _serviceRunning = value);
  }

  Future<void> _syncServiceStatus({Duration? delay}) async {
    final token = ++_serviceSyncToken;
    if (delay != null) await Future.delayed(delay);
    final running = await DrivingService.isRunning();
    if (!mounted) return;
    if (token != _serviceSyncToken) return;
    setState(() => _serviceRunning = running);
  }

  Future<void> _copyFamilyCode(String familyId) async {
    await Clipboard.setData(ClipboardData(text: familyId));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Family code copied")));
  }

  Future<void> _requestBlePermissions() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
  }

  Future<void> _connectToEsp32() async {
    if (_bleBusy) return;
    final messenger = ScaffoldMessenger.of(context);
    await _requestBlePermissions();
    await _ensureLocationPermission();
    if (!mounted) return;
    setState(() {
      _bleBusy = true;
      _bleStatus = "Scanning...";
    });
    try {
      await _bleService.startScan((device) async {
        if (!mounted) return;
        setState(
            () => _bleStatus = "Connecting to ${device.platformName}...");
        await _bleService.connect(device);
        if (!mounted) return;
        setState(() {
          _bleConnected = true;
          _bleStatus = "Connected to ${device.platformName}";
        });
        messenger.showSnackBar(
            SnackBar(content: Text("Connected to ${device.platformName}")));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bleConnected = false;
        _bleStatus = "BLE connection failed";
      });
      messenger
          .showSnackBar(SnackBar(content: Text("BLE connect failed: $e")));
    } finally {
      if (!mounted) return;
      setState(() => _bleBusy = false);
    }
  }

  Future<void> _calibrateSensor(String vehicleType) async {
    if (!_bleConnected) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
        const SnackBar(content: Text("Calibrating... Keep device still")));
    try {
      _motionSource ??= Esp32BleMotionSource(vehicleType: vehicleType);
      _motionSource!.setLabel(_datasetMode);
      await _motionSource!.calibrate();
      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text("Calibration complete")));
      await _syncServiceStatus();
    } catch (e) {
      if (!mounted) return;
      messenger
          .showSnackBar(SnackBar(content: Text("Calibration failed: $e")));
    }
  }

  Future<void> _clearCrashAlert(String familyId) async {
    final messenger = ScaffoldMessenger.of(context);
    await FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .update({
      'crashAlert': {
        'active': false,
        'driverName': null,
        'lat': null,
        'lng': null,
        'timestamp': FieldValue.serverTimestamp(),
      }
    });
    if (!mounted) return;
    messenger
        .showSnackBar(const SnackBar(content: Text("Crash alert cleared.")));
  }

  Future<void> _showCrashNotification({
    required String driverName,
    required String mapsLink,
    required String timeStr,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final bigText =
        "Driver: $driverName\nTime: $timeStr\nLocation:\n$mapsLink";
    final androidDetails = AndroidNotificationDetails(
      'crash_alerts', 'Crash Alerts',
      channelDescription: 'Notifications when a crash is detected',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      styleInformation: BigTextStyleInformation(bigText),
    );
    final details = NotificationDetails(android: androidDetails);
    await _notifs.show(1001, "🚨 CRASH ALERT",
        "$driverName may have been in an accident", details,
        payload: mapsLink);
  }

  void _subscribeToFamilyCrash(String familyId) {
    if (_subscribedFamilyId == familyId) return;
    _subscribedFamilyId = familyId;
    _familyCrashSub?.cancel();
    _notifiedActive = false;
    _familyCrashSub = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .snapshots()
        .listen((doc) async {
      final data = doc.data() ?? {};
      final crashAlert = data['crashAlert'];
      final active = (crashAlert is Map && crashAlert['active'] == true);
      final driverName =
          (crashAlert is Map && crashAlert['driverName'] != null)
              ? crashAlert['driverName'].toString()
              : "A driver";
      final lat = (crashAlert is Map) ? crashAlert['lat'] : null;
      final lng = (crashAlert is Map) ? crashAlert['lng'] : null;
      final mapsLink = (lat != null && lng != null)
          ? "https://maps.google.com/?q=$lat,$lng"
          : "Location unavailable";
      final timeStr =
          DateFormat("yyyy-MM-dd HH:mm:ss").format(DateTime.now());
      if (active && !_notifiedActive) {
        _notifiedActive = true;
        await _showCrashNotification(
            driverName: driverName, mapsLink: mapsLink, timeStr: timeStr);
      }
      if (!active) _notifiedActive = false;
    });
  }

  Future<void> _startDrivingMode({
    required String uid,
    required String familyId,
    required String name,
    required String vehicleType,
  }) async {
    if (_drivingBusy) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!mounted) return;
    setState(() => _drivingBusy = true);
    try {
      await _ensureLocationPermission();
      await _deviceSmsService.requestSmsPermission();
      await _crashMonitor?.stop();
      _crashMonitor = null;
      await DrivingService.start(
          uid: uid,
          familyId: familyId,
          name: name,
          vehicleType: vehicleType);
      _setServiceRunning(true);
      _motionSource ??= Esp32BleMotionSource(vehicleType: vehicleType);
      _motionSource!.setLabel(_datasetMode);

      //=========== crash monitor ============

      _crashMonitor = CrashMonitor(
        dataSource: _motionSource!,
        vehicleType: vehicleType,
        onCrashDetected: () => _handleCrashDetected(
            familyId: familyId, driverName: name, severity: 'light'),
      );

      
      _crashMonitor!.setSensitivity(sensitivity);


      await _crashMonitor!.start();
      await DrivingService.updateNotification(
          "Driving Mode Active", "Crash monitoring running...");
      await _syncServiceStatus(delay: const Duration(milliseconds: 600));
      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text("Driving Mode started.")));
    } catch (e) {
      await _crashMonitor?.stop();
      _crashMonitor = null;
      await DrivingService.stop();
      _setServiceRunning(false);
      await _syncServiceStatus(delay: const Duration(milliseconds: 400));
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text("Failed to start Driving Mode: $e")));
    } finally {
      if (!mounted) return;
      setState(() => _drivingBusy = false);
    }
  }

  Future<void> _stopDrivingMode() async {
    if (_drivingBusy) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!mounted) return;
    setState(() => _drivingBusy = true);
    try {
      _countdownTimer?.cancel();
      _countdownShowing = false;
      await _crashMonitor?.stop();
      _crashMonitor = null;
      await DrivingService.stop();
      _setServiceRunning(false);
      await _syncServiceStatus(delay: const Duration(milliseconds: 600));
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text("")));
    } catch (e) {
      await _syncServiceStatus(delay: const Duration(milliseconds: 400));
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text("Failed to stop Driving Mode: $e")));
    } finally {
      if (!mounted) return;
      setState(() => _drivingBusy = false);
    }
  }

  Future<void> _ensureLocationPermission() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
  }

  Timer? _flashTimer;
  bool _flash = false;
  late final AudioPlayer _player;

  Future<void> _startEmergencyEffects() async {
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource('alarm.mp3'));
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(pattern: [0, 800, 400, 800], repeat: 0);
    }
    _flashTimer?.cancel();
    _flashTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() => _flash = !_flash);
    });
  }

  Future<void> _stopEmergencyEffects() async {
    _flashTimer?.cancel();
    _flash = false;
    await _player.stop();
    Vibration.cancel();
    if (mounted) setState(() {});
  }

  void _handleCrashDetected({
    required String familyId,
    required String driverName,
    required String severity,
  }) {
    if (_countdownShowing || !mounted) return;
    _countdownShowing = true;
    _countdown = 10;
    _startEmergencyEffects();
    DrivingService.updateNotification(
        "Crash Detected", "Sending alert in $_countdown seconds...");

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (dialogContext) {
        _countdownTimer?.cancel();
        _countdownTimer =
            Timer.periodic(const Duration(seconds: 1), (timer) async {
          if (!mounted) {
            timer.cancel();
            return;
          }
          if (_countdown <= 0) {
            timer.cancel();
            await _stopEmergencyEffects();
            if (Navigator.of(dialogContext).canPop()) {
              Navigator.of(dialogContext).pop();
            }
            _countdownShowing = false;
            // ✅ Clear dialog setState reference when dialog closes
            _dialogSetState = null;
            await _sendAlert(familyId, driverName, severity);
            return;
          }
          // ✅ Update both parent state AND dialog state so the
          //    countdown number inside the dialog rerenders correctly.
          setState(() => _countdown--);
          _dialogSetState?.call(() {});
          await DrivingService.updateNotification(
              "Crash Detected", "Sending alert in $_countdown seconds...");
        });

        return StatefulBuilder(
          builder: (context, setDialogState) {
            // ✅ Store the dialog's setState so the timer can call it
            _dialogSetState = setDialogState;

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE8192C),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE8192C).withOpacity(0.45),
                      blurRadius: 40,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    children: [
                      // ── Subtle radial glow behind number ──
                      Positioned(
                        top: 80,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.07),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ── Title ────────────────────────
                            Text(
                              "Crash Detected",
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 32),
                            // ── Big countdown number in frosted circle ──
                            Container(
                              width: 160,
                              height: 160,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.15),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.35),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  "$_countdown",
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 88,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // ── "SECONDS REMAINING" label ──
                            Text(
                              "SECONDS REMAINING",
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withOpacity(0.70),
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 28),
                            // ── Sub-message ──────────────────
                            Text(
                              "Alert will be sent to your emergency contacts and nearest responders automatically.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withOpacity(0.82),
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 28),
                            // ── I'M SAFE button ──────────────
                            GestureDetector(
                              onTap: () async {
                                _countdownTimer?.cancel();
                                _countdownShowing = false;
                                // ✅ Clear dialog setState reference on manual cancel
                                _dialogSetState = null;
                                await _stopEmergencyEffects();
                                await DrivingService.updateNotification(
                                    "Driving Mode Active",
                                    "Crash monitoring running...");
                                if (Navigator.of(dialogContext).canPop()) {
                                  Navigator.of(dialogContext).pop();
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: AppTheme.success,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.20),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        color: Colors.white, size: 20),
                                    const SizedBox(width: 10),
                                    Text(
                                      "I'M SAFE — Cancel Alert",
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _sendViaApiThenFallback({
    required List<String> numbers,
    required String apiMessage,
    required String fallbackMessage,
    required String failureLabel,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _smsService.sendToMany(numbers: numbers, message: apiMessage);
    } catch (e) {
      debugPrint("$failureLabel API failed: $e");
      try {
        await _deviceSmsService.sendSmsToMany(
            numbers: numbers, message: fallbackMessage);
        if (!mounted) return;
        messenger.showSnackBar(SnackBar(
            content: Text(
                "$failureLabel API failed. Sent using phone SMS fallback.")));
      } catch (fallbackError) {
        debugPrint("$failureLabel fallback SMS failed: $fallbackError");
        if (!mounted) return;
        messenger.showSnackBar(SnackBar(
            content: Text(
                "$failureLabel failed. API + phone SMS fallback both failed.")));
      }
    }
  }

  Future<void> _sendAlert(
      String familyId, String driverName, String severity) async {
    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.high));
    } catch (_) {
      pos = null;
    }
    final lat = pos?.latitude;
    final lng = pos?.longitude;
    final coordsText = (lat != null && lng != null)
        ? "Lat: ${lat.toStringAsFixed(5)}, Lng: ${lng.toStringAsFixed(5)}"
        : "Location unavailable";
    final timeStr =
        DateFormat("yyyy-MM-dd HH:mm:ss").format(DateTime.now());

    await FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .update({
      'crashAlert': {
        'active': true,
        'driverName': driverName,
        'lat': lat,
        'lng': lng,
        'timestamp': FieldValue.serverTimestamp(),
      }
    });

    final fs = FirestoreService();
    final familyNumbers = await fs.getFamilyEmergencyNumbers(familyId);
    final familyApiMessage =
        "CRASH ALERT\nName: $driverName\n$coordsText\nTime: $timeStr";
    await _sendViaApiThenFallback(
        numbers: familyNumbers,
        apiMessage: familyApiMessage,
        fallbackMessage: familyApiMessage,
        failureLabel: "Family SMS");

    List<Map<String, dynamic>> nearestResponders = [];
    if (lat != null && lng != null) {
      final responders = await fs.getResponders();
      final police = responders
          .where((r) =>
              (r['type'] ?? '').toString().toLowerCase() == 'police')
          .toList();
      final hospitals = responders
          .where((r) =>
              (r['type'] ?? '').toString().toLowerCase() == 'hospital')
          .toList();

      Map<String, dynamic>? nearestPolice;
      Map<String, dynamic>? nearestHospital;

      if (police.isNotEmpty) {
        police.sort((a, b) {
          final aDist = Haversine.distanceKm(
              lat1: lat,
              lon1: lng,
              lat2: (a['lat'] as num).toDouble(),
              lon2: (a['lng'] as num).toDouble());
          final bDist = Haversine.distanceKm(
              lat1: lat,
              lon1: lng,
              lat2: (b['lat'] as num).toDouble(),
              lon2: (b['lng'] as num).toDouble());
          return aDist.compareTo(bDist);
        });
        nearestPolice = police.first;
      }
      if (hospitals.isNotEmpty) {
        hospitals.sort((a, b) {
          final aDist = Haversine.distanceKm(
              lat1: lat,
              lon1: lng,
              lat2: (a['lat'] as num).toDouble(),
              lon2: (a['lng'] as num).toDouble());
          final bDist = Haversine.distanceKm(
              lat1: lat,
              lon1: lng,
              lat2: (b['lat'] as num).toDouble(),
              lon2: (b['lng'] as num).toDouble());
          return aDist.compareTo(bDist);
        });
        nearestHospital = hospitals.first;
      }

      nearestResponders = [
        if (nearestPolice != null) nearestPolice,
        if (nearestHospital != null) nearestHospital,
      ];
    }

    if (nearestResponders.isNotEmpty) {
      final responderPhones =
          nearestResponders.map((r) => r['phone'].toString()).toList();
      final responderApiMessage =
          "EMERGENCY ALERT\nDriver: $driverName\n$coordsText\nTime: $timeStr";
      await _sendViaApiThenFallback(
          numbers: responderPhones,
          apiMessage: responderApiMessage,
          fallbackMessage: responderApiMessage,
          failureLabel: "Responder SMS");
    } else {
      debugPrint("No nearest responders found during crash alert.");
    }

    await DrivingService.updateNotification(
        "Driving Mode Active", "Crash monitoring running...");
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Alert sent.")));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body:
            Center(child: Text("Not logged in", style: AppTheme.body(16))),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: _buildAppBar(),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnap) {
          if (!userSnap.hasData) {
            return Center(
                child: CircularProgressIndicator(color: AppTheme.primary));
          }

          final userData =
              userSnap.data!.data() as Map<String, dynamic>? ?? {};
          final name = (userData['name'] ?? "No Name").toString();
          final emergency =
              (userData['emergencyNumber'] ?? "Not set").toString();
          final vehicleType =
              (userData['vehicleType'] ?? "not_selected").toString();
          final isDriver = userData['isDriver'] == true;
          final familyId = userData['familyId'];

          if (familyId != null) {
            _subscribeToFamilyCrash(familyId.toString());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileCard(
                  name: name,
                  emergency: emergency,
                  vehicleType: vehicleType,
                  isDriver: isDriver,
                  familyId: familyId?.toString(),
                ),
                if (isDriver) ...[
                  const SizedBox(height: 16),
                  _buildBleCard(vehicleType: vehicleType),
                ],
                if (isDriver && familyId != null) ...[
                  const SizedBox(height: 16),
                  _buildDriveControls(
                    uid: user.uid,
                    familyId: familyId.toString(),
                    name: name,
                    vehicleType: vehicleType,
                  ),
                ],
                const SizedBox(height: 28),
                _buildSectionHeader(
                    "Family Members", Icons.people_alt_outlined),
                const SizedBox(height: 12),
                if (familyId == null)
                  _buildEmptyState("You are not in a family yet.")
                else
                  _buildFamilySection(familyId.toString()),
              ],
            ),
          );
        },
      ),
    );
  }

PreferredSizeWidget _buildAppBar() {
  return AppBar(
    backgroundColor: AppTheme.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: AppTheme.border),
    ),
    title: Row(
      children: [
        // ✅ YOUR LOGO HERE
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: AppTheme.r8,
          ),
          child: ClipRRect(
            borderRadius: AppTheme.r8,
            child: Image.asset(
              'assets/CD.png',
              fit: BoxFit.cover,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Text("Crash Detection", style: AppTheme.display(17)),
      ],
    ),
    actions: [
      TextButton.icon(
        onPressed: () async {
          await _stopDrivingMode();
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
        },
        icon: Icon(Icons.logout_outlined,
            size: 16, color: AppTheme.textSecond),
        label: Text("Sign out",
            style: AppTheme.label(13, color: AppTheme.textSecond)),
      ),
      const SizedBox(width: 8),
    ],
  );
}

  Widget _buildProfileCard({
    required String name,
    required String emergency,
    required String vehicleType,
    required bool isDriver,
    required String? familyId,
  }) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primarySoft,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: AppTheme.display(20)
                      .copyWith(color: AppTheme.primary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTheme.display(17)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          isDriver
                              ? Icons.directions_car_outlined
                              : Icons.person_outline,
                          size: 13,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isDriver ? "Driver" : "Passenger",
                          style:
                              AppTheme.body(12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _StatusBadge(active: _serviceRunning),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: AppTheme.border, height: 1),
          const SizedBox(height: 12),
          _InfoRow(
              icon: Icons.phone_outlined,
              label: "Emergency",
              value: emergency),
          _InfoRow(
              icon: Icons.commute_outlined,
              label: "Vehicle",
              value: vehicleType),
          _InfoRow(
            icon: Icons.radar_outlined,
            label: "Monitor",
            value: _serviceRunning ? "Driving" : "Stopped",
            valueColor: _serviceRunning ? AppTheme.success : const Color.fromARGB(255, 127, 29, 29),
          ),
          if (familyId != null) ...[
            const SizedBox(height: 14),
            Divider(color: AppTheme.border, height: 1),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: AppTheme.surfaceAlt,
                borderRadius: AppTheme.r12,
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.group_outlined,
                      size: 15, color: AppTheme.textMuted),
                  const SizedBox(width: 8),
                  Text("Family Code", style: AppTheme.body(13)),
                  const Spacer(),
                  Text(
                    familyId,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _copyFamilyCode(familyId),
                    child: Icon(Icons.copy_outlined,
                        size: 16, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBleCard({required String vehicleType}) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _bleConnected
                      ? AppTheme.successSoft
                      : AppTheme.surfaceAlt,
                  borderRadius: AppTheme.r8,
                  border: Border.all(
                    color: _bleConnected
                        ? AppTheme.successLight
                        : AppTheme.border,
                  ),
                ),
                child: Icon(
                  _bleConnected
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_outlined,
                  size: 18,
                  color: _bleConnected
                      ? AppTheme.success
                      : AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("IoT Device", style: AppTheme.label(15)),
                    const SizedBox(height: 2),
                    Text(_bleStatus,
                        style:
                            AppTheme.body(12, color: AppTheme.textMuted)),
                  ],
                ),
              ),
              if (_bleConnected)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.successSoft,
                    borderRadius: AppTheme.r8,
                    border: Border.all(color: AppTheme.successLight),
                  ),
                  child: Text("Connected",
                      style: AppTheme.caps(10, color: AppTheme.success)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PrimaryButton(
                  onPressed: _bleBusy ? null : _connectToEsp32,
                  label: _bleBusy ? "Scanning..." : "Connect ESP32",
                  icon: Icons.bluetooth_searching,
                  loading: _bleBusy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PrimaryButton(
                  onPressed: _bleConnected
                      ? () => _calibrateSensor(vehicleType)
                      : null,
                  label: "Calibrate",
                  icon: Icons.tune,
                  color: const Color.fromARGB(255, 127, 29, 29),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDriveControls({
    required String uid,
    required String familyId,
    required String name,
    required String vehicleType,
  }) {
    return Column(
      children: [
        const SizedBox(height: 16),
        _buildSensitivityCard(),
        const SizedBox(height: 16),
        if (!_serviceRunning)
          _PrimaryButton(
            onPressed: _drivingBusy
                ? null
                : () async {
                    if (vehicleType != 'car' &&
                        vehicleType != 'motorcycle') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                "Set vehicle type (car/motorcycle) first.")),
                      );
                      return;
                    }
                    if (!_bleConnected) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Connect to ESP32 first.")),
                      );
                      return;
                    }
                    await _startDrivingMode(
                        uid: uid,
                        familyId: familyId,
                        name: name,
                        vehicleType: vehicleType);
                  },
            label: _drivingBusy ? "Starting..." : "Start Driving Mode",
            icon: Icons.play_arrow_rounded,
            color: AppTheme.success,
            loading: _drivingBusy && !_serviceRunning,
          )
        else
          _PrimaryButton(
            onPressed: _drivingBusy ? null : _stopDrivingMode,
            label: _drivingBusy ? "Stopping..." : "Stop Driving Mode",
            icon: Icons.stop_rounded,
            color: const Color.fromARGB(255, 127, 29, 29),
            loading: _drivingBusy && _serviceRunning,
          ),
        const SizedBox(height: 10),
        _OutlineButton(
          onPressed: () => _clearCrashAlert(familyId),
          label: "Clear Crash Alert",
          icon: Icons.cancel_outlined,
          color: const Color.fromARGB(255, 127, 29, 29),
        ),
      ],
    );
  }


  Widget _buildSensitivityCard() {
    String level;
    String description;
    IconData icon;
    Color color;

    if (sensitivity <= 0.3) {
      level = "LOW";
      description = "Fewer false alarms. Best for rough roads.";
      icon = Icons.shield_outlined;
      color = AppTheme.success;
    } else if (sensitivity <= 0.7) {
      level = "BALANCED";
      description = "Recommended for normal driving.";
      icon = Icons.tune_rounded;
      color = AppTheme.primary;
    } else {
      level = "HIGH";
      description = "More sensitive. Detects lighter impacts faster.";
      icon = Icons.warning_amber_rounded;
      color = AppTheme.danger;
    }

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: AppTheme.r12,
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Crash Sensitivity", style: AppTheme.label(15)),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: AppTheme.body(12, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: AppTheme.r8,
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Text(level, style: AppTheme.caps(10, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Safe", style: AppTheme.body(12, color: AppTheme.textMuted)),
              Text(
                "${(sensitivity * 100).round()}%",
                style: AppTheme.display(22).copyWith(color: color),
              ),
              Text(
                "Sensitive",
                style: AppTheme.body(12, color: AppTheme.textMuted),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              activeTrackColor: color,
              inactiveTrackColor: AppTheme.border,
              thumbColor: color,
              overlayColor: color.withOpacity(0.15),
            ),
            child: Slider(
              value: sensitivity,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              label: "${(sensitivity * 100).round()}%",
              onChanged: (value) {
                setState(() {
                  sensitivity = value;
                  _crashMonitor?.setSensitivity(value);
                });
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: AppTheme.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _serviceRunning
                      ? "Changes apply while Driving Mode is running."
                      : "This will apply when Driving Mode starts.",
                  style: AppTheme.body(11, color: AppTheme.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Text(title, style: AppTheme.label(16)),
        const Spacer(),
        Icon(icon, size: 18, color: AppTheme.textMuted),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return _Card(
      color: AppTheme.surfaceAlt,
      shadow: [],
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(message,
              style: AppTheme.body(14, color: AppTheme.textMuted)),
        ),
      ),
    );
  }

  Widget _buildFamilySection(String familyId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('families')
          .doc(familyId)
          .snapshots(),
      builder: (context, familySnap) {
        if (!familySnap.hasData) {
          return Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }
        final fam =
            familySnap.data!.data() as Map<String, dynamic>? ?? {};
        final crashAlert = fam['crashAlert'];
        final members = List<String>.from(fam['members'] ?? []);

        return Column(
          children: [
            if (crashAlert is Map && crashAlert['active'] == true)
              _buildCrashBanner(crashAlert),
            ...members.map((memberId) => _buildMemberCard(memberId)),
          ],
        );
      },
    );
  }

  Widget _buildCrashBanner(Map crashAlert) {
    final driverName =
        (crashAlert['driverName'] ?? 'A driver').toString();
    final lat = crashAlert['lat'];
    final lng = crashAlert['lng'];
    final hasLocation = lat != null && lng != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: AppTheme.r16,
        border: Border.all(color: AppTheme.dangerLight, width: 1.5),
        boxShadow: AppTheme.dangerShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.warning_amber_rounded,
                    color: AppTheme.danger, size: 18),
              ),
              const SizedBox(width: 10),
              Text("CRASH ALERT",
                  style: AppTheme.label(15, color: AppTheme.danger)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "$driverName may have been in an accident.",
            style: AppTheme.label(14,
                color: AppTheme.textPrimary, weight: FontWeight.w500),
          ),
          if (hasLocation) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                final uri =
                    Uri.parse("https://maps.google.com/?q=$lat,$lng");
                await launchUrl(uri,
                    mode: LaunchMode.externalApplication);
              },
              child: Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 14, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Text("Open location in Maps",
                      style: AppTheme.label(13,
                          color: AppTheme.primary,
                          weight: FontWeight.w500)),
                  const SizedBox(width: 4),
                  Icon(Icons.open_in_new_outlined,
                      size: 12, color: AppTheme.primary),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberCard(String memberId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(memberId)
          .get(),
      builder: (context, memberSnap) {
        if (!memberSnap.hasData) return const SizedBox();
        final m =
            memberSnap.data!.data() as Map<String, dynamic>? ?? {};
        final memberName = (m['name'] ?? "No Name").toString();
        final memberEmergency =
            (m['emergencyNumber'] ?? "Not set").toString();
        final memberVehicle = (m['vehicleType'] ?? "None").toString();
        final memberDriver = m['isDriver'] == true;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: AppTheme.r14,
            border: Border.all(color: AppTheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: memberDriver
                    ? AppTheme.primarySoft
                    : AppTheme.surfaceAlt,
                child: Icon(
                  memberDriver
                      ? Icons.directions_car_outlined
                      : Icons.person_outline,
                  size: 18,
                  color: memberDriver
                      ? AppTheme.primary
                      : AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(memberName, style: AppTheme.label(14)),
                    const SizedBox(height: 3),
                    Text(
                      "$memberEmergency · $memberVehicle",
                      style:
                          AppTheme.body(12, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: memberDriver
                      ? AppTheme.primarySoft
                      : AppTheme.surfaceAlt,
                  borderRadius: AppTheme.r8,
                  border: Border.all(
                    color: memberDriver
                        ? AppTheme.primaryLight
                        : AppTheme.border,
                  ),
                ),
                child: Text(
                  memberDriver ? "Driver" : "Passenger",
                  style: AppTheme.caps(10,
                      color: memberDriver
                          ? AppTheme.primary
                          : AppTheme.textMuted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}