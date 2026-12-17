import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:my_app/utils/line_in_app.dart';

bool get lineInAppBrowser =>
    lineInAppUserAgent(_text('navigator', 'userAgent'));

void openLineExternalBrowser() {
  final href = _text('location', 'href');
  final agent = _text('navigator', 'userAgent');
  if (href.isEmpty) return;
  final target = externalBrowserTarget(Uri.parse(href), agent);
  final location = globalContext['location'];
  if (location == null || !location.isA<JSObject>()) return;
  (location as JSObject)['href'] = target.toString().toJS;
}

String _text(String objectName, String property) {
  final object = globalContext[objectName];
  if (object == null || !object.isA<JSObject>()) return '';
  final value = (object as JSObject)[property];
  if (value == null || !value.isA<JSString>()) return '';
  return (value as JSString).toDart;
}
