import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_life_rpg/app/app_data.dart';
import 'package:student_life_rpg/app/garden/garden_routes.dart';
import 'package:student_life_rpg/app/garden/garden_scene.dart';
import 'package:student_life_rpg/app/l10n/app_language.dart';
import 'package:student_life_rpg/app/student_life_app.dart';
import 'package:student_life_rpg/features/schedule/repositories/in_memory_task_repository.dart';

import '../../support/campus_fixture.dart';

void main() {
  testWidgets('language changes on the current page and survives reopening', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final campus = emptyCampusData();
    addTearDown(campus.dispose);
    AppData.useCampusData(campus);
    AppData.useTaskRepository(InMemoryTaskRepository());
    String? preference;
    final language = AppLanguage(
      writePreference: (document) async {
        preference = document;
      },
    );
    addTearDown(language.dispose);
    await tester.runAsync(() => GardenArtwork.load());
    await tester.pumpWidget(
      StudentLifeApp(language: language, initialRoute: GardenRoutes.more),
    );
    await tester.pumpAndSettle();
    expect(find.text('备份与恢复'), findsOneWidget);
    await tester.tap(find.byKey(const Key('garden-brand')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('garden-open-language')));
    await tester.pumpAndSettle();

    final selector = find.byKey(const Key('garden-language-selector'));
    Future<void> choose(String label) async {
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, label));
      await tester.pumpAndSettle();
    }

    await choose('English');
    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.text('Scene settings'), findsOneWidget);
    await choose('한국어');
    expect(find.text('백업 및 복원'), findsOneWidget);
    expect(find.text('장면 설정'), findsOneWidget);
    expect(find.byType(GardenScene), findsOneWidget);
    expect(find.byKey(const ValueKey('garden-tool-/menu')), findsNothing);

    final afterReload = AppLanguage(readPreference: () async => preference);
    addTearDown(afterReload.dispose);
    await afterReload.load();
    expect(afterReload.value, AppLocale.ko);
    await choose('中文');
    expect(find.text('备份与恢复'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('templates preserve literal user data', () {
    const title = '作业 {0} 한국어';
    expect(
      AppLanguage.text('今日作业 · {0}', language: AppLocale.en, args: [title]),
      'Due today · $title',
    );
  });
}
