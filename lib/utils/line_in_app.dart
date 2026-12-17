/// LINE's in-app browser blocks Google's web sign-in. Password login stays
/// on the page; Google is offered only after the site is opened outside LINE.
bool lineInAppUserAgent(String userAgent) {
  final agent = userAgent.toLowerCase();
  return agent.contains('line/') || agent.contains('liff');
}

/// Android LINE accepts an intent URL. iOS LINE honors this query when the
/// page is opened from a LINE link; the login page also tells the user how to
/// leave the in-app browser if the query is ignored.
Uri externalBrowserTarget(Uri page, String userAgent) {
  final origin = Uri(
    scheme: page.scheme.isEmpty ? 'https' : page.scheme,
    host: page.host,
    port: page.hasPort ? page.port : null,
  );
  if (userAgent.toLowerCase().contains('android')) {
    final host = origin.hasPort ? '${origin.host}:${origin.port}' : origin.host;
    final fallback = Uri.encodeComponent(origin.toString());
    return Uri.parse(
      'intent://$host/#Intent;scheme=${origin.scheme};package=com.android.chrome;S.browser_fallback_url=$fallback;end',
    );
  }
  return origin.replace(queryParameters: const {'openExternalBrowser': '1'});
}
