import '../../../app/l10n/ui_text.dart';
import 'package:flutter/material.dart';

import '../../../shared/presentation/record_editor_dialog.dart';
import '../controllers/finance_controller.dart';
import '../models/finance_category.dart';
import '../models/finance_type.dart';

String _errorMessage(Object? error, String fallback) {
  if (error is StateError) return error.message;
  if (error is ArgumentError) return error.message?.toString() ?? fallback;
  return fallback;
}

Future<void> showCategoryManager(
  BuildContext context, {
  required FinanceController controller,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => CategoryManagerDialog(controller: controller),
  );
}

Future<FinanceCategory?> showNewFinanceCategory(
  BuildContext context, {
  required FinanceController controller,
  required FinanceType type,
  String initialName = '',
  bool chooseType = false,
}) async {
  FinanceCategory? category;
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _CategoryFormDialog(
      title: chooseType
          ? '新增分类'
          : '新建${type == FinanceType.expense ? '支出' : '收入'}分类',
      initialName: initialName,
      initialType: type,
      typeEnabled: chooseType,
      onSave: (name, type) async {
        category = await controller.createCategory(name: name, type: type);
        if (category == null) {
          throw FormatException(
            _errorMessage(controller.error, '保存失败，请检查分类名称后重试。'),
          );
        }
      },
    ),
  );
  return confirmed == true ? category : null;
}

class CategoryManagerDialog extends StatefulWidget {
  const CategoryManagerDialog({super.key, required this.controller});

  final FinanceController controller;

  @override
  State<CategoryManagerDialog> createState() => _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends State<CategoryManagerDialog> {
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _nameController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  FinanceType _newType = FinanceType.expense;

  Future<void> _add() async {
    final saved = await showNewFinanceCategory(
      context,
      controller: widget.controller,
      type: _newType,
      initialName: _nameController.text,
      chooseType: true,
    );
    if (mounted && saved != null) _nameController.clear();
  }

  Future<void> _edit(FinanceCategory category) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CategoryFormDialog(
        title: '编辑分类',
        initialName: category.name,
        initialType: category.type,
        typeEnabled: true,
        onSave: (newName, newType) async {
          final saved = await widget.controller.editCategory(
            category.id,
            name: newName,
            type: newType,
          );
          if (!saved) {
            throw FormatException(
              _errorMessage(widget.controller.error, '保存失败。'),
            );
          }
        },
      ),
    );
  }

  Future<void> _delete(FinanceCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const UiText('删除分类？'),
        content: UiText.template("删除“{0}”后无法撤销。被记录或预算引用时不能删除。", [
          category.name,
        ]),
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
    );
    if (confirmed != true) return;
    final saved = await widget.controller.deleteCategory(category.id);
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: UiText(
            _errorMessage(widget.controller.error, '删除失败，请检查引用后重试。'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLanguage.of(context);
    final categories = widget.controller.availableCategories;
    return AlertDialog(
      title: const UiText('分类管理'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(label: UiText('新分类名称')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<FinanceType>(
                    value: _newType,
                    items: FinanceType.values
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: UiText(
                              type == FinanceType.expense ? '支出' : '收入',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _newType = value);
                    },
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final name = _nameController.text;
                      if (name.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: UiText('分类名称不能为空。')),
                        );
                        return;
                      }
                      _add();
                    },
                    child: const UiText('添加'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (categories.isEmpty)
                const UiText('暂无分类')
              else
                ...categories.map(
                  (category) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(category.name, overflow: TextOverflow.ellipsis),
                    subtitle: UiText(
                      category.type == FinanceType.expense ? '支出' : '收入',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: AppLanguage.text('编辑'),
                          onPressed: () => _edit(category),
                          icon: const Icon(Icons.edit, size: 18),
                        ),
                        IconButton(
                          tooltip: AppLanguage.text('删除'),
                          onPressed: () => _delete(category),
                          icon: const Icon(Icons.delete, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const UiText('关闭'),
        ),
      ],
    );
  }
}

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog({
    required this.title,
    required this.initialName,
    required this.initialType,
    required this.typeEnabled,
    required this.onSave,
  });

  final String title;
  final String initialName;
  final FinanceType initialType;
  final bool typeEnabled;
  final Future<void> Function(String name, FinanceType type) onSave;

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  late final TextEditingController _name;
  late FinanceType _type;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return RecordEditorDialog(
        title: widget.title,
        onSave: () => widget.onSave(_name.text, _type),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('category-name'),
              controller: _name,
              decoration: const InputDecoration(label: UiText('名称')),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<FinanceType>(
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(label: UiText('类型')),
              items: FinanceType.values
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: UiText(type == FinanceType.expense ? '支出' : '收入'),
                    ),
                  )
                  .toList(),
              onChanged: widget.typeEnabled
                  ? (value) {
                      if (value != null) setState(() => _type = value);
                    }
                  : null,
            ),
          ],
        ),
      );
    },
  );
}
