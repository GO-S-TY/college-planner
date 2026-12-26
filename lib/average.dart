import 'package:flutter/material.dart';

import 'forms.dart';
import 'icons.dart';
import 'main.dart';
import 'models.dart';
import 'pages.dart';
import 'store.dart';
import 'ui.dart';

/* ======================= CUMULATIVE AVERAGE ======================= */

const stageNames = ['First year', 'Second year', 'Third year', 'Fourth year'];
const semesterNames = ['Fall semester', 'Spring semester'];

/// Soft colors for the grade bands, best (A) to worst (F).
const bandColors = ['#8fc9a3', '#a9c98a', '#c9c27f', '#d9b07f', '#d99a80', '#d98585', '#c96a75'];
Color bandColor(String code) {
  final i = gradeScale.indexWhere((b) => b.code == code);
  if (i < 0) return C.muted;
  final c = hexColor(bandColors[i]);
  return C.light ? Color.lerp(c, Colors.black, .38)! : c; // darker on light themes so it stays readable
}

String pct(double? v) => v == null ? '–' : '${v.toStringAsFixed(2)}%';

Widget averagePage(ShellState a) {
  final s = a.store;
  final all = s.gpa;
  final total = weightedAverage(all);
  final band = total.avg == null ? null : bandForAverage(total.avg!);

  Widget stageChip(int st) {
    final r = weightedAverage(all.where((c) => c.stage == st));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('STAGE $st', style: ts(11, w: w8, c: C.muted, ls: .6)),
        const SizedBox(height: 2),
        Text(pct(r.avg), style: ts(18, w: w8, c: r.avg == null ? C.muted : bandColor(bandForAverage(r.avg!).code))),
      ]),
    );
  }

  final hero = Panel(
    gradient: C.hero,
    border: Colors.transparent,
    padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [SketchIcon('star', size: 18, color: C.red), const SizedBox(width: 8), Flexible(child: Text('CUMULATIVE AVERAGE · LOWEST POSSIBLE', style: ts(12.5, w: w8, c: C.red, ls: .8)))]),
      const SizedBox(height: 10),
      Wrap(spacing: 18, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.end, children: [
        Text(pct(total.avg), style: ts(46, w: w8, h: 1)),
        if (band != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: bandColor(band.code).withValues(alpha: .22), borderRadius: BorderRadius.circular(99)),
              child: Text('${band.name} · ${band.code}', style: ts(14, w: w8, c: bandColor(band.code))),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      Text(
        total.count == 0
            ? 'Add your courses below and pick a grade for each one.'
            : 'From ${total.count} graded course${total.count == 1 ? '' : 's'} · ${fmtN(total.units)} units',
        style: ts(14.5, c: C.body),
      ),
      const SizedBox(height: 18),
      Wrap(spacing: 10, runSpacing: 10, children: [for (var st = 1; st <= 4; st++) stageChip(st)]),
      const SizedBox(height: 18),
      Row(children: [
        Text('Units done', style: ts(12.5, w: w8, c: C.muted)),
        const Spacer(),
        Text('${fmtN(total.units)} / 240', style: ts(12.5, w: w8, c: C.muted)),
      ]),
      const SizedBox(height: 6),
      Progress((total.units / 240).clamp(0, 1).toDouble(), track: const Color(0x40000000)),
    ]),
  );

  final legend = Panel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const CardTitle('How it is calculated'),
      Text('Average = sum of (course units × mark) ÷ sum of units', style: ts(15, w: w8)),
      const SizedBox(height: 6),
      Text(
        'When you only pick a grade, the lowest mark of its range is counted (Excellent = 90, Very Good = 80 ...), so this is your lowest possible average. '
        'If you know the exact mark, type it in the Mark box and it is used instead. '
        'Courses with no grade yet are left out.',
        style: ts(13.5, c: C.body, h: 1.5),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final b in gradeScale)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: bandColor(b.code).withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '${b.code}  ', style: ts(12.5, w: w8, c: bandColor(b.code))),
              TextSpan(text: '${b.name}  ', style: ts(12.5, w: w7, c: C.text)),
              TextSpan(text: '${b.range} → ${fmtN(b.value)}', style: ts(12, w: w7, c: C.muted)),
            ])),
          ),
      ]),
    ]),
  );

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    hero,
    gap(),
    for (var st = 1; st <= 4; st++) ...[_stagePanel(a, st), gap()],
    legend,
  ]);
}

