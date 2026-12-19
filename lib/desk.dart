import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

const teams = {
  'Roads': 'Roads desk',
  'Water': 'Water desk',
  'Transport': 'Transport desk',
};
const allTeams = 'All three services';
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
  String get user => box.get('session', defaultValue: '');
  List<Item> get users => getList('users');
  bool get signedIn =>
      users.any((p) => p['name'] == user && p['status'] == 'Approved');
  Item get profile => users.firstWhere((p) => p['name'] == user);
  String get role => profile['role'];
  bool get citizen => role == 'Citizen';
  bool get owner => profile['owner'] == true;
  String get area => box.get('area:$user', defaultValue: profile['area']);
  List<String> get areas => users
      .where((p) => p['role'] == 'Manager' && p['status'] == 'Approved')
      .map((p) => p['area'] as String)
      .toSet()
      .toList();
  bool covers(Item p, String cat, String area) =>
      p['status'] == 'Approved' &&
      norm(p['area']) == norm(area) &&
      (p['team'] == allTeams || p['team'] == cat);
  List<Item> managers(String cat, String area) => users
      .where((p) => p['role'] == 'Manager' && covers(p, cat, area))
      .toList();
  bool assigned(Item x) => covers(profile, x['cat'], x['area']);
  Future<void> write(String k, Object value) => box.put(k, jsonEncode(value));
  Future<String> derive(String password, String salt) async {
    final pb = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 600000,
      bits: 256,
    );
    final key = await pb.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: base64Decode(salt),
    );
    return base64Encode(await key.extractBytes());
  }

  Future<void> create(
    String name,
    String email,
    String password,
    String role,
    String area,
    String team,
  ) async {
    final list = users;
    final first = list.isEmpty;
    if (first && role != 'Manager')
      throw const FormatException('Create the first manager account first.');
    if (name.trim().isEmpty ||
        name.length > 48 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        password.length < 8 ||
        area.trim().isEmpty ||
        area.length > 65)
      throw const FormatException(
        'Enter a name, email, service area and password of at least 8 characters.',
      );
    if (list.any(
      (p) => norm(p['name']) == norm(name) || norm(p['email']) == norm(email),
    ))
      throw const FormatException(
        'This display name or email is already in use.',
      );
    if (role != 'Manager' && !areas.contains(area))
      throw const FormatException('Select a managed area.');
    final rng = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => rng.nextInt(256)));
    final approved = first || role == 'Citizen';
    list.add({
      'name': name.trim(),
      'email': norm(email),
      'role': role,
      'area': area.trim(),
      'team': team,
      'owner': first,
      'status': approved ? 'Approved' : 'Pending',
      'salt': salt,
      'hash': await derive(password, salt),
    });
    await write('users', list);
    if (approved) await box.put('session', name.trim());
  }

  Future<void> login(String email, String password) async {
    final found = users.where((p) => p['email'] == norm(email));
    if (found.isEmpty ||
        await derive(password, found.first['salt']) != found.first['hash'])
      throw const FormatException('Check your email and password.');
    if (found.first['status'] != 'Approved')
      throw FormatException('Account status · ${found.first["status"]}');
    await box.put('session', found.first['name']);
  }

  Future<void> logout() => box.delete('session');
  List<Item> get pending =>
      owner ? users.where((p) => p['status'] == 'Pending').toList() : [];
  Future<void> review(Item p, String status) async {
    if (!owner)
      throw const FormatException('Only the first manager can approve staff.');
    final list = users;
    list.firstWhere(
      (x) => x['name'] == p['name'] && x['status'] == 'Pending',
    )['status'] = status;
    await write('users', list);
  }

  List<Item> getList(String k) =>
      (jsonDecode(box.get(k, defaultValue: '[]')) as List).cast<Item>();
  List<Item> get reports => getList('reports');
  Future<void> save(List<Item> list) => write('reports', list);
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
  }

  List<Item> matches(String cat, String a, String place) {
    final list = reports
        .where(
          (x) => active(x) && x['cat'] == cat && norm(x['area']) == norm(a),
        )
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
      for (final p in managers(x['cat'], x['area'])) p['name'],
      for (final p in users)
        if ((p['owner'] == true && (escalate || label(x) == 'Critical')) ||
            (p['role'] == 'Employee' &&
                covers(p, x['cat'], x['area']) &&
                ['Assigned', 'In progress'].contains(x['state'])))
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
    if (managers(x['cat'], x['area']).isEmpty)
      throw const FormatException(
        'No manager covers this service here. Choose another area or contact your manager.',
      );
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
    if (photos.isNotEmpty) x['verified'] = false;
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
        if (e['to'].contains(user) &&
            (citizen ? x['people'].contains(user) : assigned(x) || owner))
          result.insert(0, {'item': x, ...e});
      }
    }
    result.sort((a, b) => b['time'].compareTo(a['time']));
    return result;
  }
}
