import 'package:flutter/material.dart';

import 'backend.dart';
import 'dates.dart';
import 'icons.dart';
import 'models.dart';
import 'store.dart';
import 'ui.dart';

const newSubjectValue = '__new';

InputDecoration deco(String hint) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: 1.5));
  return InputDecoration(
    hintText: hint,
    hintStyle: ts(14.5, c: C.muted.withValues(alpha: .75), w: FontWeight.w500),
    filled: true,
    fillColor: C.soft,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: b(C.line),
    enabledBorder: b(C.line),
    focusedBorder: b(C.orange),
  );
}

class Field extends StatelessWidget {
  final String label;
  final Widget child;
  const Field(this.label, this.child, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: ts(13, w: w8, c: C.muted)),
          const SizedBox(height: 7),
          child,
        ]),
      );
}

Widget two(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);

TextField input(TextEditingController c, String hint, {int lines = 1, bool number = false, bool autofocus = false, ValueChanged<String>? onSubmit, ValueChanged<String>? onChanged}) =>
    TextField(
      controller: c,
      autofocus: autofocus,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 4,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : (lines > 1 ? TextInputType.multiline : TextInputType.text),
      style: ts(14.5, w: FontWeight.w500),
      cursorColor: C.orange,
      decoration: deco(hint),
      onSubmitted: onSubmit,
      onChanged: onChanged,
    );

class _PickerBox extends StatelessWidget {
  final String text, hint, icon;
  final VoidCallback onTap;
  const _PickerBox({required this.text, required this.hint, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Hoverable(
        onTap: onTap,
        builder: (h) => InputDecorator(
          decoration: deco(hint).copyWith(enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: h ? C.peach : C.line, width: 1.5))),
          isEmpty: text.isEmpty,
          child: Row(children: [
            Expanded(child: Text(text, style: ts(14.5, w: FontWeight.w500))),
            SketchIcon(icon, size: 17, color: C.muted),
          ]),
        ),
      );
}

Widget datePickerField(BuildContext context, TextEditingController c, VoidCallback refresh) => _PickerBox(
      text: c.text.isEmpty ? '' : fmtLong(c.text),
      hint: 'Pick a date',
      icon: 'calendar',
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: parseDs(c.text) ?? today(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (d != null) {
          c.text = ds(d);
          refresh();
        }
      },
    );

Widget timePickerField(BuildContext context, TextEditingController c, VoidCallback refresh) => _PickerBox(
      text: c.text.isEmpty ? '' : fmtTime(c.text),
      hint: 'Pick a time',
      icon: 'clock',
      onTap: () async {
        final (h, m) = c.text.isEmpty ? (9, 0) : parseHm(c.text);
        final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: h, minute: m));
        if (t != null) {
          c.text = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
          refresh();
        }
      },
    );

Widget dropdown<T>(T value, List<(T, String)> items, ValueChanged<T> onChanged) => InputDecorator(
      decoration: deco('').copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: C.soft2,
          borderRadius: BorderRadius.circular(14),
          icon: SketchIcon('chevR', size: 16, color: C.muted),
          style: ts(14.5, w: FontWeight.w500),
          items: [for (final (v, l) in items) DropdownMenuItem<T>(value: v, child: Text(l, overflow: TextOverflow.ellipsis))],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );

/// Opens the add/edit form for a task, exam, lesson, course (subject) or session.
Future<void> openForm(BuildContext context, Store store, String type, {String? id, Map<String, String> preset = const {}, String defaultCourse = ''}) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x990A0608),
    builder: (_) => ItemForm(store: store, type: type, id: id, preset: preset, defaultCourse: defaultCourse),
  );
}

class ItemForm extends StatefulWidget {
  final Store store;
  final String type;
  final String? id;
  final Map<String, String> preset;
  final String defaultCourse;
  const ItemForm({super.key, required this.store, required this.type, this.id, this.preset = const {}, this.defaultCourse = ''});
  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  final t = <String, TextEditingController>{};
  String courseId = '', priority = 'medium', color = courseColors[0], examType = 'quiz';
  // timetable class
  String kind = 'theory';
  int day = 0, period = 0;
  final newSubject = TextEditingController();
  final picked = <PickedFile>[];
  String? error;

  Store get s => widget.store;
  TextEditingController c(String k) => t.putIfAbsent(k, () => TextEditingController());

