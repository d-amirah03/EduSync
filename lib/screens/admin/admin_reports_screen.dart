import 'package:flutter/material.dart';
import '../../core/theme.dart'; // Shared UI widgets and colors
import '../../state/app_state.dart'; // Shared app state (rules, language)
import 'print_screens.dart'; // Print & PDF preview screen

// Available report templates in the report selection dialog
enum _ReportType {
  dailyAttendance('Daily attendance summary'),
  monthlyStaff('Monthly staff attendance'),
  punctualityAudit('Late & early violations audit');

  final String label;
  const _ReportType(this.label);
}

// Single row of attendance report data with coded ID and staff name
class _ReportEntry {
  final String codedId;
  final String staffName;
  final String roleGroup; // 'Teacher' or 'AKP'
  final String dateStr; // YYYY-MM-DD for date-range filtering
  final bool present;
  final bool late;
  final bool early;

  const _ReportEntry({
    required this.codedId,
    required this.staffName,
    required this.roleGroup,
    required this.dateStr,
    required this.present,
    required this.late,
    required this.early,
  });
}

// Keep class name and `showBack` parameter intact for existing callers
class AdminReports extends StatefulWidget {
  final bool showBack;
  const AdminReports({super.key, this.showBack = false});

  @override
  State<AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<AdminReports> {
  // Controls the prefix filter input for names, coded IDs, or role groups
  final TextEditingController _prefixController = TextEditingController();

  _ReportType _selectedType = _ReportType.dailyAttendance;
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
  );
  String _prefixFilter = '';

  // Generated report state
  bool _reportReady = false;
  List<_ReportEntry> _generatedRows = const [];
  List<String> _aiInsights = const [];
  bool _usedFallbackTotals = false;

  // Sample report dataset with teacher and AKP staff names
  final List<_ReportEntry> _sampleData = const [
    _ReportEntry(
      codedId: 'STF-101',
      staffName: 'AMINAH BINTI YUSOF',
      roleGroup: 'Teacher',
      dateStr: '2026-12-01',
      present: true,
      late: false,
      early: false,
    ),
    _ReportEntry(
      codedId: 'STF-102',
      staffName: 'BADRUL BIN ISMAIL',
      roleGroup: 'Teacher',
      dateStr: '2026-12-01',
      present: true,
      late: true,
      early: false,
    ),
    _ReportEntry(
      codedId: 'STF-201',
      staffName: 'HAFIZ BIN RAZAK',
      roleGroup: 'AKP',
      dateStr: '2026-12-01',
      present: true,
      late: false,
      early: true,
    ),
    _ReportEntry(
      codedId: 'STF-202',
      staffName: 'SALMAH BINTI DAUD',
      roleGroup: 'AKP',
      dateStr: '2026-12-02',
      present: false,
      late: false,
      early: false,
    ),
  ];

  @override
  void dispose() {
    // Dispose controller cleanly when leaving the screen
    _prefixController.dispose();
    super.dispose();
  }

  // Format DateTime as YYYY-MM-DD for easy comparison
  String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  // Prefix match helper: checks starting letters (never uses .contains())
  bool _matchesPrefix(_ReportEntry entry, String rawPrefix) {
    final p = rawPrefix.trim().toLowerCase();
    if (p.isEmpty) return true;

    final nameLower = entry.staffName.toLowerCase();
    final nameWords = nameLower.split(RegExp(r'\s+'));
    final matchesNameWord = nameWords.any((word) => word.startsWith(p));

    return nameLower.startsWith(p) ||
        matchesNameWord ||
        entry.codedId.toLowerCase().startsWith(p) ||
        entry.roleGroup.toLowerCase().startsWith(p);
  }

  // Filter rows by selected date range and prefix filter
  List<_ReportEntry> _collectFilteredRows() {
    final startStr = _formatDate(_dateRange.start);
    final endStr = _formatDate(_dateRange.end);

    return _sampleData.where((row) {
      final inRange = row.dateStr.compareTo(startStr) >= 0 &&
          row.dateStr.compareTo(endStr) <= 0;
      if (!inRange) return false;

      if (_selectedType == _ReportType.punctualityAudit &&
          !(row.late || row.early)) {
        return false;
      }

      return _matchesPrefix(row, _prefixFilter);
    }).toList();
  }

  // Build up to 3 concise insights from rows, or fall back to plain totals
  ({List<String> insights, bool fallback}) _buildAiSummary(
    List<_ReportEntry> rows,
  ) {
    if (rows.isEmpty) {
      return (insights: const [], fallback: true);
    }

    final presentCount = rows.where((r) => r.present).length;
    final lateCount = rows.where((r) => r.late).length;
    final earlyCount = rows.where((r) => r.early).length;

    // Plain totals fallback when no violations exist
    if (lateCount == 0 && earlyCount == 0) {
      return (
        insights: [
          'Plain totals: ${rows.length} records · $presentCount present · 0 late · 0 early.',
        ],
        fallback: true,
      );
    }

    final insights = <String>[
      'Staff scope (${rows.map((r) => r.codedId).take(3).join(", ")}): $presentCount of ${rows.length} records present.',
      'Punctuality check: $lateCount late arrival(s) and $earlyCount early departure(s) in selected window.',
      'Rule reference: Teacher late after ${app.teacherLateStr}; AKP late after ${app.akpLateStr}.',
    ];

    return (insights: insights.take(3).toList(), fallback: false);
  }

