import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

// ---------- R2-P1: Print Preview Screen ----------

class PrintPreviewScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String fileName;

  const PrintPreviewScreen({
    super.key,
    this.title = 'Monthly Attendance Report',
    this.subtitle = '1 Oct – 31 Oct 2026 · All teachers',
    this.fileName = 'Attendance_Oct2026.pdf',
  });

  @override
  State<PrintPreviewScreen> createState() => _PrintPreviewScreenState();
}

class _PrintPreviewScreenState extends State<PrintPreviewScreen> {
  String printer = 'School Office Printer (HP LaserJet)';
  String paper = 'A4 (210 × 297 mm)';
  int copies = 1;

  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(
          footer: [
            AppButton(
              'Print now ($copies ${copies == 1 ? 'copy' : 'copies'})',
              icon: Icons.print_outlined,
              onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => PrintSentScreen(
                    fileName: widget.fileName,
                    printer: printer,
                    copies: copies,
                  ),
                ),
              ),
            ),
            AppButton(
              'View full PDF',
              icon: Icons.picture_as_pdf_outlined,
              outlined: true,
              onTap: () => showFullPdfDialog(
                context,
                fileName: widget.fileName,
                subtitle: widget.subtitle,
              ),
            ),
          ],
          children: [
            const BackHeader('Print preview'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.bg,
                border: Border.all(color: C.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(app.schoolName, style: ts(11, color: C.muted)),
                      Pill('A4 · 2 pages', fg: C.blue, bg: C.blueBg),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(widget.title, style: ts(16, w: FontWeight.w600)),
                  Text(widget.subtitle, style: ts(12, color: C.muted)),
                  Divider(height: 20, color: C.line),
                  const LineRow('Cikgu Aina', '22 present · 3 late'),
                  LineRow('Cikgu Hafiz', '21 present · 5 late',
                      rightColor: C.red),
                  const LineRow('Cikgu Mei Ling', '22 present · 2 late'),
                  const LineRow('Cikgu Siti', '22 present · 0 late'),
                  const SizedBox(height: 10),
                  Text(
                    'Includes full daily log and signature lines for Administrator and Guru Besar.',
                    style: ts(11, color: C.hint),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Printer', style: ts(12, color: C.muted)),
                const SizedBox(height: 6),
                PickerField(
                  value: printer,
                  options: const [
                    'School Office Printer (HP LaserJet)',
                    'Staffroom Printer (Canon G3010)',
                    'Save as PDF',
                  ],
                  onChanged: (v) => setState(() => printer = v),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Paper size', style: ts(12, color: C.muted)),
                const SizedBox(height: 6),
                PickerField(
                  value: paper,
                  options: const [
                    'A4 (210 × 297 mm)',
                    'Letter (216 × 279 mm)',
                  ],
                  onChanged: (v) => setState(() => paper = v),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: C.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Copies', style: ts(14)),
                  Row(children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed:
                          copies > 1 ? () => setState(() => copies--) : null,
                    ),
                    SizedBox(
                      width: 32,
                      child: Text(
                        '$copies',
                        textAlign: TextAlign.center,
                        style: ts(14, w: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      onPressed:
                          copies < 10 ? () => setState(() => copies++) : null,
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      );
}

// ---------- R2-P2: Sent to Printer Screen ----------

class PrintSentScreen extends StatelessWidget {
  final String fileName;
  final String printer;
  final int copies;

  const PrintSentScreen({
    super.key,
    required this.fileName,
    required this.printer,
    this.copies = 1,
  });

  @override
  Widget build(BuildContext context) => Screen(
        child: PageBody(
          footer: [
            AppButton(
              'Done',
              onTap: () => Navigator.of(context).pop(),
            ),
            AppButton(
              'Share PDF instead',
              icon: Icons.share_outlined,
              outlined: true,
              onTap: () => showShareReportDialog(context, fileName: fileName),
            ),
          ],
          children: [
            const SizedBox(height: 40),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: C.greenBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.print_outlined, size: 36, color: C.green),
              ),
            ),
            Center(
              child: Text(
                'Sent to printer',
                style: ts(20, w: FontWeight.w600),
              ),
            ),
            Center(
              child: Pill(
                '$copies ${copies == 1 ? 'copy' : 'copies'} · A4',
                fg: C.green,
                bg: C.greenBg,
              ),
            ),
            Text(
              '$fileName has been sent to $printer.',
              textAlign: TextAlign.center,
              style: ts(13, color: C.muted),
            ),
            NoteBox(
              Icons.info_outline,
              'Collect the printout at the school office and sign the verification block.',
              fg: C.blue,
              bg: C.blueBg,
            ),
          ],
        ),
      );
}

// ---------- Full PDF & Share Dialogs ----------

Future<void> showFullPdfDialog(
  BuildContext context, {
  String fileName = 'Attendance_Oct2026.pdf',
  String subtitle = '1 Oct – 31 Oct 2026',
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(fileName, style: ts(16, w: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${app.schoolName} · $subtitle',
                style: ts(12, color: C.muted)),
            const SizedBox(height: 12),
            NoteBox(
              Icons.picture_as_pdf_outlined,
              'Audit-ready A4 PDF (Page 1: Monthly totals, Page 2: Daily check-in/out log with GPS verification & signature lines).',
              fg: C.blue,
              bg: C.blueBg,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              showShareReportDialog(context, fileName: fileName);
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );

Future<void> showShareReportDialog(
  BuildContext context, {
  String fileName = 'Attendance_Oct2026.pdf',
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Share $fileName', style: ts(16, w: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.mail_outline, color: C.blue),
              title: Text('Email to PPD / Auditor', style: ts(14)),
              onTap: () {
                Navigator.pop(ctx);
                toast(context, 'Prepared email with $fileName');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.chat_outlined, color: C.green),
              title: Text('Send via WhatsApp', style: ts(14)),
              onTap: () {
                Navigator.pop(ctx);
                toast(context, 'Opened WhatsApp share for $fileName');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.download_outlined, color: C.ink),
              title: Text('Save to device', style: ts(14)),
              onTap: () {
                Navigator.pop(ctx);
                toast(context, '$fileName saved to Downloads');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
