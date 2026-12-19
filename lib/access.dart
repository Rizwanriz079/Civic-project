part of 'main.dart';

class Entrance extends StatefulWidget {
  final Desk desk;
  const Entrance(this.desk, {super.key});
  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> {
  Desk get d => widget.desk;
  bool splash = true, login = false, working = false, hidden = true;
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      area = TextEditingController();
  String role = 'Citizen', team = allTeams, msg = '', selected = '';
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => splash = false);
    });
  }

  @override
  void dispose() {
    for (final c in [email, password, name, area]) {
      c.dispose();
    }
    super.dispose();
  }

  void reset(bool signin) {
    email.clear();
    password.clear();
    name.clear();
    area.clear();
    setState(() {
      role = 'Citizen';
      selected = '';
      login = signin;
      msg = '';
      hidden = true;
      team = allTeams;
    });
  }

  Future<void> submit() async {
    if (working) return;
    setState(() {
      working = true;
      msg = '';
    });
    try {
      if (login) {
        await d.login(email.text.trim(), password.text);
      } else {
        final r = d.users.isEmpty ? 'Manager' : role;
        await d.create(
          name.text.trim(),
          email.text.trim(),
          password.text,
          r,
          r == 'Manager'
              ? area.text.trim()
              : selected.isEmpty
              ? d.areas.first
              : selected,
          team,
        );
      }
      if (!mounted) return;
      reset(true);
      if (!d.signedIn)
        msg = 'Your staff account is waiting for the first manager’s approval.';
    } on FormatException catch (e) {
      msg = e.message;
    } catch (_) {
      msg = 'Could not save your account. Please check available storage.';
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = d.users.isEmpty, manager = first || role == 'Manager';
    if (!splash && d.signedIn)
      return Shell(d, () => reset(true), key: ValueKey(d.user));
    if (splash)
      return Scaffold(
        backgroundColor: const Color(0xff004c4d),
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .72, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/mark.png', width: 112),
                bold('Naadu', 42, Colors.white),
              ],
            ),
          ),
        ),
      );
    final logo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset('assets/mark.png', width: 44, height: 44),
        ),
        const SizedBox(width: 10),
        bold('Naadu', 30),
      ],
    );
    final form = AbsorbPointer(
      absorbing: working,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          bold(login ? 'Welcome back' : 'Create account', 34),
          const SizedBox(height: 6),
          detail(
            login
                ? 'Sign in to your neighbourhood.'
                : first
                ? 'Start with your manager account. Choose the area and services you look after.'
                : 'Choose how you’ll use Naadu.',
          ),
          space,
          if (!login) ...[
            if (!first) ...[
              select('Account type', role, [
                'Citizen',
                'Manager',
                'Employee',
              ], (v) => setState(() => role = v)),
              gap,
            ],
            field('Display name', name),
            gap,
            if (manager)
              field('Service area', area)
            else
              select(
                'Area',
                selected.isEmpty ? d.areas.first : selected,
                d.areas,
                (v) => setState(() => selected = v),
              ),
            gap,
            if (manager || role == 'Employee') ...[
              select('Department', team, [
                allTeams,
                ...teams.keys,
              ], (v) => setState(() => team = v)),
              gap,
            ],
            if (!first && role != 'Citizen') ...[
              detail('Staff accounts need approval.'),
              gap,
            ],
          ],
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),
          gap,
          TextField(
            controller: password,
            obscureText: hidden,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: login ? null : 'At least 8 characters',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: 'Show or hide password',
                onPressed: () => setState(() => hidden = !hidden),
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (msg.isNotEmpty) ...[
            gap,
            Text(msg, style: TextStyle(color: Colors.brown.shade800)),
          ],
          space,
          if (working)
            const LinearProgressIndicator()
          else
            btn(login ? 'Sign in' : 'Create account', submit),
          if (!first)
            TextButton(
              onPressed: () => reset(!login),
              child: Text(
                login ? 'Create account' : 'Already have an account? Sign in',
              ),
            ),
          gap,
          Center(child: detail('Accounts and reports stay on this device.')),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 860;
            final panel = Container(
              padding: EdgeInsets.all(wide ? 34 : 22),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .96),
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1300312d),
                    blurRadius: 38,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: form,
            );
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 1330,
                    minHeight: c.maxHeight,
                  ),
                  child: wide
                      ? Padding(
                          padding: const EdgeInsets.all(42),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    logo,
                                    space,
                                    bold(
                                      'Our streets.\nOur shared home.',
                                      (c.maxWidth * .044).clamp(36, 62),
                                    ),
                                    space,
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(32),
                                      child: Image.asset(
                                        'assets/kallai.png',
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        height: 355,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 50),
                              Expanded(flex: 5, child: panel),
                            ],
                          ),
                        )
                      : Stack(
                          children: [
                            Positioned.fill(
                              child: Image.asset(
                                'assets/kallai.png',
                                alignment: Alignment.topCenter,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      paper,
                                      Colors.transparent,
                                      Color(0xDDfff9ef),
                                    ],
                                    stops: [0, .32, 1],
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 24,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 510,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      logo,
                                      const SizedBox(height: 85),
                                      panel,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
