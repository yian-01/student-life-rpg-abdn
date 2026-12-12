import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_life_rpg/app/app_data.dart';
import 'package:student_life_rpg/app/garden/garden_scene.dart';
import 'package:student_life_rpg/app/student_life_app.dart';
import 'package:student_life_rpg/features/schedule/repositories/in_memory_task_repository.dart';
import '../../support/campus_fixture.dart';

void main() {
  setUpAll(() async {
    final font = await rootBundle.load('assets/fonts/GardenSerif-Regular.ttf');
    await (FontLoader('GardenSerif')..addFont(Future.value(font))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final (name, size, scale) in [
    ('desktop-home', const Size(1440, 900), 1.0),
    ('desktop-home-large-text', const Size(1000, 600), 1.5),
    ('phone-home', const Size(390, 844), 1.0),
  ]) {
    testWidgets('full app layout review $name', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final campus = emptyCampusData();
      addTearDown(campus.dispose);
      AppData.useCampusData(campus);
      AppData.useTaskRepository(InMemoryTaskRepository());
      await tester.runAsync(() => GardenArtwork.load());
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: const StudentLifeApp(),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (size.width >= 1000) {
        expect(find.text('添加第一门课程'), findsOneWidget);
        expect(find.textContaining('今日课程', findRichText: true), findsOneWidget);
      }
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        image.dispose();
        final file = File('build/ui-review/polish-$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
    });
  }
}
