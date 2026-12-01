<<<<<<< HEAD
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/theme.dart'; // Shared UI widgets and colors
import '../../state/app_state.dart'; // Shared app state (language, rules)

// Row model representing one staff entry on the printable attendance sheet
class AttendancePrintRow {
  final String staffNo;
  final String name;
  final String checkIn;
  final String? checkOut;

  const AttendancePrintRow({
    required this.staffNo,
    required this.name,
    required this.checkIn,
    this.checkOut,
  });
}

// Print / PDF preview screen matching the faculty QR attendance sheet layout
class PrintPreviewScreen extends StatelessWidget {
  final String reportTitle;
  final String dateText;
  final String sessionText;
  final String locationText;
  final List<AttendancePrintRow> rows;

  const PrintPreviewScreen({
    super.key,
    this.reportTitle = 'QR Attendance List for SMK JAYA FACULTY',
    this.dateText = '2026-10-08',
    this.sessionText = 'Morning Clock-In',
    this.locationText = 'Main Campus',
    this.rows = const [
      AttendancePrintRow(
        staffNo: '102368',
        name: 'ABDUL RAHIM BIN IDRIS',
        checkIn: '07:09:57 AM',
        checkOut: null,
      ),
      AttendancePrintRow(
        staffNo: '106089',
        name: 'QHAIRUNNISA SHAHIRAH BINTI ZAKARIA',
        checkIn: '07:11:42 AM',
        checkOut: null,
      ),
      AttendancePrintRow(
        staffNo: '103014',
        name: 'WAN ADAM DANISH BIN WAN ABIT',
        checkIn: '07:22:55 AM',
        checkOut: null,
      ),
    ],
  });

  // Build real PDF bytes using the `pdf` package for printing or saving as PDF
  Future<Uint8List> _buildPdfBytes(PdfPageFormat format) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(
            reportTitle,
            style: const pw.TextStyle(
                fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Date: $dateText   Session: $sessionText   Location: $locationText',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const ['#', 'Staff No', 'Name', 'Check-In', 'Check-Out'],
            data: [
              for (var i = 0; i < rows.length; i++)
                [
                  '${i + 1}',
                  rows[i].staffNo,
                  rows[i].name,
                  rows[i].checkIn,
                  (rows[i].checkOut == null || rows[i].checkOut!.trim().isEmpty)
                      ? '--:--:--'
                      : rows[i].checkOut!,
                ],
            ],
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignment: pw.Alignment.centerLeft,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 6,
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  // Trigger the real system print / Save as PDF dialog
  Future<void> _handlePrintOrSavePdf(BuildContext context) async {
    try {
      await Printing.layoutPdf(
        name: 'attendance_report_$dateText.pdf',
        onLayout: _buildPdfBytes,
      );
    } catch (e) {
      if (context.mounted) {
        toast(context, 'Unable to open print/PDF dialog: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild automatically if shared `app` state notifies listeners
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return Screen(
          child: PageBody(
            footer: [
              AppButton(
                'Print / Save PDF',
                icon: Icons.picture_as_pdf_outlined,
                onTap: () => _handlePrintOrSavePdf(context),
              ),
              AppButton(
                'Back to report',
                outlined: true,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
            children: [
              const BackHeader('Print preview'),
              Heading(
                'Print & PDF preview',
                sub: 'Generated in ${app.language} · Ready for print or export',
                badge: Pill('PDF Ready', fg: C.green, bg: C.greenBg),
              ),
              // Printable sheet preview card styled after the QR Attendance List layout
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: C.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(reportTitle, style: ts(16, w: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text('Date: $dateText', style: ts(12, color: C.muted)),
                        Text(
                          'Session: $sessionText',
                          style: ts(12, color: C.muted),
                        ),
                        Text(
                          'Location: $locationText',
                          style: ts(12, color: C.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Table header row (#, Staff No, Name, Check-In, Check-Out)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: C.line),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text('#', style: ts(12, w: FontWeight.w600)),
                          ),
                          SizedBox(
                            width: 68,
                            child: Text(
                              'Staff No',
                              style: ts(12, w: FontWeight.w600),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Name',
                              style: ts(12, w: FontWeight.w600),
                            ),
                          ),
                          SizedBox(
                            width: 82,
                            child: Text(
                              'Check-In',
                              style: ts(12, w: FontWeight.w600),
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: Text(
                              'Check-Out',
                              textAlign: TextAlign.end,
                              style: ts(12, w: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Staff rows
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: C.line),
                      _PrintAttendanceRowTile(
                        index: i + 1,
                        row: rows[i],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Single row inside the printable attendance table
class _PrintAttendanceRowTile extends StatelessWidget {
  final int index;
  final AttendancePrintRow row;

  const _PrintAttendanceRowTile({
    required this.index,
    required this.row,
  });

  @override
  Widget build(BuildContext context) {
    final checkOutDisplay =
        (row.checkOut == null || row.checkOut!.trim().isEmpty)
            ? '--:--:--'
            : row.checkOut!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 28,
            child: Text('$index', style: ts(12, color: C.muted)),
          ),
          SizedBox(
            width: 68,
            child: Text(row.staffNo, style: ts(12, color: C.muted)),
          ),
          Expanded(
            child: Text(
              row.name,
              style: ts(12, w: FontWeight.w600),
            ),
          ),
          SizedBox(
            width: 82,
            child: Text(
              row.checkIn,
              style: ts(12, w: FontWeight.w600, color: C.green),
            ),
          ),
          SizedBox(
            width: 72,
            child: Text(
              checkOutDisplay,
              textAlign: TextAlign.end,
              style: ts(12, color: C.hint),
            ),
=======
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
>>>>>>> origin/main
          ),
        ],
      ),
    );
<<<<<<< HEAD
  }
}
=======
>>>>>>> origin/main
