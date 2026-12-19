import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:naadu/desk.dart';
import 'package:naadu/main.dart';
import 'package:naadu/photos.dart';

void main() {
  late Directory directory;
  late Desk d;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp();
    Hive.init(directory.path);
    d = Desk(await Hive.openBox('workspace'));
    await d.init();
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });
  Future<void> fixtures() async {
    final users = <Item>[];
    for (final (name, role, team) in [
      ('Lead', 'Manager', 'Roads'),
      ('Water manager', 'Manager', 'Water'),
      ('Reviewer', 'Employee', 'Roads'),
      for (int i = 1; i <= 10; i++) ('Person $i', 'Citizen', 'All'),
    ]) {
      users.add({
        'name': name,
        'role': role,
        'team': team,
        'area': 'Beypore',
        'status': 'Approved',
        'owner': name == 'Lead',
        'email': '$name@example.org',
      });
    }
    await d.write('users', users);
    await d.box.put('session', 'Person 1');
  }

  test(
    'Empty workspace, manager first, password, session, approvals',
    () async {
      expect(d.users, isEmpty);
      expect(d.reports, isEmpty);
      Future<void> add(String role) => d.create(
        'Manager One',
        'first@example.org',
        'ExampleTesting895',
        role,
        'Feroke',
        allTeams,
      );
      await expectLater(add('Citizen'), throwsFormatException);
      await add('Manager');
      expect(d.owner, isTrue);
      expect(d.managers('Water', 'Feroke'), hasLength(1));
      expect(d.box.get('users'), isNot(contains('ExampleTesting895')));
      await d.logout();
      await d.create(
        'Field',
        'field@example.org',
        'OtherPassword234',
        'Employee',
        'Feroke',
        'Roads',
      );
      expect(d.signedIn, isFalse);
      await expectLater(
        d.login('first@example.org', 'invalid!'),
        throwsFormatException,
      );
      await d.login('FIRST@example.org', 'ExampleTesting895');
      expect(d.pending, hasLength(1));
      await d.review(d.pending.first, 'Approved');
      await d.logout();
      await d.login('field@example.org', 'OtherPassword234');
      expect(d.role, 'Employee');
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
  test('AI flags checked before photo conversion', () {
    expect(
      syntheticMarker(
        Uint8List.fromList(utf8.encode('IPTC trainedAlgorithmicMedia')),
      ),
      isTrue,
    );
    expect(
      syntheticMarker(Uint8List.fromList(utf8.encode('Camera photo'))),
      isFalse,
    );
  });
  test(
    'Route and persist a ticket, link distinct reporters and notify manager',
    () async {
      await fixtures();
      final x = d.make('Roads', 'Beypore', 'Bridge', 'Surface damage', '', []);
      d.event(x, 'Received');
      await d.commit(x);
      expect(d.alerts, isEmpty);
      expect(d.matches('Roads', 'Other', 'Bridge'), isEmpty);
      expect(d.join(x, [], ''), isFalse);
      for (int i = 2; i <= 10; i++) {
        await d.box.put('session', 'Person $i');
        expect(d.join(x, [], ''), isTrue);
        expect(
          label(x),
          i < 5
              ? 'Medium'
              : i < 10
              ? 'High'
              : 'Critical',
        );
      }
      await d.commit(x);
      await d.box.close();
      d = Desk(await Hive.openBox('workspace'));
      expect(label(d.reports.single), 'Critical');
      await d.box.put('session', 'Lead');
      expect(d.alerts, hasLength(10));
      expect(d.assigned(x), isTrue);
      await d.box.put('session', 'Water manager');
      expect(d.alerts, isEmpty);
      expect(d.assigned(x), isFalse);
      await d.box.put('session', 'Person 1');
      expect(d.alerts, hasLength(9));
      await expectLater(
        d.commit(d.make('Transport', 'Beypore', 'Bus stop', 'Damage', '', [])),
        throwsFormatException,
      );
      expect(d.reports.length, 1);
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1366, 768),
    const Size(3440, 1440),
    const Size(3840, 2160),
  ]) {
    testWidgets('Splash, account, home and form $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(Naadu(d));
      expect(find.text('Naadu'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Create account'), findsNWidgets(2));
      expect(find.text('Service area'), findsOneWidget);
      await t.runAsync(fixtures);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(Naadu(d));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      final b = find.text('Report an issue');
      await t.ensureVisible(b);
      await t.pumpAndSettle();
      await t.tap(b);
      await t.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.text('Choose in Google Maps'), findsOneWidget);
      expect(find.text('Dictate'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
