import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;
import 'package:my_app/services/auth_service.dart';

/// Official Google button required by the browser sign-in SDK.
class WebGoogleSignInButton extends StatefulWidget {
  const WebGoogleSignInButton({
    super.key,
    required this.clientId,
    required this.onCredential,
    this.onError,
    this.linking = false,
    this.enabled = true,
  });

  final String clientId;
  final Future<void> Function(String idToken) onCredential;
  final void Function(AuthException error)? onError;
  final bool linking;
  final bool enabled;

  @override
  State<WebGoogleSignInButton> createState() => _WebGoogleSignInButtonState();
}

class _WebGoogleSignInButtonState extends State<WebGoogleSignInButton> {
  static Future<void>? _initializing;
  static String? _clientId;

  StreamSubscription<GoogleSignInAuthenticationEvent>? _subscription;
  Future<void>? _ready;
  bool _handling = false;
  bool _suppressErrors = false;

  @override
  void initState() {
    super.initState();
    _subscription = GoogleSignIn.instance.authenticationEvents.listen(
      _onEvent,
      onError: _onStreamError,
    );
    _ready = _start(widget.clientId);
  }

  @override
  void didUpdateWidget(WebGoogleSignInButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clientId != widget.clientId) {
      setState(() => _ready = _start(widget.clientId));
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _start(String clientId) {
    return _ensureClient(clientId).catchError((Object error) {
      final failure = _failure(error);
      if (failure != null) {
        scheduleMicrotask(() => widget.onError?.call(failure));
      }
      throw error;
    });
  }

  Future<void> _ensureClient(String clientId) {
    if (_clientId != null && _clientId != clientId) {
      return Future<void>.error(
        const AuthException('google_configuration_changed'),
      );
    }
    _clientId = clientId;
    return _initializing ??= GoogleSignIn.instance.initialize(
      clientId: clientId,
    );
  }

  Future<void> _onEvent(GoogleSignInAuthenticationEvent event) async {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;
    if (!widget.enabled || _handling) return;
    final token = event.user.authentication.idToken;
    unawaited(_releaseGoogleSession());
    if (token == null || token.isEmpty) {
      widget.onError?.call(const AuthException('invalid_google_token'));
      return;
    }
    _handling = true;
    try {
      await widget.onCredential(token);
    } finally {
      _handling = false;
    }
  }

  Future<void> _releaseGoogleSession() async {
    _suppressErrors = true;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Clearing the browser session is optional. The ID token is already copied.
    } finally {
      _suppressErrors = false;
    }
  }

  void _onStreamError(Object error) {
    if (_suppressErrors) return;
    final failure = _failure(error);
    if (failure != null) widget.onError?.call(failure);
  }

  AuthException? _failure(Object error) {
    if (error is AuthException) return error;
    if (error is GoogleSignInException) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        return const AuthException('google_not_configured');
      }
      if (error.code == GoogleSignInExceptionCode.providerConfigurationError) {
        return const AuthException('google_services_unavailable');
      }
    }
    return const AuthException('google_temporarily_unavailable');
  }

  String? _locale(String languageCode) {
    switch (languageCode) {
      case 'zh':
        return 'zh_TW';
      case 'en':
        return 'en';
      case 'id':
        return 'id';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 40,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.clamp(200.0, 400.0).toDouble();
            final locale = _locale(
              Localizations.localeOf(context).languageCode,
            );
            return Opacity(
              opacity: widget.enabled ? 1 : 0.5,
              child: AbsorbPointer(
                absorbing: !widget.enabled,
                child: Center(
                  child: SizedBox(
                    width: width,
                    height: 40,
                    child: web.renderButton(
                      configuration: web.GSIButtonConfiguration(
                        type: web.GSIButtonType.standard,
                        theme: web.GSIButtonTheme.outline,
                        size: web.GSIButtonSize.large,
                        text:
                            widget.linking
                                ? web.GSIButtonText.continueWith
                                : web.GSIButtonText.signinWith,
                        shape: web.GSIButtonShape.rectangular,
                        logoAlignment: web.GSIButtonLogoAlignment.left,
                        minimumWidth: width,
                        locale: locale,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
