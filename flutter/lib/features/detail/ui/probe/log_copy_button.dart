import 'dart:async';

import 'package:flutter/material.dart';
import 'package:widget_lab/l10n/gen/app_localizations.dart';

/// ログをコピーするボタン。書けたら少しの間だけ「コピーしました」に変わり、
/// 書けなければ Snackbar で知らせる。
class LogCopyButton extends StatefulWidget {
  const LogCopyButton({required this.onCopy, super.key});

  /// クリップボードに書く。書けなければ `false`。`null` なら押せない。
  final Future<bool> Function()? onCopy;

  /// 「コピーしました」を出しておく時間。
  static const copiedDuration = Duration(seconds: 2);

  @override
  State<LogCopyButton> createState() => _LogCopyButtonState();
}

class _LogCopyButtonState extends State<LogCopyButton> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy(Future<bool> Function() onCopy) async {
    final copied = await onCopy();
    if (!mounted) return;
    setState(() => _copied = copied);
    if (copied) {
      _resetTimer ??= Timer(
        LogCopyButton.copiedDuration,
        () => setState(() => _copied = false),
      );
      return;
    }
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.detailCopyFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onCopy = widget.onCopy;
    return TextButton.icon(
      onPressed: onCopy == null ? null : () => _copy(onCopy),
      icon: Icon(_copied ? Icons.check : Icons.copy),
      label: Semantics(
        liveRegion: _copied,
        child: Text(_copied ? l10n.probeLogCopied : l10n.probeLogCopy),
      ),
    );
  }
}
