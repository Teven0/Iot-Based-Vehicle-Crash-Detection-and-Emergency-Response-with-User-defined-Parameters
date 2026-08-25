import 'dart:convert';
import 'package:http/http.dart' as http;

class SmsApiService {
  static const String _endpoint =
      'https://api.sms-gate.app:443/3rdparty/v1/messages';

  // Rotate the credentials from your screenshot first, then paste the NEW ones here.
  final String username = 'RJEAQZ';
  final String password = 'pslvcbdz2bee_p';
  final String deviceId = 'SAOx3BScShymwxhiMce_s';

  String _basicAuth() {
    final raw = '$username:$password';
    return 'Basic ${base64Encode(utf8.encode(raw))}';
  }

  String normalizeNumber(String input) {
    String n = input.trim().replaceAll(' ', '').replaceAll('-', '');

    if (n.startsWith('09') && n.length == 11) {
      return '+63${n.substring(1)}';
    }
    if (n.startsWith('639') && n.length == 12) {
      return '+$n';
    }
    if (n.startsWith('+639') && n.length == 13) {
      return n;
    }

    return n;
  }

  Future<void> sendSms({
    required String number,
    required String message,
  }) async {
    final normalized = normalizeNumber(number);

    final body = {
      'textMessage': {
        'text': message,
      },
      'deviceId': deviceId,
      'phoneNumbers': [normalized],
      'simNumber': 1,
      'priority': 100,
    };

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Authorization': _basicAuth(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    print('===== SMS GATE REQUEST =====');
    print(jsonEncode(body));
    print('===== SMS GATE RESPONSE =====');
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('SMSGate API error (${response.statusCode}): ${response.body}');
    }
  }

  Future<void> sendToMany({
    required List<String> numbers,
    required String message,
  }) async {
    final cleaned = numbers
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (cleaned.isEmpty) return;

    final normalized = cleaned.map(normalizeNumber).toList();

    final body = {
      'textMessage': {
        'text': message,
      },
      'deviceId': deviceId,
      'phoneNumbers': normalized,
      'simNumber': 1,
      'priority': 100,
    };

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Authorization': _basicAuth(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    print('===== SMS GATE REQUEST =====');
    print(jsonEncode(body));
    print('===== SMS GATE RESPONSE =====');
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('SMSGate API error (${response.statusCode}): ${response.body}');
    }
  }
}