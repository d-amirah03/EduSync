import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../services/supabase_config.dart';
import '../../state/app_state.dart';
import '../staff/teacher_screens.dart';
import '../staff/station_screen.dart';
import '../admin/admin_home_screen.dart';
import '../desktop/desktop_screens.dart';
import 'account_screens.dart';

/// Sign-in screen for all roles (UI-01, FR-01, FR-10).
///
/// Teachers sign in with their MOE Delima email; AKP staff may use a personal
/// email. After validation, each role is routed to its own interface.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  String role = 'Teacher';
  bool usePersonalEmail = false;
  bool hidePassword = true;
  bool _loading = false;
  final email = TextEditingController();
  final pass = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Widget _roleChip(String r) {
    final sel = role == r;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          role = r;
          if (r == 'Support staff') usePersonalEmail = true;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          constraints: const BoxConstraints(minHeight: 48), // D-26
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? C.blueBg : C.bg,
            border: Border.all(color: sel ? C.blueLine : C.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(tr(r),
              textAlign: TextAlign.center,
              style: ts(13, w: FontWeight.w500, color: sel ? C.blue : C.ink)),
        ),
      ),
    );
  }

  Widget _emailModeChip(String label, bool personal) {
    final sel = usePersonalEmail == personal;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => usePersonalEmail = personal),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          constraints: const BoxConstraints(minHeight: 48), // D-26
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? C.blueBg : C.bg,
            border: Border.all(color: sel ? C.blueLine : C.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(tr(label),
              style: ts(12, w: FontWeight.w500, color: sel ? C.blue : C.ink)),
        ),
      ),
    );
  }

  InputDecoration _dec(String hint, {IconData? prefix, Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: ts(14, color: C.hint),
        prefixIcon:
            prefix != null ? Icon(prefix, size: 18, color: C.muted) : null,
        suffixIcon: suffix,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
      return tr(usePersonalEmail
          ? 'Please enter your personal email'
          : 'Please enter your DELIMa ID email');
    }
    final emailRegex = RegExp(r'^[\w.-]+@[\w.-]+\.\w{2,}$');
    if (!emailRegex.hasMatch(value)) {
      return tr(usePersonalEmail
          ? 'Enter a valid email (e.g. name@gmail.com)'
          : 'Enter a valid email (e.g. name@moe-dl.edu.my)');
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

    final selectedRole = role == 'Admin'
        ? UserRole.admin
        : (role == 'Support staff' ? UserRole.akp : UserRole.teacher);

    if (SupabaseConfig.isConfigured) {
      setState(() => _loading = true);
      final ok = await app.signInWithSupabase(
        email: email.text,
        password: pass.text,
        fallbackRole: selectedRole,
      );
      if (!mounted) return;
      setState(() => _loading = false);
      if (!ok) {
        toast(context, tr('Invalid email or password. Please try again.'));
        return;
      }
    } else {
      app.setRole(selectedRole);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => app.isAdmin ? const AdminShell() : const TeacherShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).size.width >= 900) return const DesktopLogin();
    return Screen(
      child: ListenableBuilder(
        listenable: app,
        builder: (context, _) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const LanguageScreen())),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48), // D-26
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),

                    decoration: BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      Icon(Icons.language, size: 15, color: C.ink),
                      const SizedBox(width: 4),
                      Text(app.language, style: ts(12, w: FontWeight.w500)),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down, size: 16, color: C.muted),
                    ]),
                  ),
                ),
                const SizedBox(width: 4),
                const ThemeIconButton(),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Form(
                key: _formKey,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                              color: C.blueBg,
                              borderRadius: BorderRadius.circular(16)),
                          child: Icon(Icons.qr_code_2, size: 34, color: C.blue),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                          child: Text('EduSync',
                              style: ts(24, w: FontWeight.w600))),
                      const SizedBox(height: 6),
                      Center(
                          child: Text(
                              tr('"Smart Attendance, Smarter Management."'),
                              style: ts(13, color: C.muted))),
                      const SizedBox(height: 14),
                      Row(children: [
                        _roleChip('Teacher'),
                        const SizedBox(width: 6),
                        _roleChip('Admin'),
                        const SizedBox(width: 6),
                        _roleChip('Support staff'),
                      ]),
                      if (role == 'Support staff') ...[
                        const SizedBox(height: 10),
                        NoteBox(
                          Icons.badge_outlined,
                          tr('AKP: school support staff such as IT, office and other staff.'),
                          fg: C.blue,
                          bg: C.blueBg,
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(children: [
                        _emailModeChip('DELIMa ID', false),
                        const SizedBox(width: 8),
                        _emailModeChip('Personal email', true),
                      ]),
                      const SizedBox(height: 12),
                      TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateEmail,
                          decoration: _dec(
                            usePersonalEmail
                                ? 'name@gmail.com'
                                : 'name@moe-dl.edu.my',
                            prefix: Icons.mail_outline,
                          )),
                      if (usePersonalEmail) ...[
                        const SizedBox(height: 10),
                        NoteBox(
                          Icons.info_outline,
                          tr('Personal email works after your admin links it to your account.'),
                          fg: C.amber,
                          bg: C.amberBg,
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                          controller: pass,
                          obscureText: hidePassword,
                          validator: _validatePassword,
                          decoration: _dec(
                            tr('Password'),
                            prefix: Icons.lock_outline,
                            suffix: IconButton(
                              tooltip: tr(hidePassword
                                  ? 'Show password'
                                  : 'Hide password'), // D-28
                              icon: Icon(
                                  hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 18,
                                  color: C.muted),
                              onPressed: () =>
                                  setState(() => hidePassword = !hidePassword),
                            ),
                          )),
                      const SizedBox(height: 6),
                      Text(
                          tr('Use 8+ characters with A-Z, a-z, a number and a symbol.'),
                          style: ts(11, color: C.hint)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const CreatePasswordScreen())),
                          child: Text(tr('Forgot password?'),
                              style: ts(12, w: FontWeight.w500, color: C.blue)),
                        ),
                      ),
                      AppButton(
                        tr(_loading ? 'Signing in...' : 'Sign in'),
                        onTap: _loading ? null : _signIn,
                      ),
                      const SizedBox(height: 12),
                      Center(
                          child: Text(
                              tr('New here? Ask your admin to add you.'),
                              style: ts(12, color: C.hint))),
                    ]),
              ),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: phoneMode,
            builder: (c, phone, _) => phone
                ? TextButton(
                    onPressed: () {
                      phoneMode.value = false;
                      Navigator.of(c).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (r) => false);
                    },
                    child: Text(tr('Back to desktop admin view'),
                        style: ts(12, w: FontWeight.w500, color: C.blue)),
                  )
                : const SizedBox.shrink(),
          ),
          TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const StationScreen())),
            child: Text(tr('Open QR station display'),
                style: ts(12, w: FontWeight.w500, color: C.blue)),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(tr('By Nexus Devs'), style: ts(12, color: C.hint)),
          ),
        ]),
      ),
    );
  }
}
