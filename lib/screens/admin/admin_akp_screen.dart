import 'package:flutter/material.dart';
import '../../core/theme.dart'; // Shared UI widgets and colors
import '../../state/app_state.dart'; // Shared app state (shift rules, language)

// Filter chip options for the AKP list
enum _AkpCategory { all, it, office, other }

// Model representing one AKP support staff member
class _AkpStaffMember {
  final String id;
  final String name;
  final String unit; // 'IT', 'Office', or 'Other'
  final String email;
  final String roleSubtitle;
  final String status; // 'Active' or 'Invited'

  const _AkpStaffMember({
    required this.id,
    required this.name,
    required this.unit,
    required this.email,
    required this.roleSubtitle,
    required this.status,
  });
}

// Keep class name intact for navigation from admin screens
class AdminAkpScreen extends StatefulWidget {
  const AdminAkpScreen({super.key});

  @override
  State<AdminAkpScreen> createState() => _AdminAkpScreenState();
}

class _AdminAkpScreenState extends State<AdminAkpScreen> {
  // Currently selected filter chip
  _AkpCategory _selectedCategory = _AkpCategory.all;

  // Initial AKP staff list (grows when new staff are added via dialog)
  final List<_AkpStaffMember> _akpStaff = [
    const _AkpStaffMember(
      id: 'AKP-01',
      name: 'Hafiz bin Razak',
      unit: 'IT',
      email: 'hafiz.razak@gmail.com',
      roleSubtitle: 'IT Support',
      status: 'Active',
    ),
    const _AkpStaffMember(
      id: 'AKP-02',
      name: 'Nadia binti Salleh',
      unit: 'IT',
      email: 'nadia.salleh@yahoo.com',
      roleSubtitle: 'Lab & AV Technician',
      status: 'Active',
    ),
    const _AkpStaffMember(
      id: 'AKP-03',
      name: 'Salmah binti Daud',
      unit: 'Office',
      email: 'salmah.daud@gmail.com',
      roleSubtitle: 'Senior Clerk',
      status: 'Active',
    ),
    const _AkpStaffMember(
      id: 'AKP-04',
      name: 'Farid bin Hassan',
      unit: 'Office',
      email: 'farid.hassan@gmail.com',
      roleSubtitle: 'Finance Assistant',
      status: 'Active',
    ),
    const _AkpStaffMember(
      id: 'AKP-05',
      name: 'Mei Ling Tan',
      unit: 'Other',
      email: 'meiling.tan@gmail.com',
      roleSubtitle: 'Preschool Assistant',
      status: 'Active',
    ),
    const _AkpStaffMember(
      id: 'AKP-06',
      name: 'Roslan bin Awang',
      unit: 'Other',
      email: 'roslan.awang@gmail.com',
      roleSubtitle: 'School Operations',
      status: 'Invited',
    ),
  ];

  // Count how many AKP staff belong to a specific unit ('IT', 'Office', 'Other')
  int _countForUnit(String unit) =>
      _akpStaff.where((m) => m.unit.toLowerCase() == unit.toLowerCase()).length;

  // Return only AKP staff matching the active chip filter
  List<_AkpStaffMember> get _filteredStaff {
    switch (_selectedCategory) {
      case _AkpCategory.all:
        return List<_AkpStaffMember>.unmodifiable(_akpStaff);
      case _AkpCategory.it:
        return _akpStaff.where((m) => m.unit == 'IT').toList();
      case _AkpCategory.office:
        return _akpStaff.where((m) => m.unit == 'Office').toList();
      case _AkpCategory.other:
        return _akpStaff.where((m) => m.unit == 'Other').toList();
    }
  }

  // Open popup dialog to add a new AKP staff member
  Future<void> _openAddAkpDialog() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final roleController = TextEditingController();
    var selectedUnit = 'IT';
    String? errorText;

    try {
      final created = await showDialog<_AkpStaffMember>(
        context: context,
        builder: (dialogContext) {
          // StatefulBuilder lets the dialog update form fields/errors locally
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
                      const SizedBox(height: 10),
                      TextField(
                        controller: roleController,
                        style: ts(14),
                        decoration: InputDecoration(
                          labelText: 'Job role / title',
                          hintText: 'e.g. Clerk or Preschool Assistant',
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
                      // Dropdown picker for unit category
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
                      final email = emailController.text.trim();
                      final role = roleController.text.trim();

                      // Require name and email before adding the staff member
                      if (name.isEmpty || email.isEmpty) {
                        setDialogState(() {
                          errorText =
                              'Please enter both full name and personal email.';
                        });
                        return;
                      }

                      final nextIndex = _akpStaff.length + 1;
                      final member = _AkpStaffMember(
                        id: 'AKP-${nextIndex.toString().padLeft(2, '0')}',
                        name: name,
                        unit: selectedUnit,
                        email: email,
                        roleSubtitle:
                            role.isEmpty ? '$selectedUnit Support Staff' : role,
                        status: 'Invited',
                      );
                      Navigator.of(dialogContext).pop(member);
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

      // Save the newly added AKP member and refresh the UI
      if (created != null && mounted) {
        setState(() {
          _akpStaff.add(created);
        });
        toast(context, 'Added ${created.name} (${created.unit})');
      }
    } finally {
      // Dispose controllers to prevent memory leaks or modal disposal crashes
      nameController.dispose();
      emailController.dispose();
      roleController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild automatically when shared `app` state notifies listeners
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final totalCount = _akpStaff.length;
        final itCount = _countForUnit('IT');
        final officeCount = _countForUnit('Office');
        final otherCount = _countForUnit('Other');
        final visibleStaff = _filteredStaff;

        // Live chip labels and counts calculated from current list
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
              // Summary cards at the top
              Row(
                children: [
                  Expanded(child: StatCard('Total AKP', '$totalCount')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard('IT / Office', '${itCount + officeCount}'),
                  ),
                ],
              ),
              // Category filter chips with live counts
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
              // Empty message or list of filtered AKP staff cards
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

// Single row/card displaying one AKP staff member
class _AkpStaffTile extends StatelessWidget {
  final _AkpStaffMember member;
  const _AkpStaffTile({required this.member});

  @override
  Widget build(BuildContext context) {
    final isInvited = member.status == 'Invited';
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
              member.unit.substring(0, 1).toUpperCase(),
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
                  '${member.roleSubtitle} · ${member.unit}',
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
