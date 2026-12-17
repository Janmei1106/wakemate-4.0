import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_app/services/auth_service.dart';
import 'package:my_app/utils/auth_text.dart';
import 'package:my_app/config/app_brand.dart';
import 'package:my_app/services/google_login_service.dart';
import 'package:my_app/utils/line_browser.dart';
import 'package:my_app/widgets/google_sign_in_button.dart';
import 'package:my_app/widgets/google_web_sign_in_button.dart';
import 'RegisterPage.dart';
import 'package:my_app/gen_l10n/app_localizations.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.auth, this.google});
  final AuthService? auth;
  final GoogleLoginService? google;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // ✂️ 移除 nameController
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  late Future<GoogleLoginConfiguration> _googleConfiguration;
  AuthService get _auth => widget.auth ?? AuthService.instance;
  GoogleLoginService get _google =>
      widget.google ?? GoogleLoginService.instance;

  @override
  void initState() {
    super.initState();
    _googleConfiguration = _google.configuration();
  }

  Future<void> _loginGoogle(GoogleLoginConfiguration configuration) async {
    await _runGoogle(() => _google.signIn(configuration));
  }

  Future<void> _loginGoogleToken(String idToken) async {
    await _runGoogle(() => _google.signInWithIdToken(idToken));
  }

  Future<void> _runGoogle(Future<bool> Function() attempt) async {
    if (isLoading) return;
    setState(() => isLoading = true);
    try {
      await attempt();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authText(
                error is AuthException
                    ? error.code
                    : 'google_temporarily_unavailable',
                Localizations.localeOf(context).languageCode,
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // 🎨 色彩主題 (與您上次的優化設計一致)
  final Color _primaryColor = const Color(0xFF1F3D5B); // 主深藍色
  final Color _accentColor = const Color(0xFF4DB6AC); // 輔助色 - 青綠色
  final Color _backgroundColor = const Color(0xFFF0F2F5); // 淺灰色背景
  final Color _cardColor = Colors.white; // 卡片白色背景
  final Color _errorColor = const Color(0xFFE53935); // 紅色

  @override
  void dispose() {
    // ✂️ 移除 nameController.dispose()
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showGoogleError(AuthException error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          authText(error.code, Localizations.localeOf(context).languageCode),
        ),
      ),
    );
  }

  Widget _googleEntry(GoogleLoginConfiguration configuration) {
    if (kIsWeb && lineInAppBrowser) {
      return Column(
        children: [
          Text(
            authText(
              'googleLineBrowser',
              Localizations.localeOf(context).languageCode,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          GoogleSignInButton(onPressed: openLineExternalBrowser),
        ],
      );
    }
    if (kIsWeb) {
      return WebGoogleSignInButton(
        clientId: configuration.serverClientId!,
        enabled: !isLoading,
        onCredential: _loginGoogleToken,
        onError: _showGoogleError,
      );
    }
    return GoogleSignInButton(
      busy: isLoading,
      onPressed: isLoading ? null : () => _loginGoogle(configuration),
    );
  }

  Future<void> _loginUser() async {
    if (isLoading) return;
    final l10n = AppLocalizations.of(context)!;
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.loginMissingCredentials)));
      return;
    }
    setState(() => isLoading = true);
    try {
      await _auth.login(email, password);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authText(
                error is AuthException ? error.code : 'server_unavailable',
                l10n.localeName,
              ),
            ),
            backgroundColor: _errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.loginWelcome,
          style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_primaryColor.withOpacity(0.1), Colors.transparent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: screenHeight - (kToolbarHeight + 24),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Card(
                  color: _cardColor,
                  elevation: 10.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25.0),
                  ),
                  shadowColor: _primaryColor.withOpacity(0.2),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(30, 40, 30, 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (AppBrand.enabled) ...[
                          Image.asset(
                            AppBrand.logoAsset,
                            key: const ValueKey('login-logo'),
                            width: 184,
                            height: 128,
                            fit: BoxFit.contain,
                            semanticLabel: 'WakeMate',
                          ),
                          const SizedBox(height: 18),
                        ],
                        Text(
                          l10n.loginTitle,
                          style: TextStyle(
                            fontSize: 32.0,
                            fontWeight: FontWeight.w900,
                            color: _primaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.loginSubtitle, // 📌 更新提示文字
                          style: TextStyle(
                            fontSize: 16.0,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 36),

                        // ✂️ 移除 名稱輸入框

                        // --- Email 輸入框 ---
                        _buildTextField(
                          controller: emailController,
                          labelText: "Email",
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 20),

                        // --- 密碼輸入框 ---
                        _buildTextField(
                          controller: passwordController,
                          labelText: l10n.passwordLabel,
                          icon: Icons.lock_outline,
                          obscureText: true,
                        ),

                        const SizedBox(height: 40),

                        // --- 登入按鈕 ---
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _loginUser,
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15.0),
                              ),
                              elevation: 8,
                              shadowColor: _primaryColor.withOpacity(0.5),
                            ),
                            child: Ink(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    _primaryColor,
                                    _primaryColor.withOpacity(0.8),
                                  ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(15.0),
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                constraints: const BoxConstraints(
                                  minHeight: 55,
                                ),
                                child:
                                    isLoading
                                        ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                        : Text(
                                          l10n.loginButton,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),
                        FutureBuilder<GoogleLoginConfiguration>(
                          future: _googleConfiguration,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return TextButton.icon(
                                onPressed:
                                    isLoading
                                        ? null
                                        : () => setState(() {
                                          _googleConfiguration =
                                              _google.configuration();
                                        }),
                                icon: const Icon(Icons.refresh),
                                label: Text(
                                  authText('googleRetry', l10n.localeName),
                                ),
                              );
                            }
                            final configuration = snapshot.data;
                            if (configuration == null ||
                                !configuration.enabled) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _googleEntry(configuration),
                            );
                          },
                        ),

                        // --- 註冊連結 ---
                        TextButton(
                          onPressed:
                              isLoading
                                  ? null
                                  : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) => const RegisterPage(),
                                      ),
                                    );
                                  },
                          style: TextButton.styleFrom(
                            foregroundColor: _accentColor,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child:
                              AppBrand.enabled
                                  ? Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${l10n.noAccountPrompt} ',
                                        ),
                                        TextSpan(
                                          text: l10n.registerLink,
                                          style: TextStyle(
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: _accentColor,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    textAlign: TextAlign.center,
                                  )
                                  : Wrap(
                                    alignment: WrapAlignment.center,
                                    children: [
                                      Text(l10n.noAccountPrompt),
                                      Text(
                                        l10n.registerLink,
                                        style: TextStyle(
                                          decoration: TextDecoration.underline,
                                          decorationColor: _accentColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 提取的 TextField 創建函數
  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: TextStyle(color: _primaryColor.withOpacity(0.7)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0),
          borderSide: BorderSide(
            color: _primaryColor.withOpacity(0.3),
            width: 1.0,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0),
          borderSide: BorderSide(
            color: _primaryColor.withOpacity(0.45),
            width: 1.0,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0),
          borderSide: BorderSide(color: _primaryColor, width: 2.0),
        ),
        prefixIcon: Icon(icon, color: _primaryColor.withOpacity(0.8)),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16.0,
          horizontal: 10.0,
        ),
      ),
    );
  }
}
