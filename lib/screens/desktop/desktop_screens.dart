import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../services/supabase_config.dart';
import '../staff/station_screen.dart';
import '../auth/login_screen.dart';
import '../../state/app_state.dart';
import '../admin/admin_rules_screen.dart';
import '../admin/print_screens.dart';

// ---------- shared desktop widgets ----------
class DeskButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool primary;
  final bool fill;
  const DeskButton(this.label,
      {super.key,
      this.icon,
      this.onTap,
      this.primary = false,
      this.fill = false});
  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : C.ink;
    return Material(
      color: primary ? C.primary : C.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: primary ? BorderSide.none : BorderSide(color: C.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 8)
                ],
                Text(label, style: ts(14, w: FontWeight.w500, color: fg)),
              ]),
        ),
      ),
    );
  }
}

class DeskPage extends StatelessWidget {
  final String title;
  final String sub;
  final List<Widget> actions;
  final List<Widget> children;
  const DeskPage(
      {super.key,
      required this.title,
      required this.sub,
      this.actions = const [],
      required this.children});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ts(24, w: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(sub, style: ts(13, color: C.muted)),
                  ]),
            ),
            Wrap(spacing: 10, children: actions),
          ]),
          const SizedBox(height: 20),
          ...gap(children, 20),
        ]),
      );
}

class DeskRow {
  final List<Widget> cells;
  final Color? bg;
  const DeskRow(this.cells, {this.bg});
}

Widget cellText(String s, {Color? c, bool bold = false}) => Text(s,
    style:
        ts(13, w: bold ? FontWeight.w500 : FontWeight.w400, color: c ?? C.ink));

class DeskTable extends StatelessWidget {
  final List<String> heads;
  final List<int> flex;
  final List<DeskRow> rows;
  const DeskTable(
      {super.key, required this.heads, required this.flex, required this.rows});

  Widget _row(List<Widget> cells,
          {Color? bg, bool head = false, bool last = false}) =>
      Container(
        constraints: BoxConstraints(minHeight: head ? 40 : 48),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: bg ?? (head ? C.surface : C.bg),
          border: last ? null : Border(bottom: BorderSide(color: C.line)),
        ),
        child: Row(children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: flex[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(alignment: Alignment.centerLeft, child: cells[i]),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            border: Border.all(color: C.line),
            borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, c) {
            final minW = heads.length * 160.0;
            final tableW = c.maxWidth < minW ? minW : c.maxWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableW,
                child: Column(children: [
                  _row([
                    for (final h in heads)
                      Text(h, style: ts(13, color: C.muted))
                  ], head: true),
                  for (var i = 0; i < rows.length; i++)
                    _row(rows[i].cells,
                        bg: rows[i].bg, last: i == rows.length - 1),
                ]),
              ),
            );
          },
        ),
      );
}

/// Status chip for desktop tables. Each status has an icon as well as a
/// colour, so meaning is not shown by colour alone (FR-09, NFR-04).
Widget statusPill(String s) {
  final label = tr(s);
  switch (s) {
    case 'Late':
      return _IconPill(label, Icons.schedule, fg: C.red, bg: C.redBg);
    case 'Left early':
      return _IconPill(label, Icons.logout, fg: C.red, bg: C.redBg);
    case 'On time':
    case 'Active':
      return _IconPill(label, Icons.check_circle_outline,
          fg: C.green, bg: C.greenBg);
    case 'Invited':
      return _IconPill(label, Icons.mail_outline, fg: C.amber, bg: C.amberBg);
    default:
      return _IconPill(label, Icons.remove_circle_outline,
          fg: C.muted, bg: C.surface);
  }
}

/// Pill with a leading icon; same size and shape as the shared [Pill].
class _IconPill extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color fg, bg;
  const _IconPill(this.text, this.icon, {required this.fg, required this.bg});
  @override
  // Screen readers read the pill as one label, e.g. "Status: Late" (D-21).
  Widget build(BuildContext context) => Semantics(
        label: 'Status: $text',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(12, w: FontWeight.w500, color: fg),
              ),
            ),
          ]),
        ),
      );
}

InputDecoration searchDec([String? hint]) => InputDecoration(
      hintText: hint ?? tr('Search teachers'),
      hintStyle: ts(14, color: C.hint),
      prefixIcon: Icon(Icons.search, size: 16, color: C.muted),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: C.field)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: C.blue)),
    );

BoxDecoration cardDeco() => BoxDecoration(
    color: C.bg,
    border: Border.all(color: C.line),
    borderRadius: BorderRadius.circular(12));

