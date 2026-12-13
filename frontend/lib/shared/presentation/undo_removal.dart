import '../../app/l10n/ui_text.dart';
import 'package:flutter/material.dart';

/// Undo restores a single original entity through its insert-only repository.
void offerRemovalUndo(
  BuildContext context,
  String title,
  Future<void> Function() restore,
) {
  final messenger = ScaffoldMessenger.of(context);
  var restoring = false;
  Future<void> undo() async {
    if (restoring) return;
    restoring = true;
    try {
      await restore();
      if (messenger.mounted) {
        messenger.showSnackBar(const SnackBar(content: UiText('已撤销删除')));
      }
    } catch (_) {
      restoring = false;
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: const UiText('恢复失败。请检查原关联记录、ID 或存储后重试。'),
            action: SnackBarAction(label: '重试', onPressed: undo),
          ),
        );
      }
    }
  }

  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 8),
      content: UiText.template("已删除「{0}」，本次会话可撤销", [title]),
      action: SnackBarAction(label: '撤销', onPressed: undo),
    ),
  );
}
