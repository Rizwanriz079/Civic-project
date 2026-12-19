import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:lottie/lottie.dart';

import 'desk.dart';
import 'photos.dart';

const pine = Color(0xff0e271e),
    green = Color(0xff006344),
    paper = Color(0xfffff9ef),
    mint = Color(0xffe2f4e9);
const gap = SizedBox(height: 16), space = SizedBox(height: 26);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    final desk = Desk(await Hive.openBox('naadu1'));
    await desk.init();
    runApp(Naadu(desk));
  } catch (e) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Local storage is unavailable. Allow site data and reopen Naadu.',
            ),
          ),
        ),
      ),
    );
  }
}

class Naadu extends StatelessWidget {
  final Desk desk;
  const Naadu(this.desk, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Naadu',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Outfit',
      fontFamilyFallback: const ['Malayalam'],
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
      ).copyWith(primary: green, surface: paper, onSurface: pine),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white70,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xffcccfc4)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(56, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
    ),
    home: Shell(desk),
  );
}

Widget bold(String s, [double size = 20, Color color = pine]) => Text(
  s,
  style: TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1.14,
    color: color,
    letterSpacing: -size * .025,
  ),
);
Widget detail(String s) => Text(
  s,
  style: const TextStyle(fontSize: 15, height: 1.45, color: Color(0xff485f58)),
);
Widget btn(
  String name,
  VoidCallback? tap, [
  IconData icon = Icons.arrow_forward,
]) => FilledButton.icon(onPressed: tap, icon: Icon(icon), label: Text(name));
Widget card(List<Widget> children) => Container(
  padding: const EdgeInsets.all(18),
  margin: const EdgeInsets.only(bottom: 12),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: .85),
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: const Color(0xffece6da)),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);
Widget pill(String s) {
  final color = s == 'Critical'
      ? Colors.red.shade900
      : s == 'High'
      ? Colors.deepOrange.shade900
      : s == 'Medium'
      ? Colors.brown
      : green;
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(24),
    ),
    child: bold(s, 14, color),
  );
}

Widget select(
  String label,
  String value,
  List<String> values,
  ValueChanged<String> fn,
) => DropdownButtonFormField<String>(
  key: ValueKey('$label$value'),
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [for (final v in values) DropdownMenuItem(value: v, child: Text(v))],
  onChanged: (v) {
    if (v != null) fn(v);
  },
);
Widget field(String label, TextEditingController c, {int lines = 1}) =>
    TextField(
      controller: c,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
    );

class Shell extends StatefulWidget {
  final Desk desk;
  const Shell(this.desk, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Desk get d => widget.desk;
  String page = 'Home',
      cat = 'Roads',
      regRole = 'Citizen',
      regCat = 'Roads',
      days = '3',
      origin = 'Home';
  final title = TextEditingController(),
      place = TextEditingController(),
      desc = TextEditingController(),
      name = TextEditingController(),
      ref = TextEditingController(),
      reply = TextEditingController(),
      scroll = ScrollController();
  List<String> photos = [], proof = [];
  List<Item> matches = [];
  Item? current;
  bool busy = false, joined = false;
  int photoVersion = 0;
  @override
  void initState() {
    super.initState();
    if (!d.citizen) page = 'Inbox';
  }

  @override
  void dispose() {
    for (final c in [title, place, desc, name, ref, reply]) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void message(String s) {
    if (mounted)
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(s)));
  }