class _DeskLanguageButton extends StatelessWidget {
  const _DeskLanguageButton();

  static const _languages = [
    ('English', 'English'),
    ('Bahasa Melayu', 'Malay'),
    ('中文', 'Chinese (Simplified)'),
    ('தமிழ்', 'Tamil'),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => PopupMenuButton<String>(
          tooltip: tr('Language'),
          onSelected: (lang) {
            app.setLanguage(lang);
            toast(context, trArgs('Language set to {lang}', {'lang': lang}));
          },
          itemBuilder: (_) => [
            for (final lang in _languages)
              PopupMenuItem<String>(
                value: lang.$1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (app.language == lang.$1)
                      Icon(Icons.check, size: 16, color: C.blue)
                    else
                      const SizedBox(width: 16),
                    const SizedBox(width: 8),
                    Text('${lang.$1} (${lang.$2})', style: ts(13)),
                  ],
                ),
              ),
          ],
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: C.bg,
              border: Border.all(color: C.line),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.language, size: 16, color: C.ink),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  app.language,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(12, w: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down, size: 16, color: C.muted),
            ]),
          ),
        ),
      );
}

// ---------- login ----------

class DesktopLogin extends StatefulWidget {
  const DesktopLogin({super.key});
  @override
  State<DesktopLogin> createState() => _DesktopLoginState();
}

class _DesktopLoginState extends State<DesktopLogin> {
  final _formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final pass = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  InputDecoration _dec(String h) => InputDecoration(
        hintText: h,
        hintStyle: ts(14, color: C.hint),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: C.field)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: C.blue)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: C.red)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: C.red)),
      );

  String? _validateEmail(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) {
      return tr('Please enter your school email');
    }
    final emailRegex = RegExp(r'^[\w.-]+@[\w.-]+\.\w{2,}$');
    if (!emailRegex.hasMatch(value)) {
      return tr('Enter a valid email format (e.g. name@school.edu.my)');
    }
    return null;
  }

  String? _validatePassword(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return tr('Please enter your password');
    if (value.length < 8) return tr('Password must be at least 8 characters');
    return null;
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate() || _loading) return;

    if (SupabaseConfig.isConfigured) {
      setState(() => _loading = true);
      final ok = await app.signInWithSupabase(
        email: email.text,
        password: pass.text,
        fallbackRole: UserRole.admin,
      );
      if (!mounted) return;
      setState(() => _loading = false);
      if (!ok) {
        toast(context, tr('Invalid administrator credentials'));
        return;
      }
      if (!app.isAdmin) {
        await app.signOutSupabase();
        if (!mounted) return;
        toast(context,
            tr('Administrator account required for desktop dashboard'));
        return;
      }
    } else {
      app.setRole(UserRole.admin);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DesktopShell()));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Scaffold(
          backgroundColor: C.surface,
          body: Stack(children: [
            const Positioned(
              top: 12,
              right: 12,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DeskLanguageButton(),
                  SizedBox(width: 8),
                  ThemeIconButton(),
                ],
              ),
            ),
            Center(
              child: SingleChildScrollView(
                child: Container(
                  width: 440,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                      color: C.bg,
                      border: Border.all(color: C.line),
                      borderRadius: BorderRadius.circular(16)),
                  child: Form(
                    key: _formKey,
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                  color: C.blueBg,
                                  borderRadius: BorderRadius.circular(14)),
                              child: Icon(Icons.qr_code_2,
                                  size: 32, color: C.blue),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                              child: Text(tr('EduSync admin'),
                                  style: ts(22, w: FontWeight.w600))),
                          const SizedBox(height: 14),
                          Center(
                              child: Text(
                                  tr('Sign in to monitor teacher attendance'),
                                  style: ts(13, color: C.muted))),
                          const SizedBox(height: 14),
                          TextFormField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              validator: _validateEmail,
                              decoration: _dec('name@school.edu.my')),
                          const SizedBox(height: 14),
                          TextFormField(
                              controller: pass,
                              obscureText: true,
                              validator: _validatePassword,
                              decoration: _dec(tr('Password'))),
                          const SizedBox(height: 14),
                          DeskButton(
                            tr(_loading ? 'Signing in...' : 'Sign in'),
                            primary: true,
                            fill: true,
                            onTap: _loading ? null : _signIn,
                          ),
                          const SizedBox(height: 14),
                          Center(
                              child: Text(
                                  tr('Only authorised school staff can sign in.'),
                                  style: ts(12, color: C.hint))),
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: () {
                                phoneMode.value = true;
                                Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()));
                              },
                              child: Text(tr('Teacher? Open the phone view'),
                                  style: ts(13,
                                      w: FontWeight.w500, color: C.blue)),
                            ),
                          ),
                        ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