  @override
  void initState() {
    super.initState();
    final p = widget.preset;
    courseId = widget.defaultCourse;
    switch (widget.type) {
      case 'task':
        final x = s.data.tasks.where((e) => e.id == widget.id).firstOrNull;
        c('title').text = x?.title ?? '';
        c('due').text = x?.due ?? p['due'] ?? todayStr();
        priority = x?.priority ?? 'medium';
        courseId = x?.courseId ?? courseId;
      case 'exam':
        final x = s.data.exams.where((e) => e.id == widget.id).firstOrNull;
        c('title').text = x?.title ?? '';
        c('date').text = x?.date ?? p['date'] ?? todayStr();
        c('time').text = x?.time ?? '';
        c('room').text = x?.room ?? '';
        c('notes').text = x?.notes ?? '';
        examType = x?.type ?? 'quiz';
        color = x != null ? x.color : examTypeColor(examType);
        courseId = x?.courseId ?? courseId;
      case 'lesson':
        final x = s.data.lessons.where((e) => e.id == widget.id).firstOrNull;
        c('title').text = x?.title ?? '';
        c('date').text = x?.date ?? p['date'] ?? todayStr();
        c('notes').text = x?.notes ?? '';
        courseId = x?.courseId ?? courseId;
      case 'course':
        final x = s.course(widget.id ?? '');
        for (final k in ['name', 'code', 'credits', 'teacher', 'room', 'notes']) {
          c(k);
        }
        if (x != null) {
          t['name']!.text = x.name;
          t['code']!.text = x.code;
          t['credits']!.text = x.credits;
          t['teacher']!.text = x.teacher;
          t['room']!.text = x.room;
          t['notes']!.text = x.notes;
          color = x.color;
        } else {
          color = s.nextColor();
        }
      case 'session':
        final x = s.data.sessions.where((e) => e.id == widget.id).firstOrNull;
        c('title').text = x?.title ?? '';
        c('start').text = x?.start ?? '08:30';
        c('duration').text = '${x?.duration ?? 120}';
        courseId = x?.courseId ?? courseId;
      case 'class':
        final x = s.data.timetable.where((e) => e.id == widget.id).firstOrNull;
        day = x?.day ?? int.tryParse(p['day'] ?? '') ?? 0;
        period = x?.period ?? int.tryParse(p['period'] ?? '') ?? 0;
        kind = x?.kind ?? 'theory';
        c('teacher').text = x?.teacher ?? '';
        c('room').text = x?.room ?? '';
        color = x?.color ?? '';
        courseId = x?.courseId ?? (s.data.courses.isEmpty ? newSubjectValue : s.data.courses.first.id);
        if (period >= s.data.sessions.length) period = 0;
    }
    if (courseId.isNotEmpty && courseId != newSubjectValue && s.course(courseId) == null) courseId = '';
  }

  @override
  void dispose() {
    for (final x in t.values) {
      x.dispose();
    }
    newSubject.dispose();
    super.dispose();
  }

  String get _noun => switch (widget.type) {
        'course' => 'subject',
        'session' => 'period time',
        _ => widget.type,
      };

