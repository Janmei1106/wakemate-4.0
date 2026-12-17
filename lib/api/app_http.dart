import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

void applyWebTunnelHeaders(Map<String, String> headers) {
  if (kIsWeb && Uri.base.host.contains('ngrok')) {
    headers['ngrok-skip-browser-warning'] = '1';
  }
}

http.Client appHttpClient() => _TunnelClient(http.Client());

class _TunnelClient extends http.BaseClient {
  _TunnelClient(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    applyWebTunnelHeaders(request.headers);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
