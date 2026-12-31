import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

class AdminRulesScreen extends StatefulWidget {
  const AdminRulesScreen({super.key});

  @override
  State<AdminRulesScreen> createState() => _AdminRulesScreenState();
}

class _AdminRulesScreenState extends State<AdminRulesScreen> {
  bool forAkp = false;
  late int lateMin;
  late int graceMin;
  late int earlyMin;
  late int qrSec;

  @override
  void initState() {
    super.initState();
    qrSec = app.qrRefreshSeconds;
    _loadRole(false);
  }

  void _loadRole(bool akp) {
    forAkp = akp;
    lateMin = akp ? app.akpLateMin : app.teacherLateMin;
    graceMin = akp ? app.akpGraceMin : app.teacherGraceMin;
    earlyMin = akp ? app.akpEarlyMin : app.teacherEarlyMin;
  }

  Widget _roleTab(String label, bool akp) {
    final sel = forAkp == akp;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _loadRole(akp)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? C.blueBg : C.bg,
            border: Border.all(color: sel ? C.blueLine : C.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: ts(13, w: FontWeight.w500, color: sel ? C.blue : C.ink),
          ),
        ),
      ),
    );
  }

  Widget _stepperRow(
    String label,
    String value,
    VoidCallback onMinus,
    VoidCallback onPlus,
  ) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: ts(13, color: C.muted)),
          Row(children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 20),
              onPressed: onMinus,
            ),
            SizedBox(
              width: 78,
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: ts(14, w: FontWeight.w600),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 20),
              onPressed: onPlus,
            ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Screen(
          child: PageBody(
            footer: [
              AppButton(tr('Save changes'), onTap: () {
                app.updateRules(
                  forAkp: forAkp,
                  lateMin: lateMin,
                  graceMin: graceMin,
                  earlyMin: earlyMin,
                  qrSeconds: qrSec,
                );
                Navigator.of(context).pop();
                toast(context, tr('Attendance rules saved'));
              }),
            ],
            children: [
              BackHeader(tr('Attendance rules')),
              Row(children: [
                Text('${tr('Rules for')}  ', style: ts(13, color: C.muted)),
                _roleTab(tr('Teachers'), false),
                const SizedBox(width: 8),
                _roleTab(tr('Support staff (AKP)'), true),
              ]),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Late arrival'), style: ts(13, w: FontWeight.w600)),
                    _stepperRow(
                      tr('Late after'),
                      formatMinutes(lateMin),
                      () => setState(() => lateMin -= 5),
                      () => setState(() => lateMin += 5),
                    ),
                    _stepperRow(
                      tr('Grace period'),
                      '$graceMin ${tr('min')}',
                      () => setState(() {
                        if (graceMin > 0) graceMin -= 5;
                      }),
                      () => setState(() => graceMin += 5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Early departure'),
                        style: ts(13, w: FontWeight.w600)),
                    _stepperRow(
                      tr('Left early before'),
                      formatMinutes(earlyMin),
                      () => setState(() => earlyMin -= 5),
                      () => setState(() => earlyMin += 5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: C.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('QR code'), style: ts(13, w: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr('New code every'),
                            style: ts(13, color: C.muted)),
                        Wrap(spacing: 6, children: [
                          for (final sec in const [3, 4, 5])
                            ChoiceChip(
                              label: Text('$sec s', style: ts(12)),
                              selected: qrSec == sec,
                              selectedColor: C.blueBg,
                              onSelected: (_) => setState(() => qrSec = sec),
                            ),
                        ]),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                tr('Changes apply to new scans right after saving. Past records keep the old rules.'),
                style: ts(12, color: C.hint),
              ),
            ],
          ),
        ),
      );
}
