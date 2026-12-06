import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

// Keep class name and `showBack` parameter intact for existing callers
class AdminTeachers extends StatefulWidget {
  final bool showBack;
  const AdminTeachers({super.key, this.showBack = false});

  @override
  State<AdminTeachers> createState() => _AdminTeachersState();
}

class _AdminTeachersState extends State<AdminTeachers> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesPrefix(StaffMember teacher, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return prefixNameMatch(teacher.name, q) ||
        teacher.id.toLowerCase().startsWith(q) ||
        teacher.email.toLowerCase().startsWith(q);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final filtered =
            app.teachers.where((t) => _matchesPrefix(t, _searchQuery)).toList();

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
            TextField(
              controller: _searchController,
              style: ts(14),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by starting letters (name or email)...',
                hintStyle: ts(13, color: C.hint),
                prefixIcon: Icon(Icons.search, size: 20, color: C.muted),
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

class _TeacherTile extends StatelessWidget {
  final StaffMember teacher;
  const _TeacherTile({required this.teacher});

  @override
  Widget build(BuildContext context) {
    final isInvited = teacher.accountStatus == 'Invited';
    final initial = teacher.name.isNotEmpty
        ? teacher.name.substring(0, 1).toUpperCase()
        : 'T';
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
              initial,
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
                  teacher.email,
                  style: ts(12, color: C.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  'Today: ${teacher.checkIn} · ${teacher.attendanceStatus}',
                  style: ts(12, color: C.hint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(
            isInvited ? 'Invited' : 'Active',
            fg: isInvited ? C.amber : C.green,
            bg: isInvited ? C.amberBg : C.greenBg,
          ),
        ],
      ),
    );
  }
}
