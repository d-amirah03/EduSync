import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/supabase_config.dart';
import '../../state/app_state.dart';
import 'print_screens.dart';

enum _ReportType {
  dailyAttendance('Daily attendance summary'),
  monthlyStaff('Monthly staff attendance'),
  punctualityAudit('Late & early violations audit');

  final String label;
  const _ReportType(this.label);
}

// Keep class name and `showBack` parameter intact for existing callers
class AdminReports extends StatefulWidget {
  final bool showBack;
  const AdminReports({super.key, this.showBack = false});

  @override
  State<AdminReports> createState() => _AdminReportsState();
}

class _AdminReportsState extends State<AdminReports> {
  final TextEditingController _prefixController = TextEditingController();

  _ReportType _selectedType = _ReportType.dailyAttendance;
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
  );
  String _prefixFilter = '';

  bool _reportReady = false;
  bool _generating = false;
  List<StaffMember> _generatedRows = const [];
  List<String> _aiInsights = const [];
  bool _usedFallbackTotals = false;

  @override
  void dispose() {
    _prefixController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatMonth(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  bool _matchesPrefix(StaffMember member, String rawPrefix) {
    final p = rawPrefix.trim().toLowerCase();
    if (p.isEmpty) return true;
    final roleLabel = member.role == UserRole.akp ? 'akp' : 'teacher';
    return prefixNameMatch(member.name, p) ||
        member.id.toLowerCase().startsWith(p) ||
        roleLabel.startsWith(p);
  }

  List<StaffMember> _collectFilteredRows() {
    return app.staff.where((row) {
      if (_selectedType == _ReportType.punctualityAudit &&
          row.attendanceStatus != 'Late' &&
          row.attendanceStatus != 'Left early') {
        return false;
      }
      return _matchesPrefix(row, _prefixFilter);
    }).toList();
  }

  ({List<String> insights, bool fallback}) _buildLocalSummary(
    List<StaffMember> rows,
  ) {
    if (rows.isEmpty) {
      return (insights: const [], fallback: true);
    }

    final presentCount = rows.where((r) => r.checkIn != '-').length;
    final lateCount = rows.where((r) => r.attendanceStatus == 'Late').length;
    final earlyCount =
        rows.where((r) => r.attendanceStatus == 'Left early').length;

    if (lateCount == 0 && earlyCount == 0) {
      return (
        insights: [
          'Plain totals: ${rows.length} staff · $presentCount present · 0 late · 0 early.',
        ],
        fallback: true,
      );
    }

    return (
      insights: [
        'Staff scope: $presentCount of ${rows.length} staff checked in.',
        'Punctuality check: $lateCount late arrival(s) and $earlyCount early departure(s).',
        'Rule reference: Teacher late after ${app.teacherLateStr}; AKP late after ${app.akpLateStr}.',
      ],
      fallback: false,
    );
  }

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
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        tempType == type
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: tempType == type ? C.blue : C.muted,
                      ),
                      title: Text(type.label, style: ts(14)),
                      onTap: () {
                        setDialogState(() {
                          tempType = type;
                        });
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

  Future<void> _generateReport() async {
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

    if (SupabaseConfig.isConfigured) {
      setState(() => _generating = true);
      final aiRes = await app.fetchMonthlyAiSummary(
        month: _formatMonth(_dateRange.start),
      );
      if (!mounted) return;
      final local = _buildLocalSummary(rows);
      setState(() {
        _generating = false;
        _generatedRows = rows;
        _aiInsights =
            aiRes.insights.isNotEmpty ? aiRes.insights : local.insights;
        _usedFallbackTotals = !aiRes.isAiGenerated;
        _reportReady = true;
      });
      return;
    }

    final summary = _buildLocalSummary(rows);
    setState(() {
      _generatedRows = rows;
      _aiInsights = summary.insights;
      _usedFallbackTotals = summary.fallback;
      _reportReady = true;
    });
  }

  Future<void> _openPrintPreview() async {
    if (!_reportReady || _generatedRows.isEmpty) return;

    final rangeLabel =
        '${_formatDate(_dateRange.start)} to ${_formatDate(_dateRange.end)}';
    if (SupabaseConfig.isConfigured) {
      await app.exportMonthlyPdfReport(
        monthLabel: rangeLabel,
        aiSummaryOverride: _aiInsights.map((i) => '• $i').join('\n'),
      );
      return;
    }

    final printRows = [
      for (final s in _generatedRows)
        AttendancePrintRow(
          staffNo: s.id.toUpperCase(),
          name: s.name,
          checkIn: s.checkIn == '-' ? '--:--:--' : s.checkIn,
          checkOut: s.checkOut == '-' ? null : s.checkOut,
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
          locationText: app.schoolName,
          rows: printRows,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final rangeLabel =
            '${_formatDate(_dateRange.start)} → ${_formatDate(_dateRange.end)}';
        final previewRows = _collectFilteredRows();

        final body = PageBody(
          footer: [
            AppButton(
              _generating ? 'Generating...' : 'Generate report',
              icon: Icons.summarize_outlined,
              onTap: _generating ? null : _generateReport,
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
                hintText: 'Filter prefix (name, Teacher, AKP)...',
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
            if (previewRows.isEmpty)
              NoteBox(
                Icons.warning_amber_rounded,
                'Empty report: no attendance records match this filter. Adjust filters before generating.',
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
