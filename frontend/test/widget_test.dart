import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_life_rpg/app/app_data.dart';
import 'package:student_life_rpg/app/app_routes.dart';
import 'package:student_life_rpg/app/garden/garden_routes.dart';
import 'package:student_life_rpg/app/student_life_app.dart';
import 'package:student_life_rpg/features/schedule/repositories/in_memory_task_repository.dart';
import 'support/campus_fixture.dart';

void main() {
  Future<void> prepare(
    WidgetTester tester,
    String route, {
    Size size = const Size(800, 600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final data = emptyCampusData();
    addTearDown(data.dispose);
    AppData.useCampusData(data);
    AppData.useTaskRepository(InMemoryTaskRepository());
    await tester.pumpWidget(StudentLifeApp(initialRoute: route));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  for (final route in [AppRoutes.bedroom, AppRoutes.menu]) {
    testWidgets('retired $route bookmark opens the garden home', (
      tester,
    ) async {
      await prepare(tester, route);
      expect(find.byType(GardenLandingPage), findsOneWidget);
      expect(find.text('今天，也慢慢来。'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('more contains tools and profile, without room entrances', (
    tester,
  ) async {
    await prepare(tester, GardenRoutes.more, size: const Size(390, 844));
    expect(find.byKey(const ValueKey('garden-tool-/bedroom')), findsNothing);
    expect(find.byKey(const ValueKey('garden-tool-/menu')), findsNothing);
    expect(GardenRoutes.tools[4].map((e) => e.$1), [
      '专注计时',
      '备份与恢复',
      '今日规划',
      '数据概览',
      '个人资料与好友',
    ]);
    expect(tester.takeException(), isNull);
  });

  for (final route in [
    AppRoutes.schedule,
    AppRoutes.gpa,
    AppRoutes.finance,
    AppRoutes.dashboard,
  ]) {
    testWidgets('$route remains usable in a narrow short window', (
      tester,
    ) async {
      await prepare(tester, route, size: const Size(240, 320));
      expect(find.byType(AppBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unknown route recovers to home without a game-space link', (
    tester,
  ) async {
    await prepare(tester, '/retired-or-missing-page');
    await tester.tap(find.text('返回首页'));
    await tester.pumpAndSettle();
    expect(find.byType(GardenLandingPage), findsOneWidget);
  });
}
