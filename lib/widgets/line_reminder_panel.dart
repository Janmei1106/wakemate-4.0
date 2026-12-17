import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:my_app/services/line_reminder_service.dart';
import 'package:url_launcher/url_launcher.dart';

class LineReminderPanel extends StatefulWidget {
  const LineReminderPanel({super.key, required this.languageCode});

  final String languageCode;

  @override
  State<LineReminderPanel> createState() => _LineReminderPanelState();
}

class _LineReminderPanelState extends State<LineReminderPanel> {
  final _service = LineReminderService();
  LineReminderStatus? _status;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) _load();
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
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = _text(
            zh: '目前無法讀取 LINE 綁定狀態。',
            en: 'LINE binding status is unavailable.',
            id: 'Status pengikatan LINE tidak tersedia.',
          ));
    }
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
    if (!kIsWeb) return const SizedBox.shrink();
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
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        final url = await _service.startBind(widget.languageCode);
                        await launchUrl(url, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
                      }),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFAD24),
                foregroundColor: const Color(0xFF60371F),
              ),
              child: Text(_text(zh: '綁定 LINE', en: 'Link LINE', id: 'Hubungkan LINE')),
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