Widget _stagePanel(ShellState a, int st) {
  final s = a.store;
  final list = s.gpa.where((c) => c.stage == st).toList();
  final r = weightedAverage(list);
  final b = r.avg == null ? null : bandForAverage(r.avg!);

  Future<void> addCourse(int sem) async {
    s.gpa.add(GpaCourse(id: uid(), stage: st, semester: sem));
    await s.changed();
  }

  Future<void> addMySubjects() async {
    final have = list.map((c) => c.name.trim().toLowerCase()).toSet();
    var n = 0;
    for (final c in s.data.courses) {
      if (have.contains(c.name.trim().toLowerCase())) continue;
      final u = double.tryParse(c.credits);
      s.gpa.add(GpaCourse(id: uid(), stage: st, semester: 1, name: c.name, units: u ?? 5));
      n++;
    }
    await s.changed();
    if (a.mounted) toast(a.context, n == 0 ? 'Your subjects are already here' : 'Added $n subject${n == 1 ? '' : 's'}');
  }

  Widget semester(int sem) {
    final rows = list.where((c) => c.semester == sem).toList();
    final sr = weightedAverage(rows);
    final units = rows.fold<double>(0, (t, c) => t + c.units);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.only(bottom: 8),
        margin: const EdgeInsets.only(top: 14, bottom: 4),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          Expanded(child: Text(semesterNames[sem - 1].toUpperCase(), style: ts(12, w: w8, c: C.muted, ls: .6))),
          Text(
            '${pct(sr.avg)}  ·  ${fmtN(units)} units${units > 30 ? '  (max 30)' : ''}',
            style: ts(12, w: w8, c: units > 30 ? C.red : C.orangeD),
          ),
        ]),
      ),
      if (rows.isNotEmpty && a.wide)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Row(children: [
            Expanded(child: Text('Course', style: ts(11.5, w: w8, c: C.muted))),
            SizedBox(width: _unitsW, child: Text('Units', style: ts(11.5, w: w8, c: C.muted))),
            const SizedBox(width: 10),
            SizedBox(width: _gradeW, child: Text('Grade', style: ts(11.5, w: w8, c: C.muted))),
            const SizedBox(width: 10),
            SizedBox(width: _markW, child: Text('Mark', style: ts(11.5, w: w8, c: C.muted))),
            const SizedBox(width: 44),
          ]),
        ),
      for (final c in rows) GpaRow(key: ValueKey(c.id), store: s, course: c, wide: a.wide),
      const SizedBox(height: 8),
      Align(alignment: Alignment.centerLeft, child: SoftButton('Add course', icon: 'plus', onTap: () => addCourse(sem))),
    ]);
  }

  return Panel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 10, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Stage $st', style: ts(19, w: w8)),
          muted(stageNames[st - 1], size: 13, w: w7),
        ]),
        SoftButton('Add my subjects', icon: 'cap', onTap: addMySubjects),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(pct(r.avg), style: ts(24, w: w8, c: b == null ? C.muted : bandColor(b.code))),
          muted(b == null ? 'no grades yet' : '${b.name} · ${fmtN(r.units)} units', size: 12, w: w7),
        ]),
      ]),
      semester(1),
      semester(2),
    ]),
  );
}

const _unitsW = 74.0, _gradeW = 210.0, _markW = 74.0;

/// One editable course line: name, units, grade, optional exact mark.
class GpaRow extends StatefulWidget {
  final Store store;
  final GpaCourse course;
  final bool wide;
  const GpaRow({super.key, required this.store, required this.course, required this.wide});
  @override
  State<GpaRow> createState() => _GpaRowState();
}

class _GpaRowState extends State<GpaRow> {
  late final name = TextEditingController(text: widget.course.name);
  late final units = TextEditingController(text: fmtN(widget.course.units));
  late final mark = TextEditingController(text: widget.course.mark == null ? '' : fmtN(widget.course.mark!));

  GpaCourse get c => widget.course;

  @override
  void dispose() {
    name.dispose();
    units.dispose();
    mark.dispose();
    super.dispose();
  }

  void save() => widget.store.changed();

  InputDecoration _d(String hint) => deco(hint).copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11));

  @override
  Widget build(BuildContext context) {
    final v = c.value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Builder(builder: (context) {
        final cells = _cells(v);
        if (widget.wide) return Row(children: [...cells]);
        // phones: the name on its own line, then units, grade and mark
        return Column(children: [
          Row(children: [cells[0], cells[7], cells[8]]),
          const SizedBox(height: 6),
          Row(children: [cells[2], cells[1], Expanded(child: cells[4]), cells[5], cells[6]]),
        ]);
      }),
    );
  }

  List<Widget> _cells(double? v) => [
        Expanded(
          child: TextField(
            controller: name,
            style: ts(14, w: FontWeight.w600),
            cursorColor: C.orange,
            decoration: _d('Course name'),
            onChanged: (t) {
              c.name = t;
              save();
            },
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: _unitsW,
          child: TextField(
            controller: units,
            style: ts(14, w: FontWeight.w600),
            cursorColor: C.orange,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _d('5'),
            onChanged: (t) {
              final u = double.tryParse(t.trim().replaceAll(',', '.'));
              if (u == null) return;
              c.units = u.clamp(0, 60).toDouble();
              save();
            },
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: _gradeW,
          child: dropdown<String>(c.grade, [
            ('', 'Pick grade'),
            for (final b in gradeScale) (b.code, '${b.code} · ${b.name}'),
          ], (g) {
            c.grade = g;
            // a picked grade wins over a mark from another band
            if (c.mark != null && bandForMark(c.mark!).code != g) {
              c.mark = null;
              mark.text = '';
            }
            save();
          }),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: _markW,
          child: TextField(
            controller: mark,
            style: ts(14, w: FontWeight.w600),
            cursorColor: C.orange,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _d(v == null ? '–' : fmtN(v)),
            onChanged: (t) {
              final m = double.tryParse(t.trim().replaceAll(',', '.'));
              if (t.trim().isEmpty) {
                c.mark = null;
              } else if (m != null) {
                c.mark = m.clamp(0, 100).toDouble();
                c.grade = bandForMark(c.mark!).code;
              }
              save();
            },
          ),
        ),
        const SizedBox(width: 6),
        IconBtn('trash', tooltip: 'Remove course', onTap: () async {
          widget.store.gpa.remove(c);
          await widget.store.changed();
        }),
      ];
}
