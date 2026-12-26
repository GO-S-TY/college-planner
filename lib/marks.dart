import 'package:flutter/material.dart';

import 'forms.dart';
import 'models.dart';
import 'store.dart';
import 'ui.dart';

/// One line: "3 quizzes · 5 homework · 50 before the final + 50 in it".
String describeScheme(GradeScheme m) {
  if (m.items.isEmpty) return 'Not set up yet.';
  final parts = [
    for (final (id, heading, _) in gradeGroups)
      if (m.items.where((i) => i.group == id).length case final n when n > 0) '$heading: $n',
  ];
  return '${parts.join(' · ')}. ${fmtN(m.coursework)} marks${m.finalMax > 0 ? ' + ${fmtN(m.finalMax)} for the final' : ', no final'}.';
}

/// Lets the user decide what counts and how many marks each item is worth.
/// Without a [course] it edits the marks that new subjects start with.
Future<void> openMarks(BuildContext context, Store store, {Course? course}) => showDialog(
      context: context,
      barrierColor: const Color(0x990A0608),
      builder: (_) => MarksForm(store: store, course: course),
    );

class _Row {
  final String key, group;
  final TextEditingController name, max;
  _Row(this.key, this.group, String name, String max) : name = TextEditingController(text: name), max = TextEditingController(text: max);
  void dispose() {
    name.dispose();
    max.dispose();
  }
}

class MarksForm extends StatefulWidget {
  final Store store;
  final Course? course;
  const MarksForm({super.key, required this.store, this.course});
  @override
  State<MarksForm> createState() => _MarksFormState();
}

class _MarksFormState extends State<MarksForm> {
  final rows = <_Row>[], removed = <_Row>[];
  final finalMax = TextEditingController();
  late bool everywhere;
  String? error;

  Store get s => widget.store;

  @override
  void initState() {
    super.initState();
    _fill(widget.course?.scheme ?? s.scheme);
    // the first time, most people want the same marks for every subject
    everywhere = widget.course == null || s.scheme.items.isEmpty;
  }

  void _fill(GradeScheme m) {
    rows.addAll([for (final i in m.items) _Row(i.key, i.group, i.label, fmtN(i.max))]);
    finalMax.text = fmtN(m.finalMax);
  }

  @override
  void dispose() {
    for (final r in [...rows, ...removed]) {
      r.dispose();
    }
    finalMax.dispose();
    super.dispose();
  }

  static double? _num(TextEditingController c) {
    final v = double.tryParse(c.text.trim().replaceAll(',', '.'));
    return v == null || !v.isFinite || v < 0 || v > 1000 ? null : v;
  }

  double _sum(Iterable<_Row> l) => l.fold(0, (a, r) => a + (_num(r.max) ?? 0));

  void _add(String group, String noun) {
    final same = rows.where((r) => r.group == group).toList();
    var n = same.length + 1;
    while (same.any((r) => r.name.text.trim() == '$noun $n')) {
      n++;
    }
    setState(() => rows.add(_Row(uid(), group, '$noun $n', same.isEmpty ? '' : same.last.max.text)));
  }

