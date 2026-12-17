import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/services/line_reminder_service.dart';
import 'package:my_app/utils/line_bind_flow.dart';
import 'package:my_app/widgets/line_reminder_panel.dart';

class _ScriptedLineService extends LineReminderService {
  _ScriptedLineService({required this.onStatus, required this.onStart});

  final Future<LineReminderStatus> Function() onStatus;
  final Future<Uri> Function() onStart;

  @override
  Future<LineReminderStatus> status() => onStatus();

  @override
  Future<Uri> startBind(String languageCode) => onStart();

  @override
  Future<void> updateLanguage(String languageCode) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('return query opens the notification center without keeping the parameter', () {
    final uri = Uri.parse(
      'https://wakemate.wakemateok.workers.dev/?line_bind=cancelled&keep=1',
    );
    expect(lineBindResult(uri), 'cancelled');
    expect(lineBindWindowName, '_self');
    final cleaned = withoutLineBindResult(uri);
    expect(cleaned.queryParameters.containsKey('line_bind'), isFalse);
    expect(cleaned.queryParameters['keep'], '1');
    expect(
      isLineAuthorizeUrl(
        Uri.parse('https://access.line.me/oauth2/v2.1/authorize?response_type=code'),
      ),
      isTrue,
    );
    expect(isLineAuthorizeUrl(Uri.parse('https://example.com/oauth')), isFalse);
  });

  testWidgets('bind button waits for the authorize URL and stays on this page', (tester) async {
    final opened = <Uri>[];
    final started = Completer<Uri>();
    var starts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineReminderPanel(
            languageCode: 'zh',
            openAuthorize: opened.add,
            service: _ScriptedLineService(
              onStatus: () async => const LineReminderStatus(
                linked: false,
                enabled: false,
                loginConfigured: true,
              ),
              onStart: () {
                starts++;
                return started.future;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('綁定 LINE'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('綁定 LINE'), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(starts, 1);
    started.complete(
      Uri.parse('https://access.line.me/oauth2/v2.1/authorize?response_type=code'),
    );
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(opened.single.host, 'access.line.me');
    expect(find.text('無法前往 LINE 授權頁面。'), findsNothing);
  });

  testWidgets('a failed authorize request shows an error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineReminderPanel(
            languageCode: 'zh',
            service: _ScriptedLineService(
              onStatus: () async => const LineReminderStatus(
                linked: false,
                enabled: false,
                loginConfigured: true,
              ),
              onStart: () async => throw const LineBindException('line_bind_failed'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('綁定 LINE'));
    await tester.pumpAndSettle();
    expect(find.text('無法取得 LINE 授權網址。'), findsOneWidget);
    expect(find.text('綁定 LINE'), findsOneWidget);
  });

  testWidgets('returning from LINE refreshes status and explains the result', (tester) async {
    Future<LineReminderStatus> status() async => const LineReminderStatus(
      linked: true,
      enabled: true,
      loginConfigured: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineReminderPanel(
            key: const ValueKey('linked'),
            languageCode: 'zh',
            lineBindResult: 'linked',
            service: _ScriptedLineService(onStatus: status, onStart: () async => Uri()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已啟用個人化咖啡因提醒。'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LineReminderPanel(
            key: const ValueKey('taken'),
            languageCode: 'zh',
            lineBindResult: 'taken',
            service: _ScriptedLineService(
              onStatus: () async => const LineReminderStatus(
                linked: false,
                enabled: false,
                loginConfigured: true,
              ),
              onStart: () async => Uri(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('這個 LINE 帳號已綁定其他 WakeMate 帳號。'), findsOneWidget);
    expect(find.text('綁定 LINE'), findsOneWidget);
  });
}
