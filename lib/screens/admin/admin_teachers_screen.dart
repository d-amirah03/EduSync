import 'package:flutter/material.dart';
import '../../core/theme.dart'; // Shared UI widgets and colors
import '../../state/app_state.dart'; // Shared app state (shift rules, language)

// Model representing a single teacher record
class _TeacherRecord {
  final String id;
  final String name;
  final String subject;
  final String email;
  final String status; // 'Active' or 'On Leave'

  const _TeacherRecord({
    required this.id,
    required this.name,
    required this.subject,
    required this.email,
    required this.status,
  });
}

// Keep class name and `showBack` parameter intact for existing callers
class AdminTeachers extends StatefulWidget {
  final bool showBack;
  const AdminTeachers({super.key, this.showBack = false});

  @override
  State<AdminTeachers> createState() => _AdminTeachersState();
}

class _AdminTeachersState extends State<AdminTeachers> {
  // Controls the search input field
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Teacher roster data (read in screen state without editing app_state.dart)
  final List<_TeacherRecord> _teachers = const [
    _TeacherRecord(
      id: 'TCH-01',
      name: 'Aminah binti Yusof',
      subject: 'Mathematics',
      email: 'aminah.yusof@moe-dl.edu.my',
      status: 'Active',
    ),
    _TeacherRecord(
      id: 'TCH-02',
      name: 'Badrul bin Ismail',
      subject: 'Physics',
      email: 'badrul.ismail@moe-dl.edu.my',
      status: 'Active',
    ),
    _TeacherRecord(
      id: 'TCH-03',
      name: 'Chong Wei Ming',
      subject: 'Computer Science',
      email: 'weiming.chong@moe-dl.edu.my',
      status: 'Active',
    ),
    _TeacherRecord(
      id: 'TCH-04',
      name: 'Farhana binti Zulkifli',
      subject: 'English Language',
      email: 'farhana.zulkifli@moe-dl.edu.my',
      status: 'On Leave',
    ),
    _TeacherRecord(
      id: 'TCH-05',
      name: 'Hafizah binti Karim',
      subject: 'Bahasa Melayu',
      email: 'hafizah.karim@moe-dl.edu.my',
      status: 'Active',
    ),
    _TeacherRecord(
      id: 'TCH-06',
      name: 'Noraini binti Osman',
      subject: 'Biology',
      email: 'noraini.osman@moe-dl.edu.my',
      status: 'Active',
    ),
  ];

  @override
  void dispose() {
    // Always dispose controllers when the screen is removed
    _searchController.dispose();
    super.dispose();
  }

  // Prefix match helper: checks starting letters (never uses .contains())
  bool _matchesPrefix(_TeacherRecord teacher, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;

    final name = teacher.name.toLowerCase();
    final id = teacher.id.toLowerCase();
    final subject = teacher.subject.toLowerCase();

    // Check if any word in the teacher's name starts with `q`
    final nameWords = name.split(RegExp(r'\s+'));
    final matchesNameWord = nameWords.any((word) => word.startsWith(q));

    return name.startsWith(q) ||
        matchesNameWord ||
        id.startsWith(q) ||
        subject.startsWith(q);
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when shared `app` state changes
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final filtered =
            _teachers.where((t) => _matchesPrefix(t, _searchQuery)).toList();

        final body = PageBody(
          children: [
            if (widget.showBack) const BackHeader('Teachers'),
            Heading(
              'Teachers',
              sub:
                  'Late after ${app.teacherLateStr} (${app.teacherGraceMin}m grace) · Early before ${app.teacherEarlyStr}',
              badge: Pill(
                '${filtered.length} shown',
                fg: C.blue,
                bg: C.blueBg,
              ),
            ),
            // Prefix search input box
            TextField(
              controller: _searchController,
              style: ts(14),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by starting letters (name, ID, subject)...',
                hintStyle: ts(13, color: C.hint),
                prefixIcon: Icon(Icons.search, size: 20, color: C.muted),
                // Clear button when search text is not empty
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: Icon(Icons.close, size: 18, color: C.muted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      ),
                filled: true,
                fillColor: C.surface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.blue, width: 1.5),
                ),
              ),
            ),
            // Required empty state message when no records match prefix
            if (filtered.isEmpty)
              NoteBox(
                Icons.search_off_outlined,
                'No matching staff records found.',
                fg: C.muted,
                bg: C.surface,
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < filtered.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _TeacherTile(teacher: filtered[i]),
                  ],
                ],
              ),
          ],
        );

        return widget.showBack ? Screen(child: body) : body;
      },
    );
  }
}

// Single teacher card row
class _TeacherTile extends StatelessWidget {
  final _TeacherRecord teacher;
  const _TeacherTile({required this.teacher});

  @override
  Widget build(BuildContext context) {
    final isOnLeave = teacher.status == 'On Leave';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: C.blueBg,
            child: Text(
              teacher.name.substring(0, 1).toUpperCase(),
              style: ts(13, w: FontWeight.w600, color: C.blue),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(teacher.name, style: ts(14, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  '${teacher.id} · ${teacher.subject}',
                  style: ts(12, color: C.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  teacher.email,
                  style: ts(12, color: C.hint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(
            isOnLeave ? 'On Leave' : 'Active',
            fg: isOnLeave ? C.amber : C.green,
            bg: isOnLeave ? C.amberBg : C.greenBg,
          ),
        ],
      ),
    );
  }
}