  Future<void> _save() async {
    void fail(String m) => setState(() => error = m);
    final items = <GradeItem>[];
    for (final (id, heading, noun) in gradeGroups) {
      for (final r in rows.where((r) => r.group == id)) {
        final name = r.name.text.trim().isEmpty ? noun : r.name.text.trim();
        final max = _num(r.max);
        if (max == null || max == 0) return fail('$heading: type how many marks "$name" is worth, from 1 to 1000.');
        items.add(GradeItem(r.key, name, max, id));
      }
    }
    final fin = finalMax.text.trim().isEmpty ? 0.0 : _num(finalMax);
    if (fin == null) return fail('Type the final exam marks, from 0 to 1000.');
    final scheme = GradeScheme(items, fin);

    final targets = everywhere ? s.data.courses.toList() : [?widget.course];
    final fits = {for (final c in targets) c: fitMarks(c, scheme)};
    String names(List<String> Function(MarksFit) pick) =>
        [for (final e in fits.entries) if (pick(e.value).isNotEmpty) '${e.key.name}: ${pick(e.value).join(', ')}'].join('\n');
    final over = names((f) => f.over);
    if (over.isNotEmpty) return fail('You already entered marks higher than this:\n$over');
    final lost = names((f) => f.lost);
    if (lost.isNotEmpty && !await confirmDialog(context, 'This also deletes marks you already entered:\n$lost', ok: 'Delete them')) return;

    for (final e in fits.entries) {
      e.key
        ..scheme = scheme
        ..grades = e.value.grades;
    }
    if (everywhere || widget.course == null) s.scheme = scheme;
    await s.changed();
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, 'Marks system saved');
  }

  Widget _marksField(TextEditingController c, String hint) =>
      SizedBox(width: 82, child: input(c, hint, number: true, onChanged: (_) => setState(() => error = null)));

  @override
  Widget build(BuildContext context) {
    final cw = _sum(rows), fin = _num(finalMax) ?? 0, total = cw + fin;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text('Marks system', style: ts(21, w: w8))),
              IconBtn('x', size: 20, onTap: () => Navigator.pop(context)),
            ]),
            Text(widget.course?.name ?? 'For your subjects and new ones', style: ts(13.5, c: C.muted, w: w7)),
            const SizedBox(height: 10),
            Text('Add what counts and type how many marks each one is worth.', style: ts(13.5, c: C.body, h: 1.4)),
            if (rows.isEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: SoftButton('Fill in 50 + 50 (Bologna)', onTap: () => setState(() => _fill(standardScheme))),
              ),
            ],
            for (final (id, heading, noun) in gradeGroups) ...[
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(heading, style: ts(14.5, w: w8))),
                if (rows.any((r) => r.group == id))
                  Padding(padding: const EdgeInsets.only(right: 12), child: Text(fmtN(_sum(rows.where((r) => r.group == id))), style: ts(13, w: w8, c: C.orangeD))),
                SoftButton('Add', key: ValueKey('add-$id'), icon: 'plus', onTap: () => _add(id, noun)),
              ]),
              for (final r in rows.where((r) => r.group == id))
                Padding(
                  key: ValueKey(r.key),
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(child: input(r.name, noun)),
                    const SizedBox(width: 8),
                    _marksField(r.max, 'Marks'),
                    IconBtn('trash', tooltip: 'Remove', onTap: () => setState(() {
                          rows.remove(r);
                          removed.add(r);
                        })),
                  ]),
                ),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Text('Final exam', style: ts(14.5, w: w8))),
              _marksField(finalMax, '0'),
              const SizedBox(width: 32),
            ]),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.soft, border: Border.all(color: C.line, width: 1.5), borderRadius: BorderRadius.circular(4)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${fmtN(cw)} before the final + ${fmtN(fin)} final = ${fmtN(total)}', style: ts(14.5, w: w8, c: total == 100 ? C.orangeD : C.redD)),
                if (total != 100 && total > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Subjects usually add up to 100. You can still save this: grades then count as a percent of ${fmtN(total)}.', style: ts(12.5, c: C.muted, h: 1.4)),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            if (widget.course != null || s.data.courses.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => everywhere = !everywhere),
                child: Row(children: [
                  Checkbox(value: everywhere, onChanged: (v) => setState(() => everywhere = v == true)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.course != null ? 'Use for all my subjects and new ones' : 'Also change the subjects I already have',
                      style: ts(13.5, w: w7),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 10),
            if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: ts(13.5, c: C.red, w: w7))),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              SoftButton('Cancel', small: false, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 10),
              GradButton('Save', onTap: _save),
            ]),
          ]),
        ),
      ),
    );
  }
}
