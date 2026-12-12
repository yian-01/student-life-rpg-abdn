import 'package:flutter/material.dart';

/// Visual preferences contain no account data or authentication state.
class GardenSettings extends ChangeNotifier {
  ThemeMode theme = ThemeMode.light;
  void change(VoidCallback update) {
    update();
    notifyListeners();
  }

  void toggleTheme() => change(() {
    theme = theme == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  });
}

class GardenScope extends InheritedNotifier<GardenSettings> {
  const GardenScope({
    super.key,
    required GardenSettings settings,
    required this.desktop,
    required super.child,
  }) : super(notifier: settings);

  final bool desktop;
  static GardenScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GardenScope>();
  static bool isDesktop(BuildContext context) =>
      maybeOf(context)?.desktop ?? false;
}
