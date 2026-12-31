import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../services/supabase_config.dart';
import '../../state/app_state.dart';
import 'login_screen.dart';

// ---------- R2-B1: Language Screen ----------

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String selected = app.language;

  static const _languages = [
    ('English', 'English'),
    ('Bahasa Melayu', 'Malay'),
    ('中文', 'Chinese (Simplified)'),
    ('தமிழ்', 'Tamil'),
  ];

  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(
          footer: [
            AppButton(tr('Apply language'), onTap: () {
              app.setLanguage(selected);
              Navigator.of(context).pop();
              toast(context,
                  trArgs('Language set to {lang}', {'lang': selected}));
            }),
          ],
          children: [
            BackHeader(tr('Language')),
            Text(tr('Choose the language for menus, buttons and messages.'),
                style: ts(13, color: C.muted)),
            Column(
              children: gap([
                for (final lang in _languages)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => selected = lang.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: selected == lang.$1 ? C.blueBg : C.bg,
                        border: Border.all(
                            color: selected == lang.$1 ? C.blueLine : C.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lang.$1,
                                  style: ts(15,
                                      w: FontWeight.w500,
                                      color: selected == lang.$1
                                          ? C.blue
                                          : C.ink)),
                              Text(lang.$2, style: ts(12, color: C.muted)),
                            ],
                          ),
                          if (selected == lang.$1)
                            Icon(Icons.check, size: 18, color: C.blue),
                        ],
                      ),
                    ),
                  ),
              ], 10),
            ),
            NoteBox(
              Icons.info_outline,
              tr('Your choice is saved to your account and works on every device.'),
              fg: C.muted,
              bg: C.surface,
            ),
          ],
        ),
      );
}

// ---------- R2-C1 & R2-C2: Create / Change Password Screen ----------

class CreatePasswordScreen extends StatefulWidget {
  final String title;
  const CreatePasswordScreen({super.key, this.title = 'Create password'});
  @override
  State<CreatePasswordScreen> createState() => _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends State<CreatePasswordScreen> {
  String pwd = '';
  String confirm = '';
  bool hide1 = true;
  bool hide2 = true;

  bool get hasLen => pwd.length >= 8;
  bool get hasUpper => RegExp(r'[A-Z]').hasMatch(pwd);
  bool get hasLower => RegExp(r'[a-z]').hasMatch(pwd);
  bool get hasDigit => RegExp(r'[0-9]').hasMatch(pwd);
  bool get hasSpec => RegExp(r'[^A-Za-z0-9]').hasMatch(pwd);
  int get score =>
      [hasLen, hasUpper, hasLower, hasDigit, hasSpec].where((e) => e).length;
  bool get strong => score == 5;
  bool get canSave => strong && confirm == pwd;

  Widget _rule(bool ok, String text) => Row(children: [
        Icon(ok ? Icons.check : Icons.close,
            size: 16, color: ok ? C.green : C.red),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: ts(12, color: ok ? C.green : C.red))),
      ]);

  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(
          footer: [
            AppButton(
              'Save password',
              onTap: canSave
                  ? () {
                      Navigator.of(context).pop();
                      toast(context, 'Password saved');
                    }
                  : null,
            ),
          ],
          children: [
            BackHeader(widget.title),
            Text(
              'Pick a strong password. It protects your attendance record.',
              style: ts(13, color: C.muted),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('New password', style: ts(12, color: C.muted)),
              const SizedBox(height: 6),
              TextField(
                obscureText: hide1,
                onChanged: (v) => setState(() => pwd = v),
                decoration: InputDecoration(
                  hintText: 'Enter new password',
                  hintStyle: ts(14, color: C.hint),
                  suffixIcon: IconButton(
                    icon: Icon(
                        hide1
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: C.muted),
                    onPressed: () => setState(() => hide1 = !hide1),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: pwd.isEmpty
                              ? C.line
                              : (strong ? C.green : C.red))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: strong ? C.green : C.blue)),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                for (var idx = 0; idx < 5; idx++) ...[
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color:
                            idx < score ? (strong ? C.green : C.red) : C.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (idx < 4) const SizedBox(width: 4),
                ],
              ]),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Password strength', style: ts(12, color: C.muted)),
                  Text(
                    pwd.isEmpty ? '-' : (strong ? 'Strong' : 'Weak'),
                    style: ts(12,
                        w: FontWeight.w600,
                        color:
                            pwd.isEmpty ? C.muted : (strong ? C.green : C.red)),
                  ),
                ],
              ),
            ]),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: C.surface, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: gap([
                  _rule(hasLen, 'At least 8 characters'),
                  _rule(hasUpper, 'A-Z (a capital letter)'),
                  _rule(hasLower, 'a-z (a small letter)'),
                  _rule(hasDigit, '0-9 (a number)'),
                  _rule(hasSpec, 'A special character, for example ! @ # \$ %'),
                ], 8),
              ),
            ),
            if (pwd.isNotEmpty)
              NoteBox(
                strong ? Icons.check_circle_outline : Icons.error_outline,
                strong
                    ? 'This password meets all rules.'
                    : 'This password is too weak. Add the missing items to continue.',
                fg: strong ? C.green : C.red,
                bg: strong ? C.greenBg : C.redBg,
              ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Confirm password', style: ts(12, color: C.muted)),
              const SizedBox(height: 6),
              TextField(
                obscureText: hide2,
                onChanged: (v) => setState(() => confirm = v),
                decoration: InputDecoration(
                  hintText: 'Re-enter password',
                  hintStyle: ts(14, color: C.hint),
                  suffixIcon: IconButton(
                    icon: Icon(
                        hide2
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: C.muted),
                    onPressed: () => setState(() => hide2 = !hide2),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: C.line)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: C.blue)),
                ),
              ),
            ]),
          ],
        ),
      );
}

