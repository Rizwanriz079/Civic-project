import 'package:url_launcher/url_launcher.dart';
import 'voice.dart';

import 'package:material_ui/material_ui.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:lottie/lottie.dart';

import 'desk.dart';
import 'photos.dart';
part 'access.dart';

const pine = Color(0xff0e271e),
    green = Color(0xff005753),
    paper = Color(0xfffff9ef),
    mint = Color(0xffe2f4e9);
const gap = SizedBox(height: 16), space = SizedBox(height: 26);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    final desk = Desk(await Hive.openBox('naadu_workspace_v2'));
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
    home: Entrance(desk),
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
  final VoidCallback signedOut;
  const Shell(this.desk, this.signedOut, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Desk get d => widget.desk;
  String page = 'Home', cat = 'Roads', days = '3', origin = 'Home';
  final title = TextEditingController(),
      place = TextEditingController(),
      desc = TextEditingController(),
      pin = TextEditingController(),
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
    for (final c in [title, place, desc, pin, reply]) {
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
    } on FormatException catch (e) {
      message(e.message);
    } catch (e) {
      message('Could not save locally. Check available storage and retry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void start() {
    title.clear();
    pin.clear();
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

    _ => root,
  };
  void next() {
    if (title.text.trim().isEmpty || place.text.trim().isEmpty) {
      message('Add an issue title and a landmark.');
      return;
    }
    if (pin.text.trim().isNotEmpty && !validMap(pin.text.trim())) {
      message('Paste a Google Maps share link or leave the pin empty.');
      return;
    }
    if (d.managers(cat, d.area).isEmpty) {
      message('No $cat manager for ${d.area}. Select an area with a manager.');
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
      x['map'] = pin.text.trim();
      d.event(x, 'Delivered to ${teams[cat]} · ${d.area}');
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
    if (action == 'Photos reviewed') x['verified'] = true;
    if ((assign ||
            action == 'Work started' ||
            action.startsWith('Repair complete')) &&
        x['photos'].isNotEmpty &&
        x['verified'] != true) {
      message('Review the submitted photos first.');
      return;
    }
    if (action == 'Original evidence requested') x['verified'] = false;
    if (action == 'Replacement photos') {
      if (proof.isEmpty) {
        message('Attach an original photo.');
        return;
      }
      x['photos'] = List<String>.from(proof);
      proof = [];
      x['verified'] = false;
    }
    if (state != null) x['state'] = state;
    if (team != null) {
      x['cat'] = team;
      x['eta'] = '';
    }
    if (assign &&
        !d.users.any(
          (p) => p['role'] == 'Employee' && d.covers(p, x['cat'], x['area']),
        )) {
      message('Approve a field employee for this service before assigning.');
      return;
    }
    if (assign ||
        (action == 'Work started' && d.role == 'Manager' && x['eta'] == ''))
      x['eta'] = DateTime.now()
          .add(Duration(days: int.parse(days)))
          .toString()
          .substring(0, 10);
    if (action == 'Reply' && reply.text.trim().isEmpty) {
      message('Add a message first.');
      return;
    }
    if (proof.isNotEmpty && action.startsWith('Repair complete'))
      x['proof'].addAll(proof);
    d.event(
      x,
      action + (reply.text.trim().isEmpty ? '' : ' · ${reply.text.trim()}'),
      escalate: action == 'Delay escalated',
    );
    await d.commit(x);
    current = x;
    go('Report details');
    message('Update saved');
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
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            'assets/mark.png',
            width: 35,
            height: 35,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 5),
        bold('Naadu', 27),
      ],
    ),
  );
  bool validMap(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.userInfo.isEmpty &&
        uri.path.length > 1 &&
        (['maps.app.goo.gl', 'maps.google.com'].contains(uri.host) ||
            ([
                  'www.google.com',
                  'google.com',
                  'www.google.co.in',
                  'google.co.in',
                ].contains(uri.host) &&
                uri.path.startsWith('/maps')));
  }

  Future<void> openMap(String link) async {
    try {
      if (validMap(link) &&
          await launchUrl(
            Uri.parse(link),
            mode: LaunchMode.externalApplication,
          ))
        return;
    } catch (_) {}
    message('Unable to open Google Maps.');
  }

  Widget mapTools() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        icon: const Icon(Icons.map_outlined),
        onPressed: () => openMap(
          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(place.text + " " + d.area)}',
        ),
        label: const Text('Choose in Google Maps'),
      ),
      detail('Drop a pin, choose Share → Copy link, then paste below.'),
      gap,
      field('Google Maps link (optional)', pin),
    ],
  );
  Widget location() => !d.citizen
      ? pill(d.area)
      : PopupMenuButton<String>(
          tooltip: 'Choose area',
          initialValue: d.area,
          onSelected: (v) => guard(() async {
            await d.box.put('area:${d.user}', v);
            go(page == 'Same issue?' ? 'Report an issue' : page);
          }),
          itemBuilder: (_) => [
            for (final v in d.areas) PopupMenuItem(value: v, child: Text(v)),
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
                    d.area,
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
        d.pending.isNotEmpty ||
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
            if (width >= 680 &&
                (page == root || page == 'Report an issue')) ...[
              const SizedBox(width: 18),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * .32),
                child: location(),
              ),
            ],
            if (width >= 680) const Spacer(),
            if (width > 760 && d.citizen)
              TextButton.icon(
                onPressed: () => go('My reports'),
                icon: const Icon(Icons.article_outlined),
                label: const Text('My reports'),
              ),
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
        if (width < 680 && (page == root || page == 'Report an issue')) ...[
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
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final t in teams.keys)
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(
                  t == 'Roads'
                      ? Icons.add_road
                      : t == 'Water'
                      ? Icons.water_drop_outlined
                      : Icons.directions_bus_outlined,
                  size: 18,
                  color: cat == t ? Colors.white : green,
                ),
                selectedColor: green,
                label: Text(
                  t,
                  style: TextStyle(color: cat == t ? Colors.white : pine),
                ),
                selected: cat == t,
                onSelected: (_) => setState(() => cat = t),
              ),
          ],
        ),
        gap,
        field('Street or landmark', place),
        mapTools(),
        gap,
        field('Issue title', title),
        gap,
        field('Description (optional)', desc, lines: 3),
        Dictate(desc),
        gap,
        detail(
          d.managers(cat, d.area).isEmpty
              ? 'No manager available for this service.'
              : 'To · ${teams[cat]}  /  ${d.area}',
        ),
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
            : 'Delivered to the manager inbox.',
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
        manager = d.role == 'Manager' && d.assigned(x),
        worker = d.role == 'Employee',
        owner = d.citizen && x['people'].contains(d.user);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card([
          summary(x, photo: true),
          gap,
          detail(x['description']),
          if ((x['map'] ?? '') != '')
            OutlinedButton.icon(
              icon: const Icon(Icons.pin_drop_outlined),
              onPressed: () => openMap(x['map']),
              label: const Text('View Google Maps pin'),
            ),
          if (manager && x['photos'].isNotEmpty && x['verified'] != true)
            detail(
              'Check the photos against the reported location before assigning work.',
            ),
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
            Dictate(reply),
            gap,
            if (manager && x['photos'].isNotEmpty && x['verified'] != true) ...[
              btn(
                'Confirm photo review',
                () => update('Photos reviewed'),
                Icons.fact_check_outlined,
              ),
              TextButton(
                onPressed: () => update(
                  'Original evidence requested',
                  state: 'Evidence requested',
                ),
                child: const Text('Request original evidence'),
              ),
            ],
            if (owner && s == 'Evidence requested') ...[
              PhotoPanel(
                box: d.box,
                paths: proof,
                onBusy: (v) {
                  if (mounted) setState(() => busy = v);
                },
              ),
              gap,
              btn(
                'Send replacement',
                () => update('Replacement photos', state: 'Submitted'),
              ),
            ],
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
            if ((worker || manager) &&
                (s == 'Assigned' ||
                    manager && ['Submitted', 'Reopened'].contains(s)))
              btn(
                'Start work',
                () => update('Work started', state: 'In progress'),
              ),
            if ((worker || manager) && s == 'In progress') ...[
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
        if (!d.citizen) ...[
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              image: const DecorationImage(
                image: AssetImage('assets/kallai.png'),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Color(0xb0003029),
                  BlendMode.srcOver,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bold('${d.user} · ${d.role}', 22, Colors.white),
                gap,
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (final t in teams.keys)
                      Chip(
                        label: Text(
                          '$t  ${items.where((x) => active(x) && x["cat"] == t).length}',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          space,
        ],
        if (d.owner && d.pending.isNotEmpty) ...[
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
          bold('Inbox'),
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
    await d.review(p, status);
    message(status);
  });
  Widget alerts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (d.pending.isNotEmpty)
        card([
          bold('Staff awaiting approval'),
          detail('${d.pending.length} requests'),
          TextButton(
            onPressed: () => go('Inbox'),
            child: const Text('Review requests'),
          ),
        ]),
      if (d.alerts.isEmpty && d.pending.isEmpty) detail('No new updates.'),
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
  Widget profile() => card([
    bold(d.user, 26),
    detail(d.profile['email']),
    gap,
    detail('${d.role} · ${d.area}'),
    if (!d.citizen) detail(d.profile['team']),
    space,
    btn(
      d.citizen ? 'My reports' : 'Inbox',
      () => go(d.citizen ? 'My reports' : 'Inbox'),
      Icons.receipt_long_outlined,
    ),
    gap,
    OutlinedButton.icon(
      onPressed: () => guard(() async {
        await d.logout();
        widget.signedOut();
      }),
      icon: const Icon(Icons.logout),
      label: const Text('Sign out'),
    ),
    gap,
    detail('Sign out to create another account on this device.'),
  ]);
  Widget content(double w) => switch (page) {
    'Home' => home(w),
    'Report an issue' => form(w),
    'Same issue?' => similar(),
    'Report added' => success(),
    'Profile' => profile(),

    'Notifications' => alerts(),
    'Report details' => details(),
    _ => inbox(),
  };
  @override
  Widget build(BuildContext context) {
    if (!d.signedIn) return const SizedBox.shrink();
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
              if (MediaQuery.sizeOf(context).width < 800)
                Positioned.fill(
                  child: Opacity(
                    opacity: .095,
                    child: Image.asset('assets/kallai.png', fit: BoxFit.cover),
                  ),
                ),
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