// ---------- shell ----------

class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key});
  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  int i = 0;

  Widget _nav(int idx, IconData icon, String label) {
    final sel = i == idx;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: sel ? C.blueBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => i = idx),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Icon(icon, size: 18, color: sel ? C.blue : C.muted),
              const SizedBox(width: 10),
              Text(label,
                  style: ts(14,
                      w: sel ? FontWeight.w500 : FontWeight.w400,
                      color: sel ? C.blue : C.muted)),
            ]),
          ),
        ),
      ),
    );
  }

  /// Sidebar link that opens a full page instead of switching tabs.
  /// Used for Attendance rules (FR-07), which is shared with the phone UI.
  Widget _link(IconData icon, String label, Widget page) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ColoredBox(
                    color: C.surface,
                    child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: page),
                    ),
                  ))),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Icon(icon, size: 18, color: C.muted),
              const SizedBox(width: 10),
              Text(label, style: ts(14, color: C.muted)),
            ]),
          ),
        ),
      );

  Widget _sidebar() => Container(
        width: 240,
        decoration: BoxDecoration(
            color: C.surface, border: Border(right: BorderSide(color: C.line))),
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 0, 24),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                    color: C.blueBg, borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.qr_code_2, size: 20, color: C.blue),
              ),
              const SizedBox(width: 10),
              Text('EduSync', style: ts(15, w: FontWeight.w500)),
            ]),
          ),
          _nav(0, Icons.grid_view, tr('Dashboard')),
          _nav(1, Icons.description_outlined, tr('Reports')),
          _nav(2, Icons.auto_awesome, tr('AI summary')),
          _nav(3, Icons.group_outlined, tr('Teachers')),
          _nav(4, Icons.support_agent_outlined, tr('Support staff')),
          _link(Icons.rule, tr('Attendance rules'), const AdminRulesScreen()),
          const Spacer(),
          const Row(
            children: [
              Expanded(child: _DeskLanguageButton()),
              SizedBox(width: 6),
              ThemeIconButton(),
            ],
          ),
          const SizedBox(height: 8),
          PopupMenuButton<String>(
            tooltip: '',
            onSelected: (v) async {
              if (v == 'qr') {
                Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StationScreen()));
              } else {
                if (SupabaseConfig.isConfigured) {
                  await app.signOutSupabase();
                }
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (r) => false);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'qr',
                  child: Text(tr('QR station display'), style: ts(14))),
              PopupMenuItem(
                  value: 'out', child: Text(tr('Sign out'), style: ts(14))),
            ],
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(color: C.blueBg, shape: BoxShape.circle),
                child: Text('SA',
                    style: ts(12, w: FontWeight.w500, color: C.blue)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.currentUserName ?? 'School administrator',
                          style: ts(13, w: FontWeight.w500),
                          overflow: TextOverflow.ellipsis),
                      Text(app.schoolName,
                          style: ts(10, color: C.muted),
                          overflow: TextOverflow.ellipsis),
                    ]),
              ),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Scaffold(
          body: Row(children: [
            _sidebar(),
            Expanded(
              child: IndexedStack(index: i, children: [
                DeskDashboard(onExport: () {
                  setState(() => i = 1);
                  toast(context, tr('Opening reports'));
                }),
                const DeskReports(),
                const DeskAi(),
                const DeskTeachers(),
                const DeskTeachers(role: UserRole.akp),
              ]),
            ),
          ]),
        ),
      );
}

// ---------- D2 dashboard ----------
class DeskDashboard extends StatefulWidget {
  final VoidCallback onExport;

  /// Optional connectivity stream, used by tests. In a live build the
  /// dashboard listens to connectivity_plus itself (FR-06 exception 2).
  final Stream<List<ConnectivityResult>>? connectivity;
  const DeskDashboard({super.key, required this.onExport, this.connectivity});
  @override
  State<DeskDashboard> createState() => _DeskDashboardState();
}

class _DeskDashboardState extends State<DeskDashboard> {
  String q = '';
  String day = 'Today';
  bool _offline = false;
  StreamSubscription<List<ConnectivityResult>>? _netSub;

  @override
  void initState() {
    super.initState();
    final stream = widget.connectivity ??
        (SupabaseConfig.isConfigured
            ? Connectivity().onConnectivityChanged
            : null);
    _netSub = stream?.listen(_onNetwork, onError: (_) {});
  }

