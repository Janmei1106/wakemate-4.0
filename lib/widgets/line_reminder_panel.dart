import 'package:flutter/material.dart';
import 'package:my_app/services/auth_service.dart';
import 'package:my_app/services/line_reminder_service.dart';
import 'package:my_app/utils/line_bind_flow.dart';
import 'package:my_app/utils/line_bind_navigation.dart';

class LineReminderPanel extends StatefulWidget {
  const LineReminderPanel({
    super.key,
    required this.languageCode,
    this.service,
    this.openAuthorize,
    this.lineBindResult,
  });

  final String languageCode;
  final LineReminderService? service;
  final void Function(Uri url)? openAuthorize;
  final String? lineBindResult;

  @override
  State<LineReminderPanel> createState() => _LineReminderPanelState();
}

class _LineReminderPanelState extends State<LineReminderPanel> {
  late final LineReminderService _service =
      widget.service ?? LineReminderService();
  LineReminderStatus? _status;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _text({required String zh, required String en, required String id}) {
    switch (widget.languageCode) {
      case 'en':
        return en;
      case 'id':
        return id;
      default:
        return zh;
    }
  }

  Future<void> _load() async {
    try {
      final status = await _service.status();
      if (status.linked) {
        await _service.updateLanguage(widget.languageCode);
      }
      if (!mounted) return;
      setState(() {
        _status = status;
        _error = _resultMessage(widget.lineBindResult);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = _resultMessage(widget.lineBindResult) ??
          _text(
            zh: '目前無法讀取 LINE 綁定狀態。',
            en: 'LINE binding status is unavailable.',
            id: 'Status pengikatan LINE tidak tersedia.',
          ));
    }
  }

  String? _resultMessage(String? code) {
    switch (code) {
      case 'cancelled':
        return _text(
          zh: '已取消 LINE 授權。',
          en: 'LINE authorization was cancelled.',
          id: 'Otorisasi LINE dibatalkan.',
        );
      case 'expired':
        return _text(
          zh: 'LINE 綁定連結已失效，請再試一次。',
          en: 'The LINE binding link expired. Please try again.',
          id: 'Tautan pengikatan LINE kedaluwarsa. Coba lagi.',
        );
      case 'taken':
        return _text(
          zh: '這個 LINE 帳號已綁定其他 WakeMate 帳號。',
          en: 'This LINE account is already linked to another WakeMate account.',
          id: 'Akun LINE ini sudah terhubung ke akun WakeMate lain.',
        );
      case 'failed':
        return _text(
          zh: 'LINE 授權失敗，請再試一次。',
          en: 'LINE authorization failed. Please try again.',
          id: 'Otorisasi LINE gagal. Coba lagi.',
        );
      default:
        return null;
    }
  }

  String _bindFailure(Object error) {
    final code = switch (error) {
      LineBindException(:final code) => code,
      AuthException(:final code) => code,
      _ => 'line_bind_failed',
    };
    switch (code) {
      case 'session_expired':
        return _text(
          zh: '登入狀態已失效，請重新登入後再綁定。',
          en: 'Your session expired. Sign in again before linking LINE.',
          id: 'Sesi berakhir. Masuk lagi sebelum menghubungkan LINE.',
        );
      case 'line_not_configured':
        return _text(
          zh: 'LINE 綁定尚未設定完成。',
          en: 'LINE binding is not configured yet.',
          id: 'Pengikatan LINE belum dikonfigurasi.',
        );
      case 'line_redirect_failed':
        return _text(
          zh: '無法前往 LINE 授權頁面。',
          en: 'The LINE authorization page could not be opened.',
          id: 'Halaman otorisasi LINE tidak dapat dibuka.',
        );
      default:
        return _text(
          zh: '無法取得 LINE 授權網址。',
          en: 'The LINE authorization link could not be created.',
          id: 'Tautan otorisasi LINE tidak dapat dibuat.',
        );
    }
  }

  Future<void> _bind() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = await _service.startBind(widget.languageCode);
      final opener = widget.openAuthorize ?? _openSameTab;
      opener(url);
    } catch (error) {
      if (mounted) setState(() => _error = _bindFailure(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openSameTab(Uri url) {
    if (lineBindWindowName != '_self' || !isLineAuthorizeUrl(url)) {
      throw const LineBindException('line_redirect_failed');
    }
    redirectSameTab(url.toString());
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() => _error = _text(
              zh: 'LINE 設定未能完成。',
              en: 'LINE setup could not be completed.',
              id: 'Pengaturan LINE tidak dapat diselesaikan.',
            ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFFAD24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _text(zh: 'LINE 咖啡因提醒', en: 'LINE caffeine reminders', id: 'Pengingat kafein LINE'),
            style: const TextStyle(
              color: Color(0xFF60371F),
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
          if (status == null && _error == null) const LinearProgressIndicator(),
          if (status != null && !status.loginConfigured)
            Text(_text(
              zh: 'LINE 綁定尚未設定完成。',
              en: 'LINE binding is not configured yet.',
              id: 'Pengikatan LINE belum dikonfigurasi.',
            )),
          if (status != null && status.loginConfigured && !status.linked)
            FilledButton(
              onPressed: _busy ? null : _bind,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFAD24),
                foregroundColor: const Color(0xFF60371F),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF60371F),
                      ),
                    )
                  : Text(_text(zh: '綁定 LINE', en: 'Link LINE', id: 'Hubungkan LINE')),
            ),
          if (status != null && status.linked) ...[
            Text(
              status.enabled
                  ? _text(zh: '已啟用個人化咖啡因提醒。', en: 'Personalized caffeine reminders are on.', id: 'Pengingat kafein pribadi aktif.')
                  : _text(zh: 'LINE 提醒已停用。', en: 'LINE reminders are off.', id: 'Pengingat LINE nonaktif.'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(() => _service.setEnabled(!status.enabled)),
                  child: Text(
                    status.enabled
                        ? _text(zh: '停用提醒', en: 'Turn off', id: 'Nonaktifkan')
                        : _text(zh: '啟用提醒', en: 'Turn on', id: 'Aktifkan'),
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(_service.unlink),
                  child: Text(_text(zh: '解除綁定', en: 'Unlink', id: 'Putuskan')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