// ---------- R2-E1: Account Screen (shared by Admin, Teacher & AKP) ----------

class AccountScreen extends StatelessWidget {
  final bool showBack;
  const AccountScreen({super.key, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final body = ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final isAdmin = app.isAdmin;
        final isAkp = app.isAkp;
        final name = app.currentUserName ??
            (isAdmin
                ? 'School administrator'
                : (isAkp ? 'En. Hafiz' : 'Cikgu Zanibah'));
        final parts = name
            .trim()
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .toList();
        final initials = parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : (isAdmin ? 'SA' : (isAkp ? 'EH' : 'CZ'));
        final subtitle = isAdmin
            ? app.schoolName
            : tr(isAkp ? 'Support staff (AKP)' : 'Teacher');
        final primaryEmail = app.currentUserEmail ??
            (isAdmin ? 'admin.skpm@moe-dl.edu.my' : 'zanibah@moe-dl.edu.my');
        final personalEmail = isAkp
            ? (app.currentUserEmail ?? 'hafiz.it@gmail.com')
            : (isAdmin ? 'pkp.payamebi@gmail.com' : 'zanibah.kawi@gmail.com');

        return PageBody(
          footer: [
            AppButton(tr('Sign out'), outlined: true, onTap: () async {
              if (SupabaseConfig.isConfigured) {
                await app.signOutSupabase();
              }
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (r) => false);
            }),
          ],
          children: [
            if (showBack)
              BackHeader(tr('Account'))
            else
              Text(tr('Account'), style: ts(20, w: FontWeight.w600)),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: C.surface, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration:
                      BoxDecoration(color: C.blueBg, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text(initials,
                      style: ts(16, w: FontWeight.w600, color: C.blue)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: ts(15, w: FontWeight.w600)),
                      Text(subtitle, style: ts(12, color: C.muted)),
                    ],
                  ),
                ),
              ]),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LanguageScreen())),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  Icon(Icons.language, size: 18, color: C.ink),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(tr('Language'),
                          style: ts(14, w: FontWeight.w500))),
                  Text(app.language, style: ts(13, color: C.muted)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 18, color: C.muted),
                ]),
              ),
            ),
            Text(tr('Email accounts'),
                style: ts(13, w: FontWeight.w500, color: C.muted)),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: C.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isAkp) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(tr('DELIMa ID (main)'),
                              style: ts(13, w: FontWeight.w500)),
                        ),
                        const SizedBox(width: 8),
                        Pill(tr('Verified'), fg: C.green, bg: C.greenBg),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(primaryEmail, style: ts(12, color: C.muted)),
                    Divider(height: 20, color: C.line),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(tr('Personal email'),
                            style: ts(13, w: FontWeight.w500)),
                      ),
                      const SizedBox(width: 8),
                      Pill(tr(isAkp ? 'Verified' : 'Pending'),
                          fg: isAkp ? C.green : C.amber,
                          bg: isAkp ? C.greenBg : C.amberBg),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(personalEmail, style: ts(12, color: C.muted)),
                ],
              ),
            ),
            Text(
                tr('You can sign in with either email. If you cannot use DELIMa, ask your admin to verify your personal email.'),
                style: ts(11, color: C.hint)),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      const CreatePasswordScreen(title: 'Change password'))),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  Icon(Icons.lock_outline, size: 18, color: C.ink),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(tr('Change password'),
                          style: ts(14, w: FontWeight.w500))),
                  Icon(Icons.chevron_right, size: 18, color: C.muted),
                ]),
              ),
            ),
            Text(tr('Appearance'),
                style: ts(13, w: FontWeight.w500, color: C.muted)),
            const ThemeChips(),
            if (!isAdmin) ...[
              Text(tr('Demo controls'),
                  style: ts(13, w: FontWeight.w500, color: C.muted)),
              AppButton(tr('Reset to mockup state'), outlined: true, onTap: () {
                app.resetToMockup();
                toast(context, 'Reset: checked in ${app.checkIn}');
              }),
              AppButton(tr('Start a new day (not checked in)'), outlined: true,
                  onTap: () {
                app.newDay();
                toast(context, 'New day: scan to check in');
              }),
            ],
          ],
        );
      },
    );
    return showBack ? Screen(child: body) : body;
  }
}