  /// Shows the "connection lost" banner and re-fetches on reconnect (D-24).
  void _onNetwork(List<ConnectivityResult> results) {
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (!mounted || offline == _offline) return;
    setState(() => _offline = offline);
    if (!offline && SupabaseConfig.isConfigured) {
      app.loadStaffFromSupabase();
    }
  }

  @override
  void dispose() {
    _netSub?.cancel();
    super.dispose();
  }

  /// Late arrivals and early departures are shown in red (FR-09).
  static bool _isViolation(String status) =>
      status == 'Late' || status == 'Left early';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final staff = app.staff;
          final rows = staff.where((s) => prefixNameMatch(s.name, q)).toList();
          final presentCount = staff.where((s) => s.checkIn != '-').length;
          final lateCount =
              staff.where((s) => s.attendanceStatus == 'Late').length;
          final earlyCount =
              staff.where((s) => s.attendanceStatus == 'Left early').length;
          final absentCount =
              staff.where((s) => s.attendanceStatus == 'Absent').length;
          return DeskPage(
            title: tr("Today's attendance"),
            sub: trArgs(
                '{date} - updates live', {'date': fmtDate(DateTime.now())}),
            actions: [
              DeskButton(tr('Export PDF'),
                  icon: Icons.download, onTap: widget.onExport)
            ],
            children: [
              if (_offline)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: C.redBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(children: [
                    Icon(Icons.wifi_off, size: 18, color: C.red),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        tr('Connection lost. Showing the last data. It will refresh when you are back online.'),
                        style: ts(13, color: C.red),
                      ),
                    ),
                  ]),
                ),
              Row(children: [
                Expanded(child: _BigStat(tr('Present'), '$presentCount')),
                const SizedBox(width: 16),
                Expanded(
                    child: _BigStat(tr('Late'), '$lateCount', danger: true)),
                const SizedBox(width: 16),
                Expanded(
                    child: _BigStat(tr('Left early'), '$earlyCount',
                        danger: true)),
                const SizedBox(width: 16),
                Expanded(child: _BigStat(tr('Absent'), '$absentCount')),
              ]),
              NoteBox(
                Icons.eco_outlined,
                trArgs(
                  'Paperless impact (SDG 12.5): {pages} logbook page(s) replaced this month ({scans} digital check-ins @ 25 entries/page).',
                  {
                    'pages': '${app.monthlyLogbookPagesSaved}',
                    'scans': '${app.monthlyRecordedScans}',
                  },
                ),
                fg: C.green,
                bg: C.greenBg,
              ),
              Row(children: [
                SizedBox(
                    width: 320,
                    child: TextField(
                        onChanged: (s) => setState(() => q = s),
                        decoration: searchDec())),
                const SizedBox(width: 12),
                SizedBox(
                    width: 130,
                    child: PickerField(
                        value: tr(day),
                        options: [tr('Today'), tr('Yesterday')],
                        onChanged: (s) {
                          final canonical =
                              s == tr('Yesterday') ? 'Yesterday' : 'Today';
                          setState(() => day = canonical);
                          if (canonical != 'Today') {
                            toast(context,
                                'Live dashboard displays today\'s attendance');
                          }
                        })),
              ]),
              DeskTable(
                heads: [
                  tr('Name'),
                  tr('Role'),
                  tr('Check-in'),
                  tr('Check-out'),
                  tr('Location'),
                  tr('Status'),
                ],
                flex: const [24, 14, 14, 14, 20, 14],
                rows: [
                  for (final s in rows)
                    DeskRow([
                      cellText(s.name),
                      cellText(s.role == UserRole.akp
                          ? 'AKP (${tr(s.akpCategory ?? '-')})'
                          : tr('Teacher')),
                      cellText(s.checkIn,
                          c: _isViolation(s.attendanceStatus) ? C.red : C.ink),
                      cellText(s.checkOut),
                      cellText(s.location),
                      statusPill(s.attendanceStatus),
                    ], bg: _isViolation(s.attendanceStatus) ? C.redBg : null),
                ],
              ),
              Text(
                  trArgs(
                    "Red marks a late arrival or early departure using each role's rules: teachers {tLate} / {tEarly}, AKP staff {aLate} / {aEarly}.",
                    {
                      'tLate': app.teacherLateStr,
                      'tEarly': app.teacherEarlyStr,
                      'aLate': app.akpLateStr,
                      'aEarly': app.akpEarlyStr,
                    },
                  ),
                  style: ts(12, color: C.hint)),
            ],
          );
        },
      );
}

