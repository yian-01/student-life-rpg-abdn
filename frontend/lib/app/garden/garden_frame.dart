import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../cloud/cloud_page.dart';
import '../command_palette.dart';
import 'garden_routes.dart';
import 'garden_navigation_hint.dart';
import 'garden_settings.dart';
import 'page_gesture.dart';

class GardenFrame extends StatefulWidget {
  const GardenFrame({
    super.key,
    required this.settings,
    required this.route,
    required this.popup,
    required this.navigator,
    required this.child,
  });
  final GardenSettings settings;
  final ValueNotifier<String> route;
  final ValueNotifier<bool> popup;
  final GlobalKey<NavigatorState> navigator;
  final Widget child;
  @override
  State<GardenFrame> createState() => _GardenFrameState();
}

class _GardenFrameState extends State<GardenFrame> {
  final _gesture = PageGesture();
  final _clock = Stopwatch()..start();
  bool _navigation = false, _dots = false;
  Timer? _closeTimer, _dotTimer;
  int get _section => GardenRoutes.section(widget.route.value);
  bool get _editing {
    final focus = FocusManager.instance.primaryFocus?.context;
    return focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _open(String route) {
    if (widget.popup.value) return;
    setState(() => _navigation = false);
    if (widget.route.value != route) {
      widget.navigator.currentState?.pushReplacementNamed(route);
    }
  }

  Future<void> _commands() async {
    final navigator = widget.navigator.currentState;
    final context = navigator?.overlay?.context;
    if (context == null || widget.popup.value) return;
    setState(() => _navigation = false);
    final route = await showCampusCommands(context);
    if (mounted && route != null) {
      await navigator!.pushNamed(route);
    }
  }

  void _step(int delta) {
    if (widget.popup.value || _editing) return;
    final next = (_section + delta).clamp(0, GardenRoutes.hubs.length - 1);
    _showDots();
    if (next == _section) return;
    _open(GardenRoutes.hubs[next]);
  }

  void _showDots() {
    _dotTimer?.cancel();
    if (!_dots) setState(() => _dots = true);
    _dotTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _dots = false);
    });
  }

  void _closeSoon() {
    _closeTimer?.cancel();
    _closeTimer = Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _navigation = false);
    });
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent ||
        HardwareKeyboard.instance.isControlPressed) {
      return;
    }
    final direction = _gesture.add(
      x: event.scrollDelta.dx,
      y: event.scrollDelta.dy,
      time: _clock.elapsed,
      blocked: widget.popup.value || _editing,
    );
    final horizontal =
        event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs() * 1.25;
    if (horizontal && !widget.popup.value && !_editing) {
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        if (direction != null) {
          _step(direction);
        } else {
          _showDots();
        }
      });
    }
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _dotTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.settings, widget.route, widget.popup]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, box) {
        final colors = Theme.of(context).colorScheme;
        final compact = box.maxWidth < 760;
        final hub = GardenRoutes.hubs.contains(widget.route.value);
        return Focus(
          autofocus: true,
          onKeyEvent: (_, event) {
            if (event is! KeyDownEvent || widget.popup.value || _editing) {
              return KeyEventResult.ignored;
            }
            if (event.logicalKey == LogicalKeyboardKey.keyK &&
                (HardwareKeyboard.instance.isControlPressed ||
                    HardwareKeyboard.instance.isMetaPressed)) {
              unawaited(_commands());
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
                event.logicalKey == LogicalKeyboardKey.arrowRight) {
              _step(event.logicalKey == LogicalKeyboardKey.arrowLeft ? -1 : 1);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Listener(
            onPointerSignal: _wheel,
            onPointerPanZoomUpdate: (event) {
              final direction = _gesture.add(
                x: -event.panDelta.dx,
                y: -event.panDelta.dy,
                time: _clock.elapsed,
                blocked: event.scale != 1 || widget.popup.value || _editing,
              );
              if (direction != null) _step(direction);
            },
            child: ColoredBox(
              color: colors.surface,
              child: Stack(
                children: [
                  Positioned.fill(child: widget.child),
                  if (!widget.popup.value && (hub || box.maxHeight >= 500)) ...[
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 24,
                      child: MouseRegion(
                        onEnter: (_) {
                          _closeTimer?.cancel();
                          setState(() => _navigation = true);
                        },
                        onExit: (_) => _closeSoon(),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    if (_navigation)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 138,
                        child: ColoredBox(
                          key: const Key('garden-navigation-background'),
                          color: colors.surface,
                        ),
                      ),
                    Positioned(
                      left: 28,
                      top: 22,
                      child: TextButton(
                        key: const Key('garden-brand'),
                        onPressed: () =>
                            setState(() => _navigation = !_navigation),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(80, 32),
                        ),
                        child: Text(
                          'KEYU',
                          style: TextStyle(
                            fontSize: 13,
                            letterSpacing: 3,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: compact ? 12 : 28,
                      top: compact ? null : 62,
                      bottom: compact ? 12 : null,
                      width: compact ? box.maxWidth - 24 : 340,
                      child: Offstage(
                        offstage: _navigation,
                        child: GardenNavigationHint(
                          onOpenNavigation: () =>
                              setState(() => _navigation = true),
                        ),
                      ),
                    ),
                    if (_navigation)
                      Positioned(
                        left: 30,
                        top: box.maxHeight < 500 ? 70 : 126,
                        bottom: 24,
                        width: 108,
                        child: MouseRegion(
                          onEnter: (_) => _closeTimer?.cancel(),
                          onExit: (_) => _closeSoon(),
                          child: Material(
                            key: const Key('garden-navigation'),
                            color: colors.surface,
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (
                                    var i = 0;
                                    i < GardenRoutes.names.length;
                                    i++
                                  )
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: TextButton(
                                        key: ValueKey('garden-nav-$i'),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          alignment: Alignment.centerLeft,
                                          minimumSize: const Size(98, 36),
                                        ),
                                        onPressed: () =>
                                            _open(GardenRoutes.hubs[i]),
                                        child: Text(
                                          GardenRoutes.names[i],
                                          style: TextStyle(
                                            fontSize: 14,
                                            letterSpacing: 2,
                                            color: i == _section
                                                ? colors.primary
                                                : colors.onSurface,
                                          ),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 28),
                                  TextButton(
                                    onPressed: () => unawaited(_commands()),
                                    child: const Text('搜索功能'),
                                  ),
                                  TextButton(
                                    key: const Key('garden-theme'),
                                    onPressed: widget.settings.toggleTheme,
                                    child: Text(
                                      widget.settings.theme == ThemeMode.dark
                                          ? '切换浅色'
                                          : '切换深色',
                                    ),
                                  ),
                                  TextButton(
                                    key: const Key('garden-account'),
                                    onPressed: () => _open(CloudPage.route),
                                    child: const Text('我的账号'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_dots)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 18,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            for (var i = 0; i < GardenRoutes.names.length; i++)
                              TextButton(
                                onPressed: () => _open(GardenRoutes.hubs[i]),
                                child: Text(
                                  GardenRoutes.names[i],
                                  style: TextStyle(
                                    color: i == _section
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
