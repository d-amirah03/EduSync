import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import 'teacher_screens.dart';
import 'station_screen.dart';
import '../../state/app_state.dart';

void _home(BuildContext c) => Navigator.of(c).popUntil((r) => r.isFirst);
void _back(BuildContext c) => Navigator.of(c).pop();

/// Full-screen result shown after a scan (UI-04): an icon, title, optional
/// time and badge, explanation text and one action button.
class ResultScreen extends StatelessWidget {
  final IconData icon;
  final Color fg;
  final Color bg;
  final String title;
  final String? time;
  final String? badge;
  final Color? badgeFg;
  final Color? badgeBg;
  final String body;
  final String button;
  final void Function(BuildContext) onTap;
  const ResultScreen({
    super.key,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.title,
    this.time,
    this.badge,
    this.badgeFg,
    this.badgeBg,
    required this.body,
    required this.button,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(
          footer: [AppButton(button, onTap: () => onTap(context))],
          children: [
            const SizedBox(height: 40),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 36, color: fg),
              ),
            ),
            Center(
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: ts(20, w: FontWeight.w600))),
            if (time != null)
              Center(child: Text(time!, style: ts(32, w: FontWeight.w600))),
            if (badge != null)
              Center(child: Pill(badge!, fg: badgeFg!, bg: badgeBg!)),
            Text(body,
                textAlign: TextAlign.center, style: ts(13, color: C.muted)),
          ],
        ),
      );
}

/// Result for a recorded check-in; [late] shows the red "Checked in late"
/// version with the role's cut-off time (FR-05, FR-07).
Widget checkedInResult({required bool late}) => ResultScreen(
      icon: late ? Icons.schedule : Icons.check,
      fg: late ? C.red : C.green,
      bg: late ? C.redBg : C.greenBg,
      title: tr(late ? 'Checked in late' : 'Checked in'),
      time: app.checkIn,
      badge: late
          ? trArgs('Late: after {time}',
              {'time': app.isAkp ? app.akpLateStr : app.teacherLateStr})
          : tr('On time'),
      badgeFg: late ? C.red : C.green,
      badgeBg: late ? C.redBg : C.greenBg,
      body: tr(late
          ? 'Your administrator will see this entry in red. Late arrivals are detected automatically.'
          : 'Location verified. Your check-in is saved and visible to your administrator.'),
      button: tr('Done'),
      onTap: _home,
    );

/// Result when the scanned QR token has expired (FR-03).
Widget expiredResult() => ResultScreen(
      icon: Icons.refresh,
      fg: C.amber,
      bg: C.amberBg,
      title: tr('This QR code has expired'),
      body: tr(
          'The code at the station refreshes regularly so it cannot be shared. Scan the code that is showing now.'),
      button: tr('Scan again'),
      onTap: _back,
    );

/// Result when today's check-in or check-out already exists (BR-11, D-23).
Widget alreadyRecordedResult() => ResultScreen(
      icon: Icons.event_available,
      fg: C.blue,
      bg: C.blueBg,
      title: tr('Already recorded today'),
      body: tr(
          'You can check in once and check out once each day. Your first time is kept.'),
      button: tr('Back to home'),
      onTap: _home,
    );

/// Result when the phone is outside the 50 m school radius (FR-04).
Widget farResult() => ResultScreen(
      icon: Icons.place_outlined,
      fg: C.red,
      bg: C.redBg,
      title: tr('You are too far from the school'),
      body: tr(
          'Move closer to the attendance station and try again. Location is checked to stop attendance being recorded for someone else.'),
      button: tr('Try again'),
      onTap: _back,
    );

/// Result when the scan was saved on the phone with no signal; [time] is
/// the capture time used later for late and early checks (NFR-06).
Widget offlineResult(String time) => ResultScreen(
      icon: Icons.cloud_outlined,
      fg: C.blue,
      bg: C.blueBg,
      title: tr('Saved on this phone'),
      time: time,
      badge: tr('Pending sync'),
      badgeFg: C.amber,
      badgeBg: C.amberBg,
      body: tr(
          'No signal. Your scan will sync automatically when you are back online.'),
      button: tr('Done'),
      onTap: _home,
    );

/// Mock of the scan-out reminder notification (UC-16); tapping it opens the
/// check-out scanner.
class ReminderNotificationScreen extends StatelessWidget {
  const ReminderNotificationScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(children: [
          const BackHeader('Reminder'),
          const SizedBox(height: 8),
          Center(
              child:
                  Text(fmtDate(DateTime.now()), style: ts(16, color: C.muted))),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                  builder: (_) => const ScanScreen(checkingOut: true)),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: C.surface, borderRadius: BorderRadius.circular(16)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                            color: C.blueBg,
                            borderRadius: BorderRadius.circular(6)),
                        child: Icon(Icons.qr_code_2, size: 14, color: C.blue),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child:
                              Text('EduSync', style: ts(12, color: C.muted))),
                      Text('now', style: ts(12, color: C.hint)),
                    ]),
                    const SizedBox(height: 8),
                    Text("You haven't scanned out yet",
                        style: ts(14, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                        'Scan the QR code at the attendance station before you leave.',
                        style: ts(13, color: C.muted)),
                  ]),
            ),
          ),
          Center(
              child: Text('Tap the notification to open the scanner',
                  style: ts(12, color: C.hint))),
        ]),
      );
}