  String get root => d.citizen ? 'Home' : 'Inbox';
  void go(String p) {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      page = p;
      reply.clear();
      proof = [];
    });
  }

  Future<void> guard(Future<void> Function() fn) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await fn();
    } catch (e) {
      message('Could not save locally. Check available storage and retry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void start() {
    title.clear();
    place.clear();
    desc.clear();
    photos = [];
    photoVersion++;
    cat = 'Roads';
    go('Report an issue');
  }

  void view(Item x) {
    origin = page == 'Report added' ? root : page;
    current = copy(x);
    days = '3';
    go('Report details');
  }

  String get back => switch (page) {
    'Same issue?' => 'Report an issue',
    'Report details' => origin,
    'Register' => 'Profile',
    _ => root,
  };
  void next() {
    if (title.text.trim().isEmpty || place.text.trim().isEmpty) {
      message('Add an issue title and a landmark.');
      return;
    }
    matches = d.matches(cat, d.area, place.text);
    if (matches.isEmpty) {
      submit(null);
    } else {
      go('Same issue?');
    }
  }

  void submit(Item? match) => guard(() async {
    final x = match == null
        ? d.make(
            cat,
            d.area,
            place.text.trim(),
            title.text.trim(),
            desc.text.trim(),
            photos,
          )
        : copy(match);
    joined = match != null;
    if (joined) {
      if (!d.join(x, photos, desc.text.trim())) {
        message('You already reported this issue.');
        return;
      }
    } else {
      d.event(x, 'Report sent to the local ${teams[cat]}.');
    }
    await d.commit(x);
    current = x;
    photos = [];
    go('Report added');
  });
  void update(
    String action, {
    String? state,
    String? team,
    bool assign = false,
  }) => guard(() async {
    final x = copy(current!);
    if (state != null) x['state'] = state;
    if (team != null) x['cat'] = team;
    if (assign)
      x['eta'] = DateTime.now()
          .add(Duration(days: int.parse(days)))
          .toString()
          .substring(0, 10);
    if (action == 'Reply' && reply.text.trim().isEmpty) {
      message('Add a message first.');
      return;
    }
    if (proof.isNotEmpty) x['proof'].addAll(proof);
    d.event(
      x,
      action + (reply.text.trim().isEmpty ? '' : ' · ${reply.text.trim()}'),
      escalate: action == 'Delay escalated',
    );
    await d.commit(x);
    current = x;
    go('Report details');
    message('Update saved on this device');
  });
  Widget art({bool strip = false}) => ClipRRect(
    borderRadius: BorderRadius.circular(strip ? 20 : 32),
    child: Image.asset(
      'assets/kallai.png',
      fit: BoxFit.cover,
      width: double.infinity,
      alignment: const Alignment(0, .35),
      height: strip ? 106 : null,
      excludeFromSemantics: true,
    ),
  );
  Widget logo() => InkWell(
    onTap: () => go(root),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/mark.png',
          width: 35,
          height: 35,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 5),
        bold('Naadu', 27),
      ],
    ),
  );
  Widget location() => PopupMenuButton<String>(
    tooltip: 'Choose area',
    initialValue: d.area,
    onSelected: (v) => guard(() async {
      await d.box.put('area', v);
      go(page);
    }),
    itemBuilder: (_) => [
      for (final v in areas) PopupMenuItem(value: v, child: Text(v)),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: const Color(0xffd5cec1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on_outlined, size: 18),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              d.area == 'Kozhikode' ? d.area : '${d.area}, Kozhikode',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down, size: 18),
        ],
      ),
    ),
  );
  Widget header(double width) {
    final unread =
        d.alerts.length > (d.box.get('seen:${d.user}', defaultValue: 0) as int);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (width >= 680)
              logo()
            else
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(fit: BoxFit.scaleDown, child: logo()),
                ),
              ),
            if (width >= 680) ...[const SizedBox(width: 30), location()],
            if (width >= 680) const Spacer(),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => guard(() async {
                await d.box.put('seen:${d.user}', d.alerts.length);
                go('Notifications');
              }),
              icon: Badge(
                isLabelVisible: unread,
                child: const Icon(Icons.notifications_outlined, size: 27),
              ),
            ),
            IconButton(
              tooltip: 'Profile',
              onPressed: () => go('Profile'),
              icon: CircleAvatar(
                backgroundColor: green,
                radius: 19,
                child: bold(
                  d.user.characters.first.toUpperCase(),
                  16,
                  Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (width < 680 && (page == 'Home' || page == 'Report an issue')) ...[
          const SizedBox(height: 10),
          location(),
        ],
      ],
    );
  }

  Widget home(double w) {
    final wide = w >= 810, hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'morning'
        : hour < 17
        ? 'afternoon'
        : 'evening';
    final action = SizedBox(
      height: 60,
      child: btn('Report an issue', start, Icons.photo_camera_outlined),
    );
    final hello = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              hour >= 18 ? Icons.dark_mode_outlined : Icons.wb_sunny_rounded,
              color: Colors.orange,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Good $greeting, ${d.user}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        gap,
        bold(
          'Make ${d.area}\nbetter.',
          wide ? (w * .059).clamp(44, 92) : (w * .124).clamp(32, 60),
        ),
        if (wide) ...[space, action],
      ],
    );
    if (!wide)
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hello,
          gap,
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (MediaQuery.sizeOf(context).height * .44).clamp(
                215,
                520,
              ),
            ),
            child: AspectRatio(aspectRatio: 1.25, child: art()),
          ),
          gap,
          action,
        ],
      );
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xfffff6e9),
        borderRadius: BorderRadius.circular(34),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            flex: 43,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w * .025, vertical: 40),
              child: hello,
            ),
          ),
          Expanded(
            flex: 57,
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [Colors.transparent, Colors.black],
                stops: [0, .23],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: AspectRatio(aspectRatio: 1.25, child: art()),
            ),
          ),
        ],
      ),
    );
  }

  Widget form(double w) {
    final gallery = PhotoPanel(
      key: ValueKey(photoVersion),
      paths: photos,
      box: d.box,
      onBusy: (v) {
        if (mounted) setState(() => busy = v);
      },
    );
    final inputs = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        select(
          'Category',
          cat,
          teams.keys.toList(),
          (v) => setState(() => cat = v),
        ),
        gap,
        field('Street or landmark', place),
        gap,
        field('Issue title', title),
        gap,
        field('Description (optional)', desc, lines: 3),
        gap,
        detail('${teams[cat]} · ${d.area} · Local demo'),
        gap,
        btn('Continue', next),
      ],
    );
    if (w >= 800)
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: gallery),
          const SizedBox(width: 36),
          Expanded(child: inputs),
        ],
      );
    return Column(children: [gallery, space, inputs]);
  }

  Widget summary(Item x, {bool photo = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (photo && x['photos'].isNotEmpty)
        PhotoView(d.box, List<String>.from(x['photos'])),
      bold(x['title'], 22),
      const SizedBox(height: 6),
      detail('${x["place"]} · ${x["area"]} · ${tag(x)}'),
      gap,
      Wrap(
        spacing: 9,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          pill(label(x)),
          pill(x['state']),
          detail(
            '${x["people"].length} reporter${x["people"].length == 1 ? "" : "s"}',
          ),
        ],
      ),
    ],
  );
  Widget similar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      detail(
        'Open reports in ${d.area} · $cat. Join only if this is the same problem.',
      ),
      gap,
      for (final x in matches)
        card([
          summary(x, photo: true),
          gap,
          if (x['people'].contains(d.user))
            OutlinedButton(
              onPressed: () => view(x),
              child: const Text('Already reported · View updates'),
            )
          else
            btn('Report same issue', () => submit(x), Icons.group_add_outlined),
        ]),
      OutlinedButton(
        onPressed: () => submit(null),
        child: const Text('Different issue · Submit separately'),
      ),
    ],
  );
  Widget success() => Column(
    children: [
      Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.check_circle_rounded, size: 86, color: green),
          Lottie.asset(
            'assets/celebrate.json',
            width: 195,
            height: 195,
            repeat: false,
          ),
        ],
      ),
      bold('Report added', 34),
      gap,
      detail(
        joined
            ? 'Your report has been linked to ${tag(current!)}.'
            : 'Saved on this device.',
      ),
      gap,
      card([summary(current!)]),
      btn('Back to home', () => go(root), Icons.home_outlined),
      TextButton(
        onPressed: () => view(current!),
        child: const Text('View report'),
      ),
    ],
  );
  Widget details() {
    final x = current!,
        s = x['state'],
        manager = d.role == 'Manager' || d.role == 'Admin',
        worker = d.role == 'Employee',
        owner = d.citizen && x['people'].contains(d.user);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card([
          summary(x, photo: true),
          gap,
          detail(x['description']),
          detail(
            '${teams[x["cat"]]} · ${x["eta"] == "" ? "Awaiting estimate" : "Target ${x['eta']}"}',
          ),
        ]),
        if (x['proof'].isNotEmpty)
          card([
            bold('Repair photos'),
            gap,
            PhotoView(d.box, List<String>.from(x['proof'])),
          ]),
        if (active(x) && (owner || manager || worker))
          card([
            field('Message or progress note', reply, lines: 2),
            gap,
            if (manager) ...[
              select(
                'Responsible team',
                x['cat'],
                teams.keys.toList(),
                (v) => update(
                  'Transferred to ${teams[v]}',
                  team: v,
                  state: 'Submitted',
                ),
              ),
              gap,
              select('Repair time in days', days, [
                '1',
                '2',
                '3',
                '5',
                '7',
                '14',
                '30',
              ], (v) => setState(() => days = v)),
              gap,
              btn(
                'Assign field team',
                () => update(
                  'Assigned · $days days',
                  state: 'Assigned',
                  assign: true,
                ),
                Icons.assignment_outlined,
              ),
            ],
            if (worker && s == 'Assigned')
              btn(
                'Start work',
                () => update('Work started', state: 'In progress'),
              ),
            if (worker && s == 'In progress') ...[
              PhotoPanel(
                box: d.box,
                paths: proof,
                onBusy: (b) {
                  if (mounted) setState(() => busy = b);
                },
              ),
              gap,
              btn(
                'Report fixed',
                () => update(
                  'Repair complete · please verify',
                  state: 'Check repair',
                ),
              ),
            ],
            if (owner && s == 'Check repair') ...[
              btn(
                'Confirm fixed',
                () => update('Repair confirmed', state: 'Closed'),
                Icons.done,
              ),
              TextButton(
                onPressed: () => update('Issue reopened', state: 'Reopened'),
                child: const Text('Still unresolved'),
              ),
            ],
            if (owner && s != 'Check repair')
              TextButton(
                onPressed: () => update('Delay escalated'),
                child: const Text('Escalate delay'),
              ),
            OutlinedButton(
              onPressed: () => update('Reply'),
              child: const Text('Send message'),
            ),
          ]),
        bold('Activity'),
        gap,
        for (final e in (x['log'] as List).reversed)
          card([
            detail('${e["time"]} · ${e["by"]}'),
            Text(e['text'], style: const TextStyle(fontSize: 17)),
          ]),
      ],
    );
  }

  Widget inbox() {
    final items = d.reports
        .where(
          (x) => d.citizen
              ? x['people'].contains(d.user)
              : d.assigned(x) &&
                    (d.role != 'Employee' ||
                        ['Assigned', 'In progress'].contains(x['state'])),
        )
        .toList();
    items.sort(
      (a, b) => ((active(b) ? b['people'].length : 0) as int).compareTo(
        active(a) ? a['people'].length : 0,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!d.citizen) ...[detail('${d.user} · ${d.role} · Local demo'), gap],
        if (d.role == 'Admin') ...[
          bold('Staff approvals'),
          gap,
          for (final p
              in d.getList('users').where((p) => p['status'] == 'Pending'))
            card([
              bold(p['name']),
              detail(
                '${p["role"]} · ${p["team"]} · ${p["area"]} · ${p["ref"]}',
              ),
              gap,
              Wrap(
                children: [
                  btn('Approve', () => review(p, 'Approved')),
                  TextButton(
                    onPressed: () => review(p, 'Rejected'),
                    child: const Text('Reject'),
                  ),
                ],
              ),
            ]),
          bold('All complaints'),
          gap,
        ],
        if (items.isEmpty) card([detail('No reports here yet.')]),
        for (final x in items)
          card([
            summary(x),
            TextButton(
              onPressed: () => view(x),
              child: const Text('View report'),
            ),
          ]),
      ],
    );
  }

  void review(Item p, String status) => guard(() async {
    final list = d.getList('users');
    list.firstWhere((u) => u['name'] == p['name'])['status'] = status;
    await d.box.put('users', jsonEncode(list));
    message(status);
  });
  Widget alerts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (d.alerts.isEmpty) detail('No new updates.'),
      for (final n in d.alerts)
        card([
          detail('${n["time"]} · ${tag(n["item"])}'),
          bold(n['item']['title']),
          gap,
          Text(n['text']),
          TextButton(
            onPressed: () => view(n['item']),
            child: const Text('View report'),
          ),
        ]),
    ],
  );
  Widget profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      card([
        bold(d.user, 26),
        detail('${d.role} · ${d.area}'),
        gap,
        btn(
          d.citizen ? 'My reports' : 'Inbox',
          () => go(d.citizen ? 'My reports' : 'Inbox'),
          Icons.receipt_long_outlined,
        ),
        gap,
        OutlinedButton(
          onPressed: () => go('Register'),
          child: const Text('Register locally'),
        ),
      ]),
      card([
        bold('Demo profiles'),
        gap,
        detail('All roles share this device. Use sample information only.'),
        gap,
        select(
          'Switch profile',
          d.user,
          [
            for (final p in d.users)
              if (p['status'] == 'Approved') p['name'] as String,
          ],
          (v) => guard(() async {
            await d.box.put('user', v);
            go(root);
          }),
        ),
        for (final p in d.getList('users'))
          if (p['status'] != 'Approved')
            detail('${p["name"]} · ${p["status"]}'),
      ]),
    ],
  );
  Widget register() => card([
    field('Display name', name),
    gap,
    location(),
    gap,
    select('Role', regRole, [
      'Citizen',
      'Manager',
      'Employee',
    ], (v) => setState(() => regRole = v)),
    gap,
    if (regRole != 'Citizen') ...[
      select(
        'Department',
        regCat,
        teams.keys.toList(),
        (v) => setState(() => regCat = v),
      ),
      gap,
      field('Demo staff reference', ref),
      gap,
      detail('Admin approval required.'),
      gap,
    ],
    btn(
      'Register',
      () => guard(() async {
        final n = name.text.trim(), citizen = regRole == 'Citizen';
        if (n.isEmpty ||
            d.users.any((p) => norm(p['name']) == norm(n)) ||
            (!citizen && ref.text.trim().isEmpty)) {
          message('Choose a unique name and fill required fields.');
          return;
        }
        final list = d.getList('users')
          ..add({
            'name': n,
            'role': regRole,
            'area': d.area,
            'team': citizen ? 'All' : regCat,
            'status': citizen ? 'Approved' : 'Pending',
            'ref': citizen ? '' : ref.text.trim(),
          });
        await d.box.put('users', jsonEncode(list));
        if (citizen) await d.box.put('user', n);
        name.clear();
        ref.clear();
        go('Profile');
        message(citizen ? 'Profile ready' : 'Waiting for local admin review');
      }),
    ),
  ]);
  Widget content(double w) => switch (page) {
    'Home' => home(w),
    'Report an issue' => form(w),
    'Same issue?' => similar(),
    'Report added' => success(),
    'Profile' => profile(),
    'Register' => register(),
    'Notifications' => alerts(),
    'Report details' => details(),
    _ => inbox(),
  };
  @override
  Widget build(BuildContext context) {
    final landing = page == 'Home';
    return PopScope(
      canPop: page == root && !busy,
      onPopInvokedWithResult: (p, r) {
        if (!p && !busy) go(back);
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              AbsorbPointer(
                absorbing: busy,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 920;
                    final pad = wide ? 42.0 : 18.0;
                    return SingleChildScrollView(
                      controller: scroll,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: landing
                                ? 1760
                                : page == 'Report an issue'
                                ? 1200
                                : 820,
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              pad,
                              wide ? 28 : 12,
                              pad,
                              28,
                            ),
                            child: LayoutBuilder(
                              builder: (ctx, box) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    header(box.maxWidth),
                                    space,
                                    if (!landing && page != root)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: () => go(back),
                                          icon: const Icon(Icons.arrow_back),
                                          label: const Text('Back'),
                                        ),
                                      ),
                                    if (!landing && page != 'Report added') ...[
                                      bold(page, wide ? 42 : 32),
                                      space,
                                    ],
                                    if (landing)
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: (c.maxHeight - 200).clamp(
                                            0,
                                            1500,
                                          ),
                                        ),
                                        child: Center(
                                          child: content(box.maxWidth),
                                        ),
                                      )
                                    else
                                      content(box.maxWidth),
                                    if (!landing) ...[
                                      space,
                                      art(strip: true),
                                      gap,
                                      Center(
                                        child: detail(
                                          'Local demo · No reports sent to authorities',
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
