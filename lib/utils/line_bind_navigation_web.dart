import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:my_app/utils/line_bind_flow.dart';

void redirectSameTab(String url) {
  final location = globalContext['location'];
  if (location == null || !location.isA<JSObject>()) {
    throw StateError('line_redirect_failed');
  }
  final target = location as JSObject;
  final assign = target['assign'];
  if (assign != null && assign.isA<JSFunction>()) {
    (assign as JSFunction).callAsFunction(target, url.toJS);
    return;
  }
  target['href'] = url.toJS;
}

void clearLineBindQuery() {
  final location = globalContext['location'];
  final history = globalContext['history'];
  if (location == null ||
      !location.isA<JSObject>() ||
      history == null ||
      !history.isA<JSObject>()) {
    return;
  }
  final href = (location as JSObject)['href'];
  if (href == null || !href.isA<JSString>()) return;
  final cleaned = withoutLineBindResult(Uri.parse((href as JSString).toDart));
  final replace = (history as JSObject)['replaceState'];
  if (replace == null || !replace.isA<JSFunction>()) return;
  (replace as JSFunction).callAsFunction(
    history as JSObject,
    null,
    ''.toJS,
    cleaned.toString().toJS,
  );
}
