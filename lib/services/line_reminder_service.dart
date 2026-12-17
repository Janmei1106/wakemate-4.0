import 'dart:convert';

import 'package:my_app/api/api_config.dart';
import 'package:my_app/api/authenticated_http.dart' as http;

class LineReminderStatus {
  const LineReminderStatus({
    required this.linked,
    required this.enabled,
    required this.loginConfigured,
  });

  final bool linked;
  final bool enabled;
  final bool loginConfigured;
}

class LineReminderService {
  Future<LineReminderStatus> status() async {
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/line/status'));
    if (response.statusCode != 200) {
      throw StateError('line_status_failed');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return LineReminderStatus(
      linked: body['linked'] == true,
      enabled: body['enabled'] == true,
      loginConfigured: body['login_configured'] == true,
    );
  }

  Future<Uri> startBind(String languageCode) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/line/bind/start'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'language_code': languageCode}),
    );
    if (response.statusCode != 200) {
      throw StateError('line_bind_failed');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return Uri.parse(body['authorize_url'] as String);
  }

  Future<void> setEnabled(bool enabled) async {
    final path = enabled ? '/line/enable' : '/line/disable';
    final response = await http.post(Uri.parse('${ApiConfig.baseUrl}$path'));
    if (response.statusCode != 200) {
      throw StateError('line_update_failed');
    }
  }

  Future<void> unlink() async {
    final response = await http.post(Uri.parse('${ApiConfig.baseUrl}/line/unlink'));
    if (response.statusCode != 200) {
      throw StateError('line_unlink_failed');
    }
  }

  Future<void> updateLanguage(String languageCode) async {
    await http.post(
      Uri.parse('${ApiConfig.baseUrl}/line/language'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'language_code': languageCode}),
    );
  }
}
