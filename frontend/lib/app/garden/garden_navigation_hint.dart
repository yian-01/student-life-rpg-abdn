import '../l10n/ui_text.dart';
import 'package:flutter/material.dart';

import '../../shared/storage/json_document_store.dart';
import '../app_data.dart';

Future<bool> _readDismissed() async {
  final root = await AppData.rootDirectory();
  return await const FileJsonDocumentStore().readDocument(
        '${root.path}/garden-navigation-hint-v1.json',
      ) ==
      '{"dismissed":true}';
}

Future<void> _saveDismissed() async {
  final root = await AppData.rootDirectory();
  await const FileJsonDocumentStore().writeDocument(
    '${root.path}/garden-navigation-hint-v1.json',
    '{"dismissed":true}',
  );
}

class GardenNavigationHint extends StatefulWidget {
  const GardenNavigationHint({
    super.key,
    required this.onOpenNavigation,
    this.readDismissed = _readDismissed,
    this.saveDismissed = _saveDismissed,
  });
  final VoidCallback onOpenNavigation;
  final Future<bool> Function() readDismissed;
  final Future<void> Function() saveDismissed;

  @override
  State<GardenNavigationHint> createState() => _GardenNavigationHintState();
}

class _GardenNavigationHintState extends State<GardenNavigationHint> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var dismissed = false;
    try {
      dismissed = await widget.readDismissed();
    } catch (_) {
      // Guidance remains available if this device cannot persist preferences.
    }
    if (mounted) setState(() => _visible = !dismissed);
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    try {
      await widget.saveDismissed();
    } catch (_) {
      // Storage failure must not block navigation or show a data-loss alert.
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLanguage.of(context);
    if (!_visible) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: TextButton(
                onPressed: () {
                  _dismiss();
                  widget.onOpenNavigation();
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const UiText('点击 KEYU 展开导航'),
                    UiText('也可左右滑动切换栏目', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: AppLanguage.text('不再显示导航提示'),
              icon: const Icon(Icons.close, size: 16),
              onPressed: _dismiss,
            ),
          ],
        ),
      ),
    );
  }
}
