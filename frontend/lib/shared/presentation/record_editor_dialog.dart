import '../../app/l10n/ui_text.dart';
import 'package:flutter/material.dart';

/// Reusable save boundary: retain fields after failure; prevent double submits.
class RecordEditorDialog extends StatefulWidget {
  const RecordEditorDialog({
    super.key,
    required this.title,
    required this.child,
    required this.onSave,
  });
  final String title;
  final Widget child;
  final Future<void> Function() onSave;
  @override
  State<RecordEditorDialog> createState() => _RecordEditorDialogState();
}

class _RecordEditorDialogState extends State<RecordEditorDialog> {
  bool _saving = false;
  String? _error;
  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is FormatException
              ? e.message
              : '保存失败，请检查数据引用及存储后重试。输入已保留。',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return PopScope(
        canPop: !_saving,
        child: AlertDialog(
          scrollable: true,
          title: Text(widget.title),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AbsorbPointer(absorbing: _saving, child: widget.child),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const UiText('取消'),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: UiText(_saving ? '保存中…' : '保存'),
            ),
          ],
        ),
      );
    },
  );
}

Future<bool> confirmRemoval(
  BuildContext context,
  String name, {
  bool undoable = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const UiText('确认删除？'),
        content: UiText(
          undoable ? '删除“$name”后可在本次会话内短时撤销。' : '删除“$name”后无法撤销。有关联记录时不能删除。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const UiText('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const UiText('删除'),
          ),
        ],
      ),
    ) ==
    true;
