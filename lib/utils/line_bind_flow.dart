/// Same-tab LINE Login. Browsers block a new tab opened after the authorize
/// request, so the web app navigates the current page instead.
const lineBindWindowName = '_self';
const lineBindQuery = 'line_bind';

bool isLineAuthorizeUrl(Uri url) {
  return url.scheme == 'https' &&
      url.host == 'access.line.me' &&
      url.path == '/oauth2/v2.1/authorize';
}

String? lineBindResult(Uri uri) {
  final value = uri.queryParameters[lineBindQuery]?.trim();
  if (value == null || value.isEmpty) return null;
  return value;
}

Uri withoutLineBindResult(Uri uri) {
  if (!uri.queryParameters.containsKey(lineBindQuery)) return uri;
  final params = Map<String, String>.from(uri.queryParameters)
    ..remove(lineBindQuery);
  return uri.replace(queryParameters: params.isEmpty ? null : params);
}
