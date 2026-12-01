import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widget_lab/core/data/clipboard_client.dart';
import 'package:widget_lab/features/detail/ui/probe/log_copy_button.dart';
import 'package:widget_lab/features/detail/ui/probe/log_sheet.dart';
import 'package:widget_lab/features/detail/view_model/probe_notifier.dart';
import 'package:widget_lab/features/detail/view_model/probe_state.dart';

import '../../fakes.dart';
import '../pump.dart';

const _entryId = 'behavior';

void main() {
  late ProviderContainer container;
  late DateTime now;
  late FakeClipboardClient clipboard;

  setUp(() {
    now = DateTime(2026, 10, 28, 12, 3, 31);
    clipboard = FakeClipboardClient();
    container = ProviderContainer(
      overrides: [
        probeClockProvider.overrideWithValue(() => now),
        clipboardClientProvider.overrideWith((ref) => clipboard),
      ],
    );
    addTearDown(container.dispose);
    container.listen(probeProvider(_entryId), (_, _) {});
  });

  void record(List<ProbeEvent> events) =>
      container.read(probeProvider(_entryId).notifier).recorded(events);

  Future<void> pumpSheet(WidgetTester tester) => pumpPart(
    tester,
    UncontrolledProviderScope(
      container: container,
      child: const SingleChildScrollView(child: LogSheet(entryId: _entryId)),
    ),
  );

  testWidgets('TC-74: 新しい順に全件を、時刻と側の札つきで出す', (tester) async {
    record(const [BuildEvent(side: DemoSide.used, label: '読む子')]);
    now = DateTime(2026, 10, 28, 12, 3, 48);
    record(const [
      BuildEvent(side: DemoSide.unused, label: '読む子', comparing: true),
    ]);
    await pumpSheet(tester);

    expect(find.text('ログ'), findsOneWidget);
    expect(find.text('読む子を build（1 回目）'), findsNWidgets(2));
    // 新しい（12:03:48・使わない）が上
    expect(
      tester.getTopLeft(find.text('12:03:48')).dy,
      lessThan(tester.getTopLeft(find.text('12:03:31')).dy),
    );
    expect(find.text('使わない'), findsOneWidget);
    // 比較していないときに起きた行には札を出さない
    expect(find.text('使った'), findsNothing);
  });

  testWidgets('TC-74: ログが 0 件なら「まだ何も起きていません」', (tester) async {
    await pumpSheet(tester);

    expect(find.text('まだ何も起きていません'), findsOneWidget);
  });

  testWidgets('TC-37: 「ログを消す」でログと回数が空になり、開いたまま空を出す', (tester) async {
    record(const [BuildEvent(side: DemoSide.used, label: '読む子')]);
    await pumpSheet(tester);

    await tester.tap(find.text('ログを消す'));
    await tester.pump();

    expect(find.text('まだ何も起きていません'), findsOneWidget);
    expect(container.read(probeProvider(_entryId)).counts, isEmpty);
  });

  testWidgets('開いている間に起きたものもすぐ足す', (tester) async {
    await pumpSheet(tester);

    record(const [LogEvent(side: DemoSide.used, text: '外: Scroll')]);
    await tester.pump();

    expect(find.text('外: Scroll'), findsOneWidget);
  });

  testWidgets('行は、時刻・側の札・文を 1 つにまとめて読む', (tester) async {
    final semantics = tester.ensureSemantics();
    record(const [
      LogEvent(side: DemoSide.unused, text: '外: Scroll', comparing: true),
    ]);
    await pumpSheet(tester);

    expect(find.bySemanticsLabel('12:03:31\n使わない\n外: Scroll'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('50 件に達したら、新しいものだけを残していると知らせる', (tester) async {
    for (var i = 1; i < ProbeNotifier.maxLogs; i++) {
      record([LogEvent(side: DemoSide.used, text: '$i')]);
    }
    await pumpSheet(tester);
    expect(find.text('新しい 50 件だけを残しています'), findsNothing);

    record(const [LogEvent(side: DemoSide.used, text: '50')]);
    await tester.pump();
    expect(find.text('新しい 50 件だけを残しています'), findsOneWidget);
  });

  testWidgets('側の切り替えは、比較中のログがあるときだけ出る', (tester) async {
    record(const [BuildEvent(side: DemoSide.used, label: '読む子')]);
    await pumpSheet(tester);
    expect(find.text('使わない側'), findsNothing);

    record(const [
      BuildEvent(side: DemoSide.unused, label: '読む子', comparing: true),
    ]);
    await tester.pump();
    expect(find.text('使わない側'), findsOneWidget);
  });

  testWidgets('TC-97: コピーすると、出ているログがクリップボードに入り、少しの間「コピーしました」になる', (
    tester,
  ) async {
    record(const [
      BuildEvent(side: DemoSide.used, label: '読む子', comparing: true),
      LogEvent(side: DemoSide.unused, text: '外', comparing: true, repeat: 2),
    ]);
    await pumpSheet(tester);
    await tester.tap(find.text('build を除く'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('コピー'));
    await tester.pump();

    expect(clipboard.written, ['12:03:31 [使わない] 外 ×2']);
    expect(find.text('コピーしました'), findsOneWidget);

    await tester.pump(LogCopyButton.copiedDuration);
    expect(find.text('コピー'), findsOneWidget);
  });

  testWidgets('TC-97: コピーしたログは、古い順に並ぶ', (tester) async {
    record(const [LogEvent(side: DemoSide.used, text: '内')]);
    now = DateTime(2026, 10, 28, 12, 3, 48);
    record(const [LogEvent(side: DemoSide.used, text: '外')]);
    await pumpSheet(tester);

    await tester.tap(find.text('コピー'));
    await tester.pump();

    expect(clipboard.written, ['12:03:31 内\n12:03:48 外']);
    await tester.pump(LogCopyButton.copiedDuration);
  });

  testWidgets('TC-97: 書けなければ「コピーできませんでした」', (tester) async {
    clipboard = FakeClipboardClient(succeeds: false);
    record(const [LogEvent(side: DemoSide.used, text: '外')]);
    await pumpSheet(tester);

    await tester.tap(find.text('コピー'));
    await tester.pump();

    expect(find.text('コピーできませんでした'), findsOneWidget);
    expect(find.text('コピーしました'), findsNothing);
  });

  testWidgets('コピーの直後にシートを閉じても例外にならない', (tester) async {
    record(const [LogEvent(side: DemoSide.used, text: '外')]);
    await pumpSheet(tester);
    await tester.tap(find.text('コピー'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    await tester.pump(LogCopyButton.copiedDuration);

    expect(tester.takeException(), isNull);
  });

  testWidgets('TC-98: 消したあとに「元に戻す」を押すと、ログと回数が戻る', (tester) async {
    record(const [BuildEvent(side: DemoSide.used, label: '読む子')]);
    await pumpSheet(tester);
    await tester.tap(find.text('ログを消す'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('元に戻す'));
    await tester.pumpAndSettle();

    expect(find.text('読む子を build（1 回目）'), findsOneWidget);
    expect(
      container
          .read(probeProvider(_entryId))
          .countOf(const ProbeKey(DemoSide.used, '読む子')),
      1,
    );
  });

  testWidgets('TC-99: 絞り込みの結果が 0 件なら「条件に合うログはありません」で、コピーは押せない', (tester) async {
    record(const [BuildEvent(side: DemoSide.used, label: '読む子')]);
    await pumpSheet(tester);

    await tester.tap(find.text('build を除く'));
    await tester.pumpAndSettle();

    expect(find.text('条件に合うログはありません'), findsOneWidget);
    expect(
      tester.widget<LogCopyButton>(find.byType(LogCopyButton)).onCopy,
      isNull,
    );
  });
}
