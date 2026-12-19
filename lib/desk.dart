import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

const areas = ['Kallai', 'Panniyankara', 'Beypore', 'Feroke', 'Kozhikode'];
const teams = {
  'Roads': 'Roads desk',
  'Water': 'Water desk',
  'Transport': 'Transport desk',
  'Waste': 'Sanitation desk',
  'Streetlights': 'Lighting desk',
  'Other': 'Civic desk',
};
String priority(int n) => n >= 10
    ? 'Critical'
    : n >= 5
    ? 'High'
    : 'Medium';
String now() => DateTime.now().toLocal().toString().substring(0, 16);
typedef Item = Map<String, dynamic>;
String norm(String t) => t.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
Item copy(Item x) => jsonDecode(jsonEncode(x)) as Item;
bool active(Item x) => x['state'] != 'Closed';
String label(Item x) => priority(x['people'].length);
String tag(Item x) => '#ND${x["id"]}';

class Desk {
  final Box box;
  Desk(this.box);
  String get user => box.get('user', defaultValue: 'Riz');
  String get area => box.get('area', defaultValue: 'Kallai');
  List<Item> get users => [
    for (final name in [
      'Riz',
      for (int i = 2; i <= 12; i++) 'Citizen $i',
      'Manager',
      'Employee',
      'Admin',
    ])
      {
        'name': name,
        'role': ['Manager', 'Employee', 'Admin'].contains(name)
            ? name
            : 'Citizen',
        'status': 'Approved',
        'team': 'All',
        'area': 'All',
      },
    ...getList('users'),
  ];
  Item get profile => users.firstWhere((p) => p['name'] == user);
  String get role => profile['role'];
  bool get citizen => role == 'Citizen';
  bool assigned(Item x) =>
      profile['team'] == 'All' ||
      (profile['team'] == x['cat'] && profile['area'] == x['area']);
  List<Item> getList(String k) =>
      (jsonDecode(box.get(k, defaultValue: '[]')) as List).cast<Item>();
  List<Item> get reports => getList('reports');
  Future<void> save(List<Item> list) => box.put('reports', jsonEncode(list));
  Future<void> init() async {
    // Clear abandoned uploads older than a day, preserving referenced evidence.
    final keep = <String>{
      for (final x in reports) ...List<String>.from(x['photos']),
      for (final x in reports) ...List<String>.from(x['proof']),
    };
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 1))
        .microsecondsSinceEpoch;
    final stale = box.keys
        .whereType<String>()
        .where(
          (k) =>
              k.startsWith('photo-') &&
              !keep.contains(k) &&
              (int.tryParse(k.split('-')[1]) ?? 0) < cutoff,
        )
        .toList();
    if (stale.isNotEmpty) await box.deleteAll(stale);
    if (!box.containsKey('reports')) {
      final x = make(
        'Roads',
        'Kallai',
        'Kallai Bridge',
        'Pothole near bridge',
        'Pothole on the left lane.',
        [],
      );
      x['people'] = [for (int i = 2; i <= 10; i++) 'Citizen $i'];
      x['log'] = [
        {
          'time': now(),
          'text': 'Sample report · 9 reporters',
          'by': 'Citizen',
          'to': [],
        },
      ];
      await save([x]);
    }
  }

  List<Item> matches(String cat, String a, String place) {
    final list = reports
        .where((x) => active(x) && x['cat'] == cat && x['area'] == a)
        .toList();
    int score(Item x) => norm(x['place']) == norm(place) ? 1 : 0;
    return list..sort((a, b) => score(b) - score(a));
  }

  Item make(
    String cat,
    String a,
    String place,
    String title,
    String description,
    List<String> photos,
  ) => {
    'id': 1001 + reports.length,
    'cat': cat,
    'area': a,
    'place': place,
    'title': title,
    'description': description,
    'photos': photos,
    'proof': <String>[],
    'people': [user],
    'state': 'Submitted',
    'eta': '',
    'log': <Item>[],
  };
  void event(Item x, String text, {bool escalate = false}) {
    final receivers = <String>{
      ...List<String>.from(x['people']),
      'Manager',
      if (escalate || label(x) == 'Critical') 'Admin',
      if (['Assigned', 'In progress'].contains(x['state'])) 'Employee',
      for (final p in users)
        if (p['status'] == 'Approved' &&
            p['team'] == x['cat'] &&
            p['area'] == x['area'] &&
            ['Employee', 'Manager'].contains(p['role']))
          p['name'],
    };
    receivers.remove(user);
    x['log'].add({
      'time': now(),
      'text': text,
      'by': role,
      'to': receivers.toList(),
    });
  }

  Future<void> commit(Item x) async {
    final list = reports;
    final idx = list.indexWhere((a) => a['id'] == x['id']);
    if (idx < 0) {
      list.insert(0, x);
    } else {
      list[idx] = x;
    }
    await save(list);
  }

  bool join(Item x, List<String> photos, String note) {
    if (x['people'].contains(user) || !active(x)) return false;
    final old = label(x);
    x['people'].add(user);
    x['photos'].addAll(photos);
    event(
      x,
      'Another person reported this issue · ${x["people"].length} reporters · ${old == label(x) ? old : "$old → ${label(x)}"}${note.isEmpty ? "" : "\n$note"}',
    );
    return true;
  }

  List<Item> get alerts {
    final result = <Item>[];
    for (final x in reports) {
      for (final e in x['log']) {
        if (e['to'].contains(user)) result.insert(0, {'item': x, ...e});
      }
    }
    result.sort((a, b) => b['time'].compareTo(a['time']));
    return result;
  }
}