  Widget swatches(List<String> colors, {bool allowSubject = false, String noneLabel = 'Subject color'}) => Wrap(spacing: 10, runSpacing: 10, children: [
        if (allowSubject)
          Hoverable(
            tooltip: noneLabel == 'Subject color' ? 'Use the subject color' : 'No special color',
            onTap: () => setState(() => color = ''),
            builder: (h) => Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.isEmpty ? C.text : (h ? C.peach : C.line), width: color.isEmpty ? 3 : 1.5),
              ),
              child: Text(noneLabel, style: ts(12.5, w: w8, c: C.muted)),
            ),
          ),
        for (final col in colors)
          Hoverable(
            onTap: () => setState(() => color = col),
            builder: (h) => Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: hexColor(col),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color == col ? C.text : (h ? C.peach : C.surface), width: 3),
              ),
            ),
          ),
      ]);

  Widget subjectField({bool general = true}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        dropdown<String>(courseId, [
          if (general) ('', 'General'),
          for (final x in s.data.courses) (x.id, x.name),
          (newSubjectValue, '+ Create a new subject...'),
        ], (v) => setState(() => courseId = v)),
        if (courseId == newSubjectValue) ...[
          const SizedBox(height: 10),
          input(newSubject, 'New subject name, e.g. Physics I', autofocus: true),
        ],
      ]);

  List<Widget> fields() {
    void r() => setState(() {});
    switch (widget.type) {
      case 'task':
        return [
          Field('Task', input(c('title'), 'e.g. Finish lab report', autofocus: true, onSubmit: (_) => save())),
          two(Field('Subject', subjectField()), Field('Due date', datePickerField(context, c('due'), r))),
          Field('Importance', dropdown<String>(priority, const [('high', 'Important'), ('medium', 'Normal'), ('low', 'Low')], (v) => setState(() => priority = v))),
        ];
      case 'exam':
        return [
          Field('Exam name', input(c('title'), 'e.g. Quiz 2, Mid, Final', autofocus: true)),
          Field('Exam type', Wrap(spacing: 8, children: [
            for (final entry in const [('quiz', 'Quiz'), ('mid', 'Mid'), ('final', 'Final')])
              Pill(entry.$2, on: examType == entry.$1, onTap: () => setState(() { examType = entry.$1; color = examTypeColor(entry.$1); })),
          ])),
          Field('Subject', subjectField()),
          two(Field('Date', datePickerField(context, c('date'), r)), Field('Time', timePickerField(context, c('time'), r))),
          Field('Room / place', input(c('room'), 'e.g. Hall B12')),
          Field('What to study', input(c('notes'), 'Chapters, topics, what to bring...', lines: 3)),
          Field('Color (Quiz = normal, Mid = orange, Final = red)', swatches(examColors, allowSubject: true, noneLabel: 'Default')),
        ];
      case 'lesson':
        return [
          Field('Lesson title', input(c('title'), 'e.g. Lecture 3 - Derivatives', autofocus: true)),
          two(Field('Subject', subjectField()), Field('Date', datePickerField(context, c('date'), r))),
          Field('Notes', input(c('notes'), 'Key points from the lesson...', lines: 4)),
          Field(
            'Attach files (PDF, slides, images, anything)',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SoftButton(picked.isEmpty ? 'Choose files' : 'Add more files', icon: 'clip', onTap: () async {
                final f = await s.backend.pickFiles();
                if (f.isNotEmpty) setState(() => picked.addAll(f));
              }),
              for (final p in picked)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    SketchIcon('file', size: 16, color: C.orangeD),
                    const SizedBox(width: 8),
                    Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis, style: ts(13.5, w: w7))),
                    IconBtn('x', size: 14, onTap: () => setState(() => picked.remove(p))),
                  ]),
                ),
            ]),
          ),
        ];
      case 'course':
        return [
          Field('Subject name', input(c('name'), 'e.g. Physics I', autofocus: true)),
          two(Field('Subject code', input(c('code'), 'e.g. PHYS 101')), Field('Credits', input(c('credits'), 'e.g. 3', number: true))),
          Field('Teacher', input(c('teacher'), 'e.g. Dr. Smith')),
          Field('Room / building', input(c('room'), 'e.g. Science Bldg, Room 204')),
          Field('Color', swatches([...courseColors, ...ttColors])),
          Field('Notes', input(c('notes'), 'Office hours, textbook, grading, anything to remember', lines: 3)),
        ];
      case 'session':
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text('Which class is in this period is set on the Schedule page.', style: ts(13.5, c: C.muted)),
          ),
          two(Field('Starts at', timePickerField(context, c('start'), r)), Field('Length (minutes)', input(c('duration'), '120', number: true))),
        ];
      case 'class':
        final periods = s.sortedSessions();
        return [
          Field('Subject', subjectField(general: false)),
          two(
            Field('Type', dropdown<String>(kind, const [('theory', 'Theory'), ('lab', 'Lab'), ('', 'Other')], (v) => setState(() => kind = v))),
            Field('Day', dropdown<int>(day, [for (var i = 0; i < 5; i++) (i, schoolDays[i])], (v) => setState(() => day = v))),
          ),
          Field(
            'Period',
            dropdown<int>(period, [
              for (var i = 0; i < periods.length; i++)
                (i, '${i + 1}  ·  ${fmtTime(periods[i].start)} – ${clockLabel(parseHm(periods[i].start).$1, parseHm(periods[i].start).$2 + periods[i].duration)}'),
            ], (v) => setState(() => period = v)),
          ),
          two(Field('Teacher', input(c('teacher'), 'e.g. Dr. Smith')), Field('Room', input(c('room'), 'e.g. Room 3, Network lab'))),
          Field('Color', swatches(ttColors, allowSubject: true)),
        ];
    }
    return [];
  }

  Future<void> deleteClass() async {
    if (!await confirmDialog(context, 'Remove this class from the schedule?', ok: 'Remove')) return;
    s.data.timetable.removeWhere((e) => e.id == widget.id);
    await s.changed();
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, 'Class removed');
  }

  Future<void> save() async {
    final need = widget.type == 'course' ? 'name' : 'title';
    if (widget.type == 'class' && courseId == newSubjectValue && newSubject.text.trim().isEmpty) {
      setState(() => error = 'Please type the new subject name.');
      return;
    }
    if (widget.type != 'session' && widget.type != 'class' && c(need).text.trim().isEmpty) {
      setState(() => error = 'Please fill in the ${widget.type == 'course' ? 'subject name' : 'title'}.');
      return;
    }
    var cid = courseId;
    if (cid == newSubjectValue) {
      final nc = Course(id: uid(), name: newSubject.text.trim().isEmpty ? 'New subject' : newSubject.text.trim(), color: s.nextColor(), scheme: s.scheme);
      s.data.courses.add(nc);
      cid = nc.id;
    }
    String v(String k) => c(k).text.trim();
    final d = s.data;
    switch (widget.type) {
      case 'task':
        final x = d.tasks.where((e) => e.id == widget.id).firstOrNull ?? (Task(id: uid(), title: '')..also((n) => d.tasks.add(n)));
        x
          ..title = v('title')
          ..courseId = cid
          ..due = v('due')
          ..priority = priority;
      case 'exam':
        final x = d.exams.where((e) => e.id == widget.id).firstOrNull ?? (Exam(id: uid(), title: '', date: '')..also((n) => d.exams.add(n)));
        x
          ..title = v('title')
          ..courseId = cid
          ..date = v('date').isEmpty ? todayStr() : v('date')
          ..time = v('time')
          ..room = v('room')
          ..notes = v('notes')
          ..type = examType
          ..color = color;
      case 'lesson':
        final x = d.lessons.where((e) => e.id == widget.id).firstOrNull ?? (Lesson(id: uid(), title: '')..also((n) => d.lessons.add(n)));
        x
          ..title = v('title')
          ..courseId = cid
          ..date = v('date')
          ..notes = c('notes').text;
        if (picked.isNotEmpty) await s.addFiles(x, picked);
      case 'course':
        final x = s.course(widget.id ?? '') ?? (Course(id: uid(), name: '', scheme: s.scheme)..also((n) => d.courses.add(n)));
        x
          ..name = v('name')
          ..code = v('code')
          ..credits = v('credits')
          ..teacher = v('teacher')
          ..room = v('room')
          ..color = color
          ..notes = c('notes').text;
      case 'session':
        final x = d.sessions.where((e) => e.id == widget.id).firstOrNull ?? (Session(id: uid(), start: '08:30')..also((n) => d.sessions.add(n)));
        x
          ..title = v('title')
          ..courseId = cid
          ..start = v('start').isEmpty ? '08:30' : v('start')
          ..duration = (double.tryParse(v('duration')) ?? 120).round().clamp(5, 600);
      case 'class':
        final x = d.timetable.where((e) => e.id == widget.id).firstOrNull ?? (ClassSlot(id: uid(), day: 0, period: 0)..also((n) => d.timetable.add(n)));
        x
          ..courseId = cid
          ..day = day
          ..period = period
          ..kind = kind
          ..teacher = v('teacher')
          ..room = v('room')
          ..color = color;
    }
    await s.changed();
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, 'Saved');
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.id != null;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text('${editing ? 'Edit' : 'New'} $_noun', style: ts(21, w: w8))),
              IconBtn('x', size: 20, onTap: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 18),
            ...fields(),
            if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: ts(13.5, c: C.red, w: w7))),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (editing && widget.type == 'class') ...[
                SoftButton('Remove', icon: 'trash', danger: true, small: false, onTap: deleteClass),
                const Spacer(),
              ],
              SoftButton('Cancel', small: false, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 10),
              GradButton('Save', onTap: save),
            ]),
          ]),
        ),
      ),
    );
  }
}

extension _Also<T> on T {
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}

/// Small dialog that asks for a name (e.g. a new course). Returns null if cancelled.
Future<String?> askName(BuildContext context, String title, String initial, {String ok = 'Save'}) {
  final c = TextEditingController(text: initial)..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  return showDialog<String>(
    context: context,
    barrierColor: const Color(0x990A0608),
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: ts(21, w: w8)),
            const SizedBox(height: 18),
            Field('Name', input(c, 'e.g. Course 2, Third year · Spring', autofocus: true, onSubmit: (v) => Navigator.pop(ctx, v.trim()))),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              SoftButton('Cancel', small: false, onTap: () => Navigator.pop(ctx)),
              const SizedBox(width: 10),
              GradButton(ok, onTap: () => Navigator.pop(ctx, c.text.trim())),
            ]),
          ]),
        ),
      ),
    ),
  );
}