class _BigStat extends StatelessWidget {
  final String label, value;
  final bool danger;
  const _BigStat(this.label, this.value, {this.danger = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
            color: danger ? C.redBg : C.surface,
            borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: ts(13, color: danger ? C.red : C.muted)),
          const SizedBox(height: 6),
          Text(value,
              style: ts(32, w: FontWeight.w600, color: danger ? C.red : C.ink)),
        ]),
      );
}

// ---------- D3 reports ----------

/// Opens a phone-layout page (print preview, rules) centred in the
/// desktop window instead of stretching it to full width.
MaterialPageRoute<void> deskRoute(Widget page) => MaterialPageRoute<void>(
      builder: (_) => ColoredBox(
        color: C.surface,
        child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560), child: page),
        ),
      ),
    );

/// Reports page (UI-12, FR-12): builds the attendance log from [AppState]
/// and opens the shared print / PDF preview.
class DeskReports extends StatefulWidget {
  const DeskReports({super.key});
  @override
  State<DeskReports> createState() => _DeskReportsState();
}

class _DeskReportsState extends State<DeskReports> {
  static const _all = 'All staff';
  String range = '1 Dec - 31 Dec 2026';
  String person = _all;
  String type = 'Monthly summary + daily log';
  bool ready = false;

  /// Staff included in the report for the selected person filter.
  List<StaffMember> get _rows =>
      app.staff.where((s) => person == _all || s.name == person).toList();

  /// Converts the filtered staff into print rows and opens the print /
  /// PDF preview that is shared with the phone admin screens.
  void _openPreview() {
    setState(() => ready = true);
    final rows = [
      for (final s in _rows)
        AttendancePrintRow(
          staffNo: s.id.toUpperCase(),
          name: s.name,
          checkIn: s.checkIn == '-' ? '--:--' : s.checkIn,
          checkOut: s.checkOut == '-' ? null : s.checkOut,
        ),
    ];
    Navigator.of(context).push(deskRoute(PrintPreviewScreen(
      reportTitle: 'STAFF ATTENDANCE REPORT',
      dateText: fmtDate(DateTime.now()),
      sessionText: person,
      locationText: app.schoolName,
      rows: rows,
    )));
  }

  Future<void> _exportPdf() async {
    setState(() => ready = true);
    if (SupabaseConfig.isConfigured) {
      await app.exportMonthlyPdfReport(monthLabel: range);
    } else {
      _openPreview();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final rows = _rows;
          return DeskPage(
            title: tr('Attendance reports'),
            sub: tr(
                'Generate a record that auditors and education officers can read later'),
            children: [
              if (ready)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color: C.greenBg,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(Icons.check, size: 18, color: C.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Report ready: ${rows.length} staff, $range',
                          style: ts(13, color: C.green)),
                    ),
                    DeskButton(tr('Open preview'),
                        icon: Icons.picture_as_pdf_outlined,
                        onTap: _openPreview),
                  ]),
                ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 320,
                  padding: const EdgeInsets.all(20),
                  decoration: cardDeco(),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(tr('Report options'),
                            style: ts(14, w: FontWeight.w500)),
                        const SizedBox(height: 14),
                        _lbl(tr('Date range')),
                        PickerField(
                            value: range,
                            options: const [
                              '1 Dec - 31 Dec 2026',
                              '1 Nov - 30 Nov 2026',
                              '1 Oct - 31 Oct 2026',
                            ],
                            onChanged: (v) => setState(() => range = v)),
                        const SizedBox(height: 14),
                        _lbl(tr('Staff')),
                        PickerField(
                            value: person == _all ? tr(_all) : person,
                            options: [
                              tr(_all),
                              for (final s in app.staff) s.name
                            ],
                            onChanged: (v) => setState(
                                () => person = v == tr(_all) ? _all : v)),
                        const SizedBox(height: 14),
                        _lbl(tr('Report type')),
                        PickerField(
                            value: tr(type),
                            options: [
                              tr('Monthly summary + daily log'),
                              tr('Monthly summary only'),
                            ],
                            onChanged: (v) => setState(() => type =
                                v == tr('Monthly summary only')
                                    ? 'Monthly summary only'
                                    : 'Monthly summary + daily log')),
                        const SizedBox(height: 56),
                        DeskButton(tr('Export PDF'),
                            icon: Icons.download,
                            primary: true,
                            fill: true,
                            onTap: _exportPdf),
                        const SizedBox(height: 10),
                        DeskButton(tr('Print'),
                            icon: Icons.print_outlined,
                            fill: true,
                            onTap: _openPreview),
                      ]),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(25),
                    decoration: cardDeco(),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              trArgs('Preview: daily log, {date}',
                                  {'date': fmtDate(DateTime.now())}),
                              style: ts(14, w: FontWeight.w500)),
                          const SizedBox(height: 14),
                          DeskTable(
                            heads: [
                              tr('Name'),
                              tr('Role'),
                              tr('Check-in'),
                              tr('Check-out'),
                              tr('Status'),
                            ],
                            flex: const [26, 14, 14, 14, 14],
                            rows: [
                              for (final s in rows)
                                DeskRow([
                                  cellText(s.name),
                                  cellText(s.role == UserRole.akp
                                      ? 'AKP'
                                      : tr('Teacher')),
                                  cellText(s.checkIn,
                                      c: _DeskDashboardState._isViolation(
                                              s.attendanceStatus)
                                          ? C.red
                                          : C.ink),
                                  cellText(s.checkOut),
                                  statusPill(s.attendanceStatus),
                                ]),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                              '${rows.length} of ${app.staff.length} staff shown. '
                              'Export PDF generates the A4 report with AI summary & signature lines.',
                              style: ts(12, color: C.hint)),
                        ]),
                  ),
                ),
              ]),
            ],
          );
        },
      );

  Widget _lbl(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(t, style: ts(12, color: C.muted)));
}

