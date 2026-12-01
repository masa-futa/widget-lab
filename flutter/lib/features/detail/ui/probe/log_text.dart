import 'package:intl/intl.dart';
import 'package:widget_lab/features/detail/view_model/probe_state.dart';
import 'package:widget_lab/l10n/gen/app_localizations.dart';

/// ログの 1 行の文（「読む子を build（4 回目）」「内: ScrollUpdateNotification ×6」）。
String logText(AppLocalizations l10n, ProbeLog log) {
  final text = switch (log.message) {
    BuildMessage(:final label, :final count) => l10n.probeLogBuild(
      label,
      count,
    ),
    TextMessage(:final text) => text,
  };
  return log.repeat > 1 ? l10n.probeLogRepeat(text, log.repeat) : text;
}

/// コピーする文（起きた順に 1 件 1 行。時刻・側の札・文）。
String logsCopyText(AppLocalizations l10n, List<ProbeLog> logs) => [
  for (final log in [...logs]..sort((a, b) => a.time.compareTo(b.time)))
    [
      logTime(log.time),
      if (log.comparing) '[${sideText(l10n, log.side)}]',
      logText(l10n, log),
    ].join(' '),
].join('\n');

/// 側の札（「使った」「使わない」）。
String sideText(AppLocalizations l10n, DemoSide side) => switch (side) {
  DemoSide.used => l10n.probeSideUsed,
  DemoSide.unused => l10n.probeSideUnused,
};

final _timeFormat = DateFormat('hh:mm:ss');

/// ログの時刻（時・分・秒を 2 桁ずつ）。
String logTime(DateTime time) => _timeFormat.format(time);
