import 'dart:convert';

import 'package:my_app/api/api_config.dart';
import 'package:my_app/api/authenticated_http.dart' as http;
import 'package:my_app/utils/line_bind_flow.dart';

class LineBindException implements Exception {
  const LineBindException(this.code);
  final String code;
}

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
    if (response.statusCode == 401) {
      throw const LineBindException('session_expired');
    }
    if (response.statusCode == 503) {
      throw const LineBindException('line_not_configured');
    }
    if (response.statusCode != 200) {
      throw const LineBindException('line_bind_failed');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final raw = body['authorize_url'];
    if (raw is! String) throw const LineBindException('line_redirect_failed');
    final url = Uri.parse(raw);
    if (!isLineAuthorizeUrl(url)) {
      throw const LineBindException('line_redirect_failed');
    }
    return url;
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
