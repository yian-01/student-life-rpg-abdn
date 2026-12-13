import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_life_rpg/app/app_data.dart';
import 'package:student_life_rpg/app/garden/garden_routes.dart';
import 'package:student_life_rpg/app/garden/garden_scene.dart';
import 'package:student_life_rpg/app/student_life_app.dart';
import 'package:student_life_rpg/features/schedule/models/task.dart';
import 'package:student_life_rpg/features/schedule/repositories/in_memory_task_repository.dart';
import '../support/campus_fixture.dart';

void main() {
  Future<void> prepare(
    WidgetTester tester,
    double width, {
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 844);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final campus = emptyCampusData();
    addTearDown(campus.dispose);
    AppData.useCampusData(campus);
    AppData.useTaskRepository(InMemoryTaskRepository());
    await tester.runAsync(() => GardenArtwork.load());
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          disableAnimations: true,
          textScaler: TextScaler.linear(scale),
        ),
        child: const StudentLifeApp(),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 390.0, 800.0, 1440.0]) {
    testWidgets('one garden shell and navigation at width $width', (
      tester,
    ) async {
      await prepare(tester, width);
      expect(find.byType(GardenLandingPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('今天，也慢慢来。'), findsOneWidget);
      await tester.tap(find.byKey(const Key('garden-brand')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('garden-nav-4')));
      await tester.pumpAndSettle();
      final entrance = find.byKey(const ValueKey('garden-tool-/people'));
      await tester.ensureVisible(entrance);
      await tester.pumpAndSettle();
      await tester.tap(entrance);
      await tester.pumpAndSettle();
      expect(find.text('登录后查看个人空间'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('enlarged text retains the garden home on narrow screens', (
    tester,
  ) async {
    await prepare(tester, 390, scale: 1.4);
    expect(find.byType(GardenScene), findsOneWidget);
    expect(find.text('添加第一门课程'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('command palette filters and opens a real module', (
    tester,
  ) async {
    await prepare(tester, 800);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), '学业');
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('学业档案')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, '学业档案'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home refreshes real counts after returning from the task list', (
    tester,
  ) async {
    await prepare(tester, 390);
    final tasks = await AppData.tasks();
    await tasks.insert(Task(id: 'task', title: '完成项目设计', estimatedMinutes: 25));
    // Revisit the home so it reads the newly created task.
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pushReplacementNamed('/');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('未完成待办  1', findRichText: true));
    await tester.pumpAndSettle();
    await tasks.setCompleted('task', true);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.textContaining('未完成待办  0', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
