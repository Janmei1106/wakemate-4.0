import 'package:flutter/material.dart';
import 'package:my_app/services/auth_service.dart';

/// VM and mobile builds keep the native Google button. This placeholder exists
/// so the web button's constructor can be referenced from shared pages.
class WebGoogleSignInButton extends StatelessWidget {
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
  Widget build(BuildContext context) => const SizedBox.shrink();
}
