import 'package:edusync/services/pdf_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const printingChannel = MethodChannel('net.nfet.printing');
  final recordedCalls = <MethodCall>[];

  setUp(() {
    recordedCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(printingChannel, (MethodCall call) async {
      recordedCalls.add(call);
      if (call.method == 'printPdf') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final message = const StandardMethodCodec().encodeMethodCall(
          MethodCall('onCompleted', {'job': args['job'], 'completed': true}),
        );
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(printingChannel.name, message, (_) {});
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(printingChannel, null);
  });

  group('PdfService (FR-12)', () {
    test('generateAndPreviewMonthlyReport invokes native print layout',
        () async {
      await PdfService.generateAndPreviewMonthlyReport(
        monthLabel: 'December 2026',
        attendanceRows: [
          {
            'name': 'Cikgu Zanibah',
            'role': 'Teacher',
            'present': '20',
            'late': '1',
            'early': '0',
            'leave': '1',
          },
        ],
        aiSummaryText: 'Overall punctuality improved by 4% this month.',
      );

      expect(recordedCalls, isNotEmpty);
      expect(recordedCalls.first.method, 'printPdf');
    });

    test('handles empty attendance rows without throwing', () async {
      await PdfService.generateAndPreviewMonthlyReport(
        monthLabel: 'December 2026',
        attendanceRows: const [],
        aiSummaryText: 'No records yet.',
      );

      expect(recordedCalls.length, 1);
    });

    test('handles empty AI summary text using fallback copy', () async {
      await PdfService.generateAndPreviewMonthlyReport(
        monthLabel: 'November 2026',
        attendanceRows: [
          {
            'name': 'En. Hafiz',
            'role': 'AKP (IT)',
            'present': '19',
            'late': '0',
            'early': '0',
            'leave': '0',
          },
        ],
        aiSummaryText: '',
      );

      expect(recordedCalls.length, 1);
    });

    test('handles rows with missing or null fields safely', () async {
      await PdfService.generateAndPreviewMonthlyReport(
        monthLabel: 'October 2026',
        attendanceRows: [
          <String, dynamic>{},
          {'name': 'Cikgu Amirah', 'present': null},
        ],
        aiSummaryText: 'Partial dataset test.',
      );

      expect(recordedCalls.length, 1);
    });

    test('handles multiple mixed Teacher and AKP rows', () async {
      await PdfService.generateAndPreviewMonthlyReport(
        monthLabel: 'December 2026',
        attendanceRows: [
          {
            'name': 'Cikgu Zanibah',
            'role': 'Teacher',
            'present': '21',
            'late': '0',
            'early': '0',
            'leave': '0',
          },
          {
            'name': 'En. Hafiz',
            'role': 'AKP (IT)',
            'present': '20',
            'late': '1',
            'early': '0',
            'leave': '0',
          },
          {
            'name': 'Pn. Rohani',
            'role': 'Teacher',
            'present': '18',
            'late': '2',
            'early': '1',
            'leave': '1',
          },
        ],
        aiSummaryText: '• 96% on-time rate\n• Zero unexcused absences',
      );

      expect(recordedCalls.length, 1);
    });

    test('A4 PDF document with summary table saves valid %PDF bytes', () async {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (_) => [
            pw.Text('EduSync Monthly Attendance Report'),
            pw.TableHelper.fromTextArray(
              headers: ['Staff Name', 'Role', 'Present'],
              data: [
                ['Cikgu Zanibah', 'Teacher', '20'],
              ],
            ),
          ],
        ),
      );

      final bytes = await doc.save();

      expect(bytes.length, greaterThan(100));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });
}
