import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

enum _AkpCategory { all, it, office, other }

// Keep class name intact for navigation from admin screens
class AdminAkpScreen extends StatefulWidget {
  const AdminAkpScreen({super.key});

  @override
  State<AdminAkpScreen> createState() => _AdminAkpScreenState();
}

class _AdminAkpScreenState extends State<AdminAkpScreen> {
  _AkpCategory _selectedCategory = _AkpCategory.all;

  int _countForUnit(List<StaffMember> list, String unit) => list
      .where(
          (m) => (m.akpCategory ?? 'Other').toLowerCase() == unit.toLowerCase())
      .length;

  List<StaffMember> _filteredStaff(List<StaffMember> list) {
    switch (_selectedCategory) {
      case _AkpCategory.all:
        return list;
      case _AkpCategory.it:
        return list.where((m) => m.akpCategory == 'IT').toList();
      case _AkpCategory.office:
        return list.where((m) => m.akpCategory == 'Office').toList();
      case _AkpCategory.other:
        return list
            .where((m) => m.akpCategory == null || m.akpCategory == 'Other')
            .toList();
    }
  }

  Future<void> _openAddAkpDialog() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    var selectedUnit = 'IT';
    String? errorText;

    try {
      final result =
          await showDialog<({String name, String email, String unit})>(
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
                  'Add support staff (AKP)',
                  style: ts(17, w: FontWeight.w600),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'AKP staff can onboard using a personal email and follow AKP shift rules.',
                        style: ts(12, color: C.muted),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        style: ts(14),
                        decoration: InputDecoration(
                          labelText: 'Full name',
                          hintText: 'e.g. Aina binti Mansor',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: ts(14),
                        decoration: InputDecoration(
                          labelText: 'Personal email',
                          hintText: 'e.g. aina.mansor@gmail.com',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Unit / Category',
                        style: ts(12, w: FontWeight.w500, color: C.muted),
                      ),
                      const SizedBox(height: 6),
                      PickerField(
                        value: selectedUnit,
                        options: const ['IT', 'Office', 'Other'],
                        onChanged: (val) {
                          setDialogState(() {
                            selectedUnit = val;
                            errorText = null;
                          });
                        },
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 10),
                        NoteBox(
                          Icons.error_outline,
                          errorText!,
                          fg: C.red,
                          bg: C.redBg,
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text('Cancel', style: ts(14, color: C.muted)),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.primary),
                    onPressed: () {
                      final name = nameController.text.trim();
                      final email = emailController.text.trim().toLowerCase();

                      if (name.isEmpty || email.isEmpty) {
                        setDialogState(() {
                          errorText =
                              'Please enter both full name and personal email.';
                        });
                        return;
                      }

                      Navigator.of(dialogContext)
                          .pop((name: name, email: email, unit: selectedUnit));
                    },
                    child: Text(
                      'Add staff',
                      style: ts(14, w: FontWeight.w500, color: Colors.white),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result != null && mounted) {
        app.addStaff(
          name: result.name,
          email: result.email,
          role: UserRole.akp,
          akpCategory: result.unit,
        );
        toast(context, 'Added ${result.name} (${result.unit})');
      }
    } finally {
      nameController.dispose();
      emailController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final akpList = app.akpStaff;
        final totalCount = akpList.length;
        final itCount = _countForUnit(akpList, 'IT');
        final officeCount = _countForUnit(akpList, 'Office');
        final otherCount = _countForUnit(akpList, 'Other');
        final visibleStaff = _filteredStaff(akpList);

        final chips = <({
          _AkpCategory category,
          String label,
          int count,
        })>[
          (category: _AkpCategory.all, label: 'All', count: totalCount),
          (category: _AkpCategory.it, label: 'IT', count: itCount),
          (category: _AkpCategory.office, label: 'Office', count: officeCount),
          (category: _AkpCategory.other, label: 'Other', count: otherCount),
        ];

        return Screen(
          child: PageBody(
            footer: [
              AppButton(
                'Add support staff',
                icon: Icons.person_add_alt_1_outlined,
                onTap: _openAddAkpDialog,
              ),
            ],
            children: [
              const BackHeader('Support staff (AKP)'),
              Heading(
                'Support staff (AKP)',
                sub:
                    'Late after ${app.akpLateStr} (${app.akpGraceMin}m grace) · Early before ${app.akpEarlyStr}',
                badge: Pill(
                  '${app.language} · AKP',
                  fg: C.blue,
                  bg: C.blueBg,
                ),
              ),
              Row(
                children: [
                  Expanded(child: StatCard('Total AKP', '$totalCount')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard('IT / Office', '${itCount + officeCount}'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final chip in chips)
                    ChoiceChip(
                      label: Text(
                        '${chip.label} ${chip.count}',
                        style: ts(
                          12,
                          w: _selectedCategory == chip.category
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: _selectedCategory == chip.category
                              ? C.blue
                              : C.ink,
                        ),
                      ),
                      selected: _selectedCategory == chip.category,
                      selectedColor: C.blueBg,
                      backgroundColor: C.surface,
                      side: BorderSide(
                        color: _selectedCategory == chip.category
                            ? C.blueLine
                            : C.line,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = chip.category;
                        });
                      },
                    ),
                ],
              ),
              if (visibleStaff.isEmpty)
                NoteBox(
                  Icons.info_outline,
                  'No support staff found in this category.',
                  fg: C.muted,
                  bg: C.surface,
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < visibleStaff.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _AkpStaffTile(member: visibleStaff[i]),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AkpStaffTile extends StatelessWidget {
  final StaffMember member;
  const _AkpStaffTile({required this.member});

  @override
  Widget build(BuildContext context) {
    final isInvited = member.accountStatus == 'Invited';
    final unit = member.akpCategory ?? 'Other';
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
              unit.substring(0, 1).toUpperCase(),
              style: ts(13, w: FontWeight.w600, color: C.blue),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: ts(14, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  'Support Staff · $unit',
                  style: ts(12, color: C.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  member.email,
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
