import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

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
            AppButton('Apply language', onTap: () {
              app.setLanguage(selected);
              Navigator.of(context).pop();
              toast(context, 'Language set to $selected');
            }),
          ],
          children: [
            const BackHeader('Language'),
            Text('Choose the language for menus, buttons and messages.',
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
              'Your choice is saved to your account and works on every device.',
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
                decoration: const InputDecoration(
                  hintText: 'Enter a new password',
                ),
              ),
              const SizedBox(height: 10),
              Text('Confirm password', style: ts(12, color: C.muted)),
              const SizedBox(height: 6),
              TextField(
                obscureText: hide2,
                onChanged: (v) => setState(() => confirm = v),
                decoration: const InputDecoration(
                  hintText: 'Enter the password again',
                ),
              ),
            ]),
            const SizedBox(height: 8),
            _rule(hasLen, 'At least 8 characters'),
            _rule(hasUpper, 'At least one uppercase letter'),
            _rule(hasLower, 'At least one lowercase letter'),
            _rule(hasDigit, 'At least one number'),
            _rule(hasSpec, 'At least one special character'),
          ],
        ),
      );
}
