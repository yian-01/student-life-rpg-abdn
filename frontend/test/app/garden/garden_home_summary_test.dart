import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_life_rpg/app/app_data.dart';
import 'package:student_life_rpg/app/garden/garden_home_summary.dart';
import 'package:student_life_rpg/app/garden/garden_navigation_hint.dart';
import 'package:student_life_rpg/app/garden/garden_theme.dart';
import 'package:student_life_rpg/features/academic/models/assignment.dart';
import 'package:student_life_rpg/features/schedule/models/task.dart';
import 'package:student_life_rpg/features/schedule/repositories/in_memory_task_repository.dart';
import '../../support/campus_fixture.dart';

void main() {
  const summary = GardenHomeSnapshot(
    coursesToday: 2,
    pendingTasks: 3,
    assignmentsToday: 1,
    hasCourses: true,
    reminder: '今日作业 · 数据结构',
  );

  test(
    'summary counts real unfinished tasks and only unsubmitted work due today',
    () async {
      final campus = await campusWithCourse();
      addTearDown(campus.dispose);
      AppData.useCampusData(campus);
      final tasks = InMemoryTaskRepository();
      AppData.useTaskRepository(tasks);
      await tasks.insert(Task(id: 'open', title: '复习', estimatedMinutes: 25));
      await tasks.insert(
        Task(id: 'done', title: '完成', estimatedMinutes: 25, isCompleted: true),
      );
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 23);
      for (final a in [
        Assignment(id: 'today', courseId: 'c1', title: '今日作业', dueAt: today),
        Assignment(
          id: 'submitted',
          courseId: 'c1',
          title: '已提交',
          dueAt: today,
          status: AssignmentStatus.submitted,
        ),
        Assignment(
          id: 'tomorrow',
          courseId: 'c1',
          title: '明日作业',
          dueAt: DateTime(now.year, now.month, now.day + 1, 23),
        ),
      ]) {
        await campus.assignments.insert(a);
      }
      final result = await GardenHomeSnapshot.load();
      expect(result.pendingTasks, 1);
      expect(result.assignmentsToday, 1);
      expect(result.reminder, '今日作业 · 今日作业');
      expect(result.hasCourses, isTrue);
    },
  );

  testWidgets('failed summary shows retry instead of zero counts', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GardenHomeSummary(
            load: () async {
              if (attempts++ == 0) throw StateError('read failed');
              return summary;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('今日摘要暂时无法读取，点击重试'), findsOneWidget);
    expect(find.textContaining('今日课程', findRichText: true), findsNothing);
    await tester.tap(find.text('今日摘要暂时无法读取，点击重试'));
    await tester.pumpAndSettle();
    expect(find.textContaining('今日课程  2', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('summary links navigate and returning reloads updated counts', (
    tester,
  ) async {
    var count = 3;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GardenHomeSummary(
            load: () async => GardenHomeSnapshot(
              coursesToday: 2,
              pendingTasks: count,
              assignmentsToday: 1,
              hasCourses: true,
            ),
          ),
        ),
        routes: {
          '/todo': (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                count = 4;
                Navigator.pop(context);
              },
              child: const Text('保存并返回'),
            ),
          ),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('未完成待办', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存并返回'));
    await tester.pumpAndSettle();
    expect(find.textContaining('未完成待办  4', findRichText: true), findsOneWidget);
  });

  testWidgets('navigation guidance dismissal survives remount', (tester) async {
    var dismissed = false;
    var opened = false;
    Widget app() => MaterialApp(
      home: Scaffold(
        body: GardenNavigationHint(
          onOpenNavigation: () => opened = true,
          readDismissed: () async => dismissed,
          saveDismissed: () async => dismissed = true,
        ),
      ),
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('点击 KEYU 展开导航'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(dismissed, isTrue);
    expect(find.text('点击 KEYU 展开导航'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('点击 KEYU 展开导航'), findsNothing);
  });

  testWidgets('summary wraps with enlarged text in a short desktop window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: GardenTheme.forBrightness(Brightness.light),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: GardenHomeSummary(load: () async => summary),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
