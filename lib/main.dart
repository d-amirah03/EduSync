import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/desktop/desktop_screens.dart';
import 'screens/staff/teacher_screens.dart';
import 'package:edusync/services/supabase_config.dart';
import 'state/app_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.loadSavedLanguage();
  await SupabaseConfig.initialize();
  if (SupabaseConfig.isConfigured) {
    await app.restoreSessionFromSupabase();
    app.initializeLiveServices();
  }

  runApp(const EduSyncApp());
}

class EduSyncApp extends StatelessWidget {
  const EduSyncApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => ValueListenableBuilder<ThemeMode>(
          valueListenable: themeMode,
          builder: (context, mode, _) => MaterialApp(
            title: 'EduSync',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(false),
            darkTheme: buildTheme(true),
            themeMode: mode,
            builder: (ctx, child) {
              final d = Theme.of(ctx).brightness == Brightness.dark;
              if (d != C.dark) {
                C.dark = d;
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => rebuildAll());
              }
              return ValueListenableBuilder<bool>(
                valueListenable: phoneMode,
                builder: (c, phone, _) {
                  final mq = MediaQuery.of(c);
                  if (!phone || mq.size.width < 900) return child!;
                  return ColoredBox(
                    color: C.surface,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: MediaQuery(
                          data: mq.copyWith(size: Size(420, mq.size.height)),
                          child: child!,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            home: const _InitialRoute(),
          ),
        ),
      );
}

class _InitialRoute extends StatelessWidget {
  const _InitialRoute();

  @override
  Widget build(BuildContext context) {
    if (!app.isSessionRestored) return const LoginScreen();
    if (app.isAdmin) {
      final isWide =
          MediaQuery.of(context).size.width >= 900 && !phoneMode.value;
      return isWide ? const DesktopShell() : const AdminShell();
    }
    return const TeacherShell();
  }
}
