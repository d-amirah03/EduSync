import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../services/supabase_config.dart';
import '../../state/app_state.dart';

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December'
];

/// Formats [d] as a 12-hour clock time, e.g. "6:42 AM", for the station clock.
String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// Formats [d] as a full date, e.g. "Tuesday, 1 December 2026".
String fmtDate(DateTime d) =>
    '${tr(_days[d.weekday - 1])}, ${d.day} ${tr(_months[d.month - 1])} ${d.year}';

/// Full-screen QR Display Station (UI-09, FR-03).
///
/// Shows the school name, a live clock and a QR code that changes every
/// [AppState.qrRefreshSeconds] (3 to 5 s), so a screenshot of an old code
/// cannot be reused for proxy attendance.
class StationScreen extends StatefulWidget {
  const StationScreen({super.key});
  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  DateTime now = DateTime.now();
  late int total;
  late int left;
  int seed = 1;
  String? _liveToken;
  bool _fetching = false;
  Timer? timer;

  Future<void> _refreshToken() async {
    if (!SupabaseConfig.isConfigured || _fetching) return;
    _fetching = true;
    try {
      final payload =
          await app.fetchStationQrToken(schoolId: app.currentSchoolId);
      if (!mounted || payload == null) return;
      setState(() {
        _liveToken = payload.token;
        seed = payload.token.hashCode;
        total = payload.refreshSeconds;
        left = payload.refreshSeconds;
      });
    } finally {
      _fetching = false;
    }
  }

  @override
  void initState() {
    super.initState();
    total = app.qrRefreshSeconds;
    left = total;
    _refreshToken();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        now = DateTime.now();
        left--;
        if (left <= 0) {
          left = total;
          seed++;
          if (SupabaseConfig.isConfigured) {
            _refreshToken();
          }
        }
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Widget _info(bool wide) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(app.schoolName, style: ts(wide ? 18 : 15, color: C.muted)),
          const SizedBox(height: 10),
          Text(fmtTime(now), style: ts(wide ? 72 : 48, w: FontWeight.w600)),
          const SizedBox(height: 10),
          Text(fmtDate(now), style: ts(wide ? 20 : 16, color: C.muted)),
          const SizedBox(height: 34),
          Text('Scan to check in or out',
              style: ts(wide ? 32 : 24, w: FontWeight.w600)),
          const SizedBox(height: 10),
          Text('Open EduSync on your phone and tap Scan',
              style: ts(wide ? 18 : 15, color: C.muted)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (left / total).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: C.surface,
              valueColor: AlwaysStoppedAnimation(C.blue),
            ),
          ),
          const SizedBox(height: 10),
          Text(
              _liveToken != null
                  ? 'Live QR token synced every ${total}s · Next code in ${left}s'
                  : 'New QR code every ${total}s (3 to 5 seconds). Next code in ${left}s',
              style: ts(14, color: C.hint)),
        ],
      );

  Widget _qr(double size) => Container(
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(16),
        ),
        // Live build: the real server token is encoded so phones can scan
        // it (FR-03, D-17). Demo build: placeholder pattern.
        child: _liveToken != null
            ? QrImageView(
                data: _liveToken!,
                size: size,
                padding: EdgeInsets.zero,
                backgroundColor: Colors.white,
                semanticsLabel:
                    'Attendance QR code. Scan with the EduSync app.',
              )
            : Semantics(
                label: 'Demo QR pattern',
                child: CustomPaint(
                    size: Size(size, size), painter: QrPainter(seed)),
              ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.surface,
        body: SafeArea(
          child: Stack(children: [
            Center(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: C.bg,
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: LayoutBuilder(builder: (context, c) {
                  final wide = c.maxWidth >= 800;
                  if (wide) {
                    return Row(children: [
                      Expanded(
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 64, vertical: 48),
                              child: _info(true))),
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 64, vertical: 48),
                          child: _qr(300)),
                    ]);
                  }
                  final s = min(300.0, c.maxWidth - 140);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      _info(false),
                      const SizedBox(height: 24),
                      _qr(s)
                    ]),
                  );
                }),
              ),
            ),
            const Positioned(top: 4, right: 4, child: ThemeIconButton()),
            Positioned(
              top: 4,
              left: 4,
              child: IconButton(
                  icon: Icon(Icons.arrow_back, color: C.muted),
                  onPressed: () => Navigator.of(context).pop()),
            ),
          ]),
        ),
      );
}

/// Draws a placeholder QR-style pattern from [seed].
///
/// Replace with `qr_flutter`'s `QrImageView(data: _liveToken!)` once
/// `qr_flutter` is added to `pubspec.yaml` for physical camera scanning.
class QrPainter extends CustomPainter {
  final int seed;
  QrPainter(this.seed);
  static const n = 25;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / n;
    final black = Paint()..color = Colors.black;
    final white = Paint()..color = Colors.white;
    final rnd = Random(seed);
    bool finder(int x, int y) =>
        (x < 8 && y < 8) || (x > 16 && y < 8) || (x < 8 && y > 16);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final on = rnd.nextDouble() < 0.45;
        if (on && !finder(x, y)) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), black);
        }
      }
    }
    for (final o in const [Offset(0, 0), Offset(18, 0), Offset(0, 18)]) {
      canvas.drawRect(
          Rect.fromLTWH(o.dx * cell, o.dy * cell, 7 * cell, 7 * cell), black);
      canvas.drawRect(
          Rect.fromLTWH(
              (o.dx + 1) * cell, (o.dy + 1) * cell, 5 * cell, 5 * cell),
          white);
      canvas.drawRect(
          Rect.fromLTWH(
              (o.dx + 2) * cell, (o.dy + 2) * cell, 3 * cell, 3 * cell),
          black);
    }
  }

  @override
  bool shouldRepaint(covariant QrPainter old) => old.seed != seed;
}
