import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/l10n.dart';

class PdfService {
  static Future<void> generateAndPreviewMonthlyReport({
    required String monthLabel,
    required List<Map<String, dynamic>> attendanceRows,
    required String aiSummaryText,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Text(
              trPdf('EduSync Monthly Attendance Report'),
              style: const pw.TextStyle(
                  fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text('${trPdf('Period')}: $monthLabel',
                style: const pw.TextStyle(fontSize: 12)),
            pw.SizedBox(height: 16),

            // Attendance Summary Table
            pw.TableHelper.fromTextArray(
              headers: [
                trPdf('Staff Name'),
                trPdf('Role'),
                trPdf('Present'),
                trPdf('Late'),
                trPdf('Early Out'),
                trPdf('Leave'),
              ],
              data: attendanceRows.map((row) {
                return [
                  row['name']?.toString() ?? '-',
                  row['role']?.toString() ?? '-',
                  row['present']?.toString() ?? '0',
                  row['late']?.toString() ?? '0',
                  row['early']?.toString() ?? '0',
                  row['leave']?.toString() ?? '0',
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 20),

            // AI Narrative Summary Box
            pw.Text(
              trPdf('AI Attendance Insights:'),
              style: const pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey600),
              ),
              child: pw.Text(
                aiSummaryText.isNotEmpty
                    ? aiSummaryText
                    : 'No AI summary generated for this period.',
                style: const pw.TextStyle(fontSize: 11),
              ),
            ),
            pw.SizedBox(height: 36),

            // Sign-off Block
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(trPdf('Prepared by (Admin): ______________________')),
                pw.Text(trPdf('Verified by (Principal): ____________________')),
              ],
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}
