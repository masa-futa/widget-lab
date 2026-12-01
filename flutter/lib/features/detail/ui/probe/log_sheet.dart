import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:widget_lab/core/theme/nimi_colors.dart';
import 'package:widget_lab/core/theme/nimi_spacing.dart';
import 'package:widget_lab/features/detail/ui/probe/log_copy_button.dart';
import 'package:widget_lab/features/detail/ui/probe/log_text.dart';
import 'package:widget_lab/features/detail/ui/probe/side_tag.dart';
import 'package:widget_lab/features/detail/view_model/probe_notifier.dart';
import 'package:widget_lab/features/detail/view_model/probe_state.dart';
import 'package:widget_lab/l10n/gen/app_localizations.dart';

/// ログのシート（lgs）。見出しと「ログを消す」、絞り込みとコピー、新しい順のログ。
/// 開いている間に起きたものもすぐ足す。
///
/// 絞り込みはシートの中だけの一時的な状態なのでここに持つ（開き直すと最初に戻る）。
class LogSheet extends ConsumerStatefulWidget {
  const LogSheet({required this.entryId, super.key});

  final String entryId;

  @override
  ConsumerState<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<LogSheet> {
  /// 出す側。`null` なら両側。
  DemoSide? _side;

  /// build のログを除く。
  bool _hidesBuilds = false;

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final provider = probeProvider(widget.entryId);
    final notifier = ref.read(provider.notifier);
    final cleared = ref.read(provider);
    notifier.logCleared();
    final reason = await messenger
        .showSnackBar(
          SnackBar(
            persist: false,
            content: Text(l10n.probeLogCleared),
            action: SnackBarAction(
              label: l10n.probeLogClearUndo,
              onPressed: () {},
            ),
          ),
        )
        .closed;
    if (!mounted || reason != SnackBarClosedReason.action) return;
    notifier.logRestored(cleared);
  }

  @override
  Widget build(BuildContext context) {
    final provider = probeProvider(widget.entryId);
    final state = ref.watch(provider);
    final logs = state.visibleLogs(side: _side, hidesBuilds: _hidesBuilds);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final spacing = NimiSpacing.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.probeLogTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: state.logs.isEmpty ? null : _clear,
              child: Text(l10n.probeLogClear),
            ),
          ],
        ),
        Wrap(
          spacing: spacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: Text(l10n.probeLogHideBuilds),
              selected: _hidesBuilds,
              onSelected: (selected) => setState(() => _hidesBuilds = selected),
            ),
            LogCopyButton(
              onCopy: logs.isEmpty
                  ? null
                  : () => ref
                        .read(provider.notifier)
                        .copyTapped(logsCopyText(l10n, logs)),
            ),
          ],
        ),
        if (state.hasComparingLogs) ...[
          Gap(spacing.xs),
          SegmentedButton<DemoSide?>(
            segments: [
              ButtonSegment(value: null, label: Text(l10n.probeLogSideAll)),
              ButtonSegment(
                value: DemoSide.used,
                label: Text(l10n.probeLogSideUsed),
              ),
              ButtonSegment(
                value: DemoSide.unused,
                label: Text(l10n.probeLogSideUnused),
              ),
            ],
            selected: {_side},
            onSelectionChanged: (selected) =>
                setState(() => _side = selected.single),
          ),
        ],
        Gap(spacing.xs),
        if (logs.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: spacing.xl),
            child: Text(
              state.logs.isEmpty ? l10n.probeLogEmpty : l10n.probeLogNoMatch,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final (i, log) in logs.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _LogRow(log: log),
          ],
        if (state.logs.length > ProbeNotifier.maxLogs) ...[
          Gap(spacing.xs),
          Text(
            l10n.probeLogCapped(ProbeNotifier.maxLogs),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// 1 行に時刻・側の札（比較中に起きたものだけ）・文。読み上げは 1 つにまとめる。
class _LogRow extends StatelessWidget {
  const _LogRow({required this.log});

  final ProbeLog log;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final spacing = NimiSpacing.of(context);
    final time = logTime(log.time);
    final text = logText(l10n, log);
    return Semantics(
      label: l10n.probeLogRowSemantics(time, text),
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.xs),
        child: Row(
          children: [
            Text(
              time,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Gap(spacing.xs),
            if (log.comparing) ...[
              SideTag(
                text: sideText(l10n, log.side),
                color: NimiColors.of(context).surfaceMuted,
              ),
              Gap(spacing.xs),
            ],
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
