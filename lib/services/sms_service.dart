import 'package:telephony/telephony.dart';

class SmsService {
  final Telephony _telephony = Telephony.instance;

  Future<bool> requestSmsPermission() async {
    final bool? granted = await _telephony.requestPhoneAndSmsPermissions;
    return granted == true;
  }

  Future<void> sendSms({
    required String to,
    required String message,
  }) async {
    await _telephony.sendSms(to: to, message: message);
  }

  Future<void> sendSmsToMany({
    required List<String> numbers,
    required String message,
  }) async {
    for (final n in numbers) {
      final trimmed = n.trim();
      if (trimmed.isEmpty) continue;
      await sendSms(to: trimmed, message: message);
    }
  }
}