// ---------- D4 AI summary ----------

class DeskAi extends StatefulWidget {
  const DeskAi({super.key});
  @override
  State<DeskAi> createState() => _DeskAiState();
}

class _DeskAiState extends State<DeskAi> {
  String get _currentMonth {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.isConfigured && app.latestAiSummary == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _regen(forceRefresh: false);
      });
    }
  }

  Future<void> _regen({bool forceRefresh = true}) async {
    if (!SupabaseConfig.isConfigured) {
      toast(context, 'Sample AI summary (connect Supabase for live insights)');
      return;
    }
    final res = await app.fetchMonthlyAiSummary(
      month: _currentMonth,
      forceRefresh: forceRefresh,
    );
    if (!mounted) return;
    toast(
      context,
      res.cached
          ? 'Loaded cached summary (${res.provider})'
          : 'Summary generated (${res.provider})',
    );
  }

  Widget _bullet(String t) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.show_chart, size: 18, color: C.blue),
        const SizedBox(width: 10),
        Expanded(child: Text(t, style: ts(14))),
      ]);

  Widget _bar(String day, int v, int maxVal) {
    final scale = maxVal > 0 ? (180.0 / maxVal) : 28.0;
    return Expanded(
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Text('$v', style: ts(13, color: C.muted)),
        const SizedBox(height: 6),
        Container(
          height: (v * scale).clamp(4.0, 190.0),
          margin: const EdgeInsets.symmetric(horizontal: 17),
          decoration: BoxDecoration(
              color: C.blue, borderRadius: BorderRadius.circular(6)),
        ),
        const SizedBox(height: 8),
        Text(day, style: ts(13, color: C.muted)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final summary = app.latestAiSummary;
          final loading = app.isLoadingSummary;

          final List<String> insights;
          if (summary == null) {
            insights = const [
              'Late arrivals rose from 9 to 17 this month, mostly on Mondays.',
              '6 early departures, 4 of them on Fridays before 12:50 PM.',
              'One teacher accounts for 5 of the late arrivals. The rest of the staff were mostly on time.',
            ];
          } else if (summary.insights.isNotEmpty) {
            insights = summary.insights;
          } else {
            insights = [
              summary.message ??
                  'Plain totals fallback active: ${summary.plainTotals['total_records'] ?? 0} records, '
                      '${summary.plainTotals['late'] ?? 0} late, '
                      '${summary.plainTotals['early_departures'] ?? 0} early.',
            ];
          }

          final rawWb = summary?.plainTotals['weekday_breakdown'];
          final wb = rawWb is Map ? rawWb : const {};
          int lateFor(String d, int fallback) {
            final entry = wb[d];
            if (entry is Map && entry['late'] is num) {
              return (entry['late'] as num).toInt();
            }
            return summary == null ? fallback : 0;
          }

          final counts = {
            'Mon': lateFor('Mon', 7),
            'Tue': lateFor('Tue', 3),
            'Wed': lateFor('Wed', 2),
            'Thu': lateFor('Thu', 2),
            'Fri': lateFor('Fri', 3),
          };
          final maxLate = counts.values.reduce((a, b) => a > b ? a : b);
          final totalLate = summary == null
              ? 17
              : (summary.plainTotals['late'] as num? ?? 0).toInt();
          final subtitle = summary != null
              ? '${summary.month} · ${app.staff.length} ${tr('staff')} · ${tr('Provider')}: ${summary.provider}${summary.cached ? ' (${tr('cached')})' : ''}'
              : '$_currentMonth · ${app.staff.length} ${tr('staff')} (${tr('sample')})';

          return DeskPage(
            title: tr('AI attendance summary'),
            sub: subtitle,
            actions: [
              DeskButton(tr('Regenerate summary'),
                  icon: Icons.auto_awesome,
                  primary: true,
                  onTap: loading ? null : () => _regen(forceRefresh: true)),
              DeskButton(tr('Export PDF'), icon: Icons.download,
                  onTap: () async {
                await app.exportMonthlyPdfReport(monthLabel: _currentMonth);
              }),
            ],
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  flex: 594,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: cardDeco(),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(tr('Key insights'),
                              style: ts(15, w: FontWeight.w500)),
                          const SizedBox(height: 16),
                          if (loading)
                            const Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(
                                    child: CircularProgressIndicator(
                                        semanticsLabel: 'Generating summary')))
                          else
                            ...gap([for (final i in insights) _bullet(i)], 14),
                          const SizedBox(height: 18),
                          NoteBox(Icons.lock_outline,
                              tr('Names are replaced with codes before data is sent to the AI service.'),
                              fg: C.green, bg: C.greenBg),
                          const SizedBox(height: 14),
                          NoteBox(Icons.error_outline,
                              tr('If the AI service is unavailable, the report shows the plain totals table instead.'),
                              fg: C.amber, bg: C.amberBg),
                        ]),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 520,
                  child: Container(
                    padding: const EdgeInsets.all(25),
                    decoration: cardDeco(),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              trArgs('Late arrivals by weekday ({month})',
                                  {'month': _currentMonth}),
                              style: ts(14, w: FontWeight.w500)),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 260,
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final e in counts.entries)
                                    _bar(tr(e.key), e.value, maxLate),
                                ]),
                          ),
                          const SizedBox(height: 14),
                          Text(
                              trArgs('Totals: {count} late arrivals.',
                                  {'count': '$totalLate'}),
                              style: ts(12, color: C.hint)),
                        ]),
                  ),
                ),
              ]),
            ],
          );
        },
      );
}