  // Open dialog to choose which report type to generate
  Future<void> _openReportSelectionDialog() async {
    var tempType = _selectedType;

    final chosen = await showDialog<_ReportType>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: C.bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: C.line),
              ),
              title: Text(
                'Select report type',
                style: ts(17, w: FontWeight.w600),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final type in _ReportType.values)
                    RadioListTile<_ReportType>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(type.label, style: ts(14)),
                      value: type,
                      groupValue: tempType,
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            tempType = val;
                          });
                        }
                      },
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text('Cancel', style: ts(14, color: C.muted)),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: C.primary),
                  onPressed: () => Navigator.of(dialogContext).pop(tempType),
                  child: Text(
                    'Apply',
                    style: ts(14, w: FontWeight.w500, color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (chosen != null && mounted) {
      setState(() {
        _selectedType = chosen;
        _reportReady = false;
      });
    }
  }

  // Pick start and end date range
  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2027, 12, 31),
      initialDateRange: _dateRange,
    );

    if (picked != null && mounted) {
      setState(() {
        _dateRange = picked;
        _reportReady = false;
      });
    }
  }

  // Generate report and block empty reports from being marked ready
  void _generateReport() {
    final rows = _collectFilteredRows();
    if (rows.isEmpty) {
      setState(() {
        _reportReady = false;
        _generatedRows = const [];
        _aiInsights = const [];
        _usedFallbackTotals = false;
      });
      toast(context, 'No report rows found for the selected filters.');
      return;
    }

    final summary = _buildAiSummary(rows);
    setState(() {
      _generatedRows = rows;
      _aiInsights = summary.insights;
      _usedFallbackTotals = summary.fallback;
      _reportReady = true;
    });
  }

  // Navigate to PrintPreviewScreen with teacher & AKP staff names
  void _openPrintPreview() {
    if (!_reportReady || _generatedRows.isEmpty) return;

    final printRows = [
      for (var i = 0; i < _generatedRows.length; i++)
        AttendancePrintRow(
          staffNo: '${102368 + i}',
          name: _generatedRows[i].staffName,
          checkIn: _generatedRows[i].present ? '07:10:00 AM' : '--:--:--',
          checkOut: null,
        ),
    ];

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrintPreviewScreen(
          reportTitle: _selectedType.label.toUpperCase(),
          dateText: _formatDate(_dateRange.start),
          sessionText: _prefixFilter.trim().isEmpty
              ? 'All Filtered Staff'
              : 'Prefix: ${_prefixFilter.trim()}',
          locationText: 'Main Campus',
          rows: printRows,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when shared `app` state changes
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final rangeLabel =
            '${_formatDate(_dateRange.start)} → ${_formatDate(_dateRange.end)}';
        final previewRows = _collectFilteredRows();

        final body = PageBody(
          footer: [
            AppButton(
              'Generate report',
              icon: Icons.summarize_outlined,
              onTap: _generateReport,
            ),
            AppButton(
              'Report Ready · Print Preview',
              icon: Icons.print_outlined,
              outlined: true,
              onTap: _reportReady ? _openPrintPreview : null,
            ),
          ],
          children: [
            if (widget.showBack) const BackHeader('Attendance report'),
            Heading(
              'Attendance report',
              sub: 'R2-R1 · Teacher & AKP summary & print preview',
              badge: Pill(
                _reportReady ? 'Report Ready' : 'Draft',
                fg: _reportReady ? C.green : C.blue,
                bg: _reportReady ? C.greenBg : C.blueBg,
              ),
            ),
            // Report type selector & date range controls
            LineRow('Report type', _selectedType.label),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    'Choose report',
                    icon: Icons.assignment_outlined,
                    outlined: true,
                    onTap: _openReportSelectionDialog,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    'Date range',
                    icon: Icons.date_range_outlined,
                    outlined: true,
                    onTap: _pickDateRange,
                  ),
                ),
              ],
            ),
            Text('Range: $rangeLabel', style: ts(12, color: C.muted)),
            // Prefix filter for staff names, coded IDs, or role group
            TextField(
              controller: _prefixController,
              style: ts(14),
              onChanged: (val) {
                setState(() {
                  _prefixFilter = val;
                  _reportReady = false;
                });
              },
              decoration: InputDecoration(
                hintText: 'Filter prefix (name, STF-1, STF-2, Teacher, AKP)...',
                hintStyle: ts(13, color: C.hint),
                prefixIcon: Icon(
                  Icons.filter_alt_outlined,
                  size: 20,
                  color: C.muted,
                ),
                filled: true,
                fillColor: C.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.line),
                ),
              ),
            ),
            // Empty report guard message
            if (previewRows.isEmpty)
              NoteBox(
                Icons.warning_amber_rounded,
                'Empty report: no attendance records match this date range or prefix. Adjust filters before generating.',
                fg: C.amber,
                bg: C.amberBg,
              )
            else
              NoteBox(
                Icons.check_circle_outline,
                '${previewRows.length} staff record(s) matched for $rangeLabel.',
                fg: C.blue,
                bg: C.blueBg,
              ),
            // AI Summary / fallback output once generated
            if (_reportReady) ...[
              NoteBox(
                Icons.auto_awesome_outlined,
                _usedFallbackTotals
                    ? 'AI summary unavailable — showing plain totals.'
                    : 'AI summary generated for selected staff records.',
                fg: C.green,
                bg: C.greenBg,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _aiInsights.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    NoteBox(
                      Icons.insights_outlined,
                      _aiInsights[i],
                      fg: C.ink,
                      bg: C.surface,
                    ),
                  ],
                ],
              ),
            ],
          ],
        );

        return widget.showBack ? Screen(child: body) : body;
      },
    );
  }
}
