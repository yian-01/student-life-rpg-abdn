import 'l10n/ui_text.dart';
import 'package:flutter/material.dart';
import 'garden/garden_settings.dart';

class ModuleBody extends StatelessWidget {
  const ModuleBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: GardenScope.isDesktop(context) ? 1100 : 430,
          ),
          child: child,
        ),
      );
    },
  );
}

class ModuleNotice extends StatelessWidget {
  const ModuleNotice(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      AppLanguage.of(context);
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 16,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: UiText(
                message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    },
  );
}