// ---------- D5 teachers ----------

/// Staff management page (UI-11, FR-10): lists teachers or AKP support
/// staff from [AppState], with prefix search, add and edit.
class DeskTeachers extends StatefulWidget {
  /// Which group this page manages: teachers or AKP support staff.
  final UserRole role;
  const DeskTeachers({super.key, this.role = UserRole.teacher});
  @override
  State<DeskTeachers> createState() => _DeskTeachersState();
}

class _DeskTeachersState extends State<DeskTeachers> {
  String q = '';

  bool get _akp => widget.role == UserRole.akp;
  List<StaffMember> get _members => _akp ? app.akpStaff : app.teachers;

  /// Shows a result popup after add or edit: red when the entry is
  /// rejected (wrong email domain, empty field), green when it succeeds.
  Future<void> _showResult(
      {required bool ok, required String title, required String message}) {
    final fg = ok ? C.green : C.red;
    final bg = ok ? C.greenBg : C.redBg;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(ok ? Icons.check_rounded : Icons.error_outline,
              size: 44, color: fg),
        ),
        title: Text(title,
            textAlign: TextAlign.center,
            style: ts(18, w: FontWeight.w600, color: fg)),
        content: Text(message,
            textAlign: TextAlign.center, style: ts(14, color: C.muted)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: fg),
              onPressed: () => Navigator.pop(ctx),
              child: Text(ok ? 'View list' : 'OK')),
        ],
      ),
    );
  }

  /// Opens the add or edit dialog. Teachers must use a MOE Delima email;
  /// AKP staff may use a personal email (FR-10, P5).
  Future<void> _addOrEdit([StaffMember? m]) async {
    final nameCtrl = TextEditingController(text: m?.name ?? '');
    final emailCtrl = TextEditingController(text: m?.email ?? '');
    var category = m?.akpCategory ?? 'IT';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            tr(m == null
                ? (_akp ? 'Add support staff' : 'Add teacher')
                : (_akp ? 'Edit support staff' : 'Edit teacher')),
            style: ts(18, w: FontWeight.w600)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(labelText: tr('Full name'))),
          const SizedBox(height: 12),
          TextField(
              controller: emailCtrl,
              decoration: InputDecoration(
                  labelText: tr(_akp ? 'Personal email' : 'MOE Delima email'))),
          if (_akp && m == null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category,
              decoration: InputDecoration(labelText: tr('Category')),
              items: [
                DropdownMenuItem(value: 'IT', child: Text(tr('IT'))),
                DropdownMenuItem(value: 'Office', child: Text(tr('Office'))),
                DropdownMenuItem(value: 'Other', child: Text(tr('Other'))),
              ],
              onChanged: (v) => category = v ?? category,
            ),
          ],
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr(m == null ? 'Send invite' : 'Save'))),
        ],
      ),
    );
    if (!mounted || saved != true) return;
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim().toLowerCase();

    if (name.isEmpty || email.isEmpty) {
      await _showResult(
          ok: false,
          title: 'Missing details',
          message: 'Enter both a full name and an email.');
      return;
    }
    if (!_akp && !email.endsWith('@moe-dl.edu.my')) {
      await _showResult(
          ok: false,
          title: 'MOE email required',
          message: 'Teachers must register with a MOE Delima email '
              '(name@moe-dl.edu.my). Personal emails such as Gmail '
              'are not accepted.');
      return;
    }
    if (m == null) {
      app.addStaff(
          name: name,
          email: email,
          role: widget.role,
          akpCategory: _akp ? category : null);
      await _showResult(
          ok: true,
          title: 'Invitation sent',
          message: '$name has been invited. They now appear in the list '
              'as Invited until they finish setting up their account.');
    } else {
      app.updateStaffName(m.id, name, email);
      await _showResult(
          ok: true, title: 'Changes saved', message: '$name has been updated.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final members = _members;
          final rows =
              members.where((m) => prefixNameMatch(m.name, q)).toList();
          final invited =
              members.where((m) => m.accountStatus == 'Invited').length;
          final active = members.length - invited;
          return DeskPage(
            title: tr(_akp ? 'Support staff (AKP)' : 'Teachers'),
            sub:
                '$active ${tr('Active').toLowerCase()} - $invited ${tr('Invited').toLowerCase()}',
            actions: [
              DeskButton(tr(_akp ? 'Add support staff' : 'Add teacher'),
                  icon: Icons.add, primary: true, onTap: () => _addOrEdit())
            ],
            children: [
              if (invited > 0)
                NoteBox(
                    Icons.error_outline,
                    trArgs(
                      _akp
                          ? '{count} support staff accounts have not finished setup. Send a reminder.'
                          : '{count} teacher accounts have not finished setup. Send a reminder.',
                      {'count': '$invited'},
                    ),
                    fg: C.amber,
                    bg: C.amberBg,
                    onTap: () => toast(context, 'Reminder sent to $invited')),
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                    width: 320,
                    child: TextField(
                        onChanged: (s) => setState(() => q = s),
                        decoration: searchDec(tr(_akp
                            ? 'Search support staff'
                            : 'Search teacher')))),
              ),
              DeskTable(
                heads: [
                  tr('Name'),
                  tr(_akp ? 'Personal email' : 'School email'),
                  if (_akp) tr('Category'),
                  tr('Status'),
                  tr('Last scan today'),
                  tr('Actions'),
                ],
                flex: _akp
                    ? const [22, 26, 12, 14, 14, 12]
                    : const [26, 30, 14, 16, 14],
                rows: [
                  for (final m in rows)
                    DeskRow([
                      cellText(m.name),
                      cellText(m.email),
                      if (_akp) cellText(tr(m.akpCategory ?? '-')),
                      statusPill(m.accountStatus),
                      cellText(m.checkIn),
                      InkWell(
                        onTap: () => m.accountStatus == 'Invited'
                            ? toast(context, 'Reminder sent to ${m.name}')
                            : _addOrEdit(m),
                        // At least 24 px tall target (WCAG 2.5.8, D-21).
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 4),
                          child: Text(
                              tr(m.accountStatus == 'Invited'
                                  ? 'Send reminder'
                                  : 'Edit'),
                              style: ts(13, w: FontWeight.w500, color: C.blue)),
                        ),
                      ),
                    ]),
                ],
              ),
              Text(tr('Live directory from Supabase when connected.'),
                  style: ts(12, color: C.hint)),
            ],
          );
        },
      );
}
