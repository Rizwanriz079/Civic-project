import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:naadu/desk.dart';
import 'package:naadu/main.dart';

void main() {
  late Directory directory;
  late Desk d;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp();
    Hive.init(directory.path);
    d = Desk(await Hive.openBox('demo'));
    await d.init();
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });
  test('Identity, priority, isolation and persistence', () async {
    expect([1, 4, 5, 9, 10, 11].map(priority), [
      'Medium',
      'Medium',
      'High',
      'High',
      'Critical',
      'Critical',
    ]);
    final x = d.matches('Roads', 'Kallai', 'Kallai Bridge').first;
    expect(d.matches('Water', 'Kallai', 'Kallai Bridge'), isEmpty);
    expect(label(x), 'High');
    expect(d.join(x, [], 'test'), true);
    expect(d.join(x, [], ''), false);
    await d.commit(x);
    await d.box.close();
    d = Desk(await Hive.openBox('demo'));
    expect(label(d.reports.single), 'Critical');
    for (final u in ['Manager', 'Citizen 2', 'Admin']) {
      await d.box.put('user', u);
      expect(d.alerts.single['text'], contains('Critical'));
    }
    await d.box.put('user', 'Citizen 11');
    expect(d.alerts, isEmpty);
    x['state'] = 'Closed';
    await d.commit(x);
    expect(d.matches('Roads', 'Kallai', ''), isEmpty);
  });
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1366, 768),
    const Size(3440, 1440),
    const Size(3840, 2160),
  ]) {
    testWidgets('Home and form $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(Naadu(d));
      await t.pumpAndSettle();
      expect(find.text('Pothole near bridge'), findsNothing);
      final button = find.text('Report an issue');
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(find.text('Add photos'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('Join then inspect report and return home', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1440, 1000);
    addTearDown(t.view.reset);
    await t.pumpWidget(Naadu(d));
    await t.pumpAndSettle();
    Future<void> tap(String s) async {
      final f = find.text(s).first;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('Report an issue');
    await t.enterText(find.byType(TextField).at(0), 'Kallai Bridge');
    await t.enterText(find.byType(TextField).at(1), 'Pothole');
    await tap('Continue');
    await t.runAsync(() async {
      final b = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Report same issue'),
      );
      b.onPressed!();
      await Future<void>.delayed(const Duration(milliseconds: 350));
    });
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    expect(find.text('Critical'), findsOneWidget);
    await tap('View report');
    await tap('Back');
    expect(find.text('Report an issue'), findsOneWidget);
  });

  testWidgets('Manager to field team to citizen close', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1440, 1500);
    addTearDown(t.view.reset);
    Future<void> session(String u) async {
      await t.pumpWidget(const SizedBox());
      await t.runAsync(() async {
        await d.box.put('user', u);
      });
      await t.pumpWidget(Naadu(d));
      await t.pumpAndSettle();
    }

    Future<void> press(String txt) async {
      final button = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, txt),
      );
      await t.runAsync(() async {
        button.onPressed!();
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    }

    Future<void> view() async {
      await t.tap(find.text('View report'));
      await t.pumpAndSettle();
    }

    await session('Manager');
    await view();
    await press('Assign field team');
    expect(d.reports.single['state'], 'Assigned');
    await session('Employee');
    await view();
    await press('Start work');
    expect(d.reports.single['state'], 'In progress');
    await press('Report fixed');
    expect(d.reports.single['state'], 'Check repair');
    await session('Citizen 2');
    await t.tap(find.byTooltip('Profile'));
    await t.pumpAndSettle();
    await press('My reports');
    await view();
    await press('Confirm fixed');
    expect(d.reports.single['state'], 'Closed');
  });
}
