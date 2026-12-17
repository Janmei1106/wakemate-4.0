import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String remoteBaseUrl =
      'https://wakemate-api-4-0-qtgs.onrender.com';

  // 公開網站建置時打開。瀏覽器改打同一個 HTTPS 網址，再由網站轉送到 API。
  static const bool sameOrigin = bool.fromEnvironment(
    'WAKEMATE_API_SAME_ORIGIN',
  );

  static String get baseUrl {
    if (kIsWeb && (sameOrigin || usesSameOriginHost(Uri.base.host))) {
      return Uri.base.origin;
    }
    return remoteBaseUrl;
  }

  /// The public Worker host cannot call the API directly, because the
  /// backend allows only localhost browser origins. That host serves the
  /// API from the same origin and forwards it to Render.
  static bool usesSameOriginHost(String host) {
    final value = host.toLowerCase();
    return value == 'wakemate.wakemateok.workers.dev' ||
        value.endsWith('.workers.dev');
  }
}
