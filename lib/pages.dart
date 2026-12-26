import 'dart:async';

import 'package:flutter/material.dart';

import 'average.dart';
import 'dates.dart';
import 'forms.dart';
import 'guide.dart';
import 'settings.dart';
import 'icons.dart';
import 'main.dart';
import 'marks.dart';
import 'models.dart';
import 'store.dart';
import 'ui.dart';

Widget buildPage(ShellState a) {
  switch (a.nav.view) {
    case 'tasks':
      return tasksPage(a);
    case 'exams':
      return examsPage(a);
    case 'grades':
      return gradesPage(a);
    case 'lessons':
      return lessonsPage(a);
    case 'calendar':
      return calendarPage(a);
    case 'day':
      return dayPage(a);
    case 'average':
      return averagePage(a);
    case 'settings':
      return settingsPage(a);
    case 'guide':
      return guidePage(a);
    case 'schedule':
      return schedulePage(a);
    case 'courses':
      return subjectsPage(a);
    default:
      return homePage(a);
  }
}

Widget gap([double h = 24]) => SizedBox(height: h);
Widget infoLine(String icon, Widget text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [SketchIcon(icon, size: 17, color: C.muted), const SizedBox(width: 8), Flexible(child: text)]),
    );
Widget muted(String s, {double size = 14, FontWeight w = FontWeight.w600}) => Text(s, style: ts(size, c: C.muted, w: w));

Widget twoCols(ShellState a, Widget l, Widget r) => a.wide
    ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: l), const SizedBox(width: 24), Expanded(child: r)]))
    : Column(children: [l, gap(), r]);

/* ======================= shared rows ======================= */

Widget taskRow(ShellState a, Task x) {
  final s = a.store;
  String dt = '';
  Color dc = C.muted;
  if (x.due.isNotEmpty) {
    final n = daysUntil(x.due);
    dc = x.done ? C.muted : (n < 0 ? C.red : (n <= 2 ? C.orangeD : C.muted));
    dt = '${n < 0 && !x.done ? 'Overdue · ' : ''}${n >= -1 && n <= 1 ? rel(n) : fmtShort(x.due)}';
  }
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
    child: Row(children: [
      Checkbox(
        value: x.done,
        onChanged: (_) {
          x.done = !x.done;
          s.changed();
          if (x.done) toast(a.context, 'Nice work!');
        },
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            x.title,
            style: ts(15.5, w: w7, c: x.done ? C.muted : C.text).copyWith(
              decoration: x.done ? TextDecoration.lineThrough : null,
              decorationColor: C.muted,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            CourseChip(s.course(x.courseId)),
            if (dt.isNotEmpty) Text(dt, style: ts(13, w: w7, c: dc)),
            if (x.priority == 'high' && !x.done)
              Row(mainAxisSize: MainAxisSize.min, children: [
                SketchIcon('flag', size: 15, color: C.red),
                const SizedBox(width: 4),
                Text('Important', style: ts(13, w: w7, c: C.red)),
              ]),
          ]),
        ]),
      ),
      IconBtn('pencil', tooltip: 'Edit', onTap: () => openForm(a.context, s, 'task', id: x.id)),
      IconBtn('trash', tooltip: 'Delete', onTap: () async {
        if (await confirmDialog(a.context, 'Delete this task?')) {
          s.data.tasks.remove(x);
          await s.changed();
        }
      }),
    ]),
  );
}

Widget examRowSmall(ShellState a, Exam e) {
  final n = daysUntil(e.date);
  final d = parseDs(e.date) ?? today();
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(children: [
      DateBox(d, color: examColor(e)),
      const SizedBox(width: 18),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.store.course(e.courseId)?.name ?? 'General', style: ts(15.5, w: w8)),
          muted('${e.title}${e.time.isNotEmpty ? ' · ${e.time}' : ''}', size: 13.5),
        ]),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(color: n <= 3 ? C.redL : C.orangeL, borderRadius: BorderRadius.circular(99)),
        child: Text(rel(n), style: ts(12.5, w: w8, c: n <= 3 ? C.redD : C.orangeD)),
      ),
    ]),
  );
}

/// The exam's chosen color (e.g. red for a midterm), or null for the default look.
Color? examColor(Exam e) => e.color.isEmpty ? null : hexColor(e.color);

Widget examCard(ShellState a, Exam e) {
  final s = a.store;
  final n = daysUntil(e.date);
  final d = parseDs(e.date) ?? today();
  final ec = examColor(e);
  final cdColor = (e.done || n < 0) ? C.muted : (n <= 3 ? C.red : C.orangeD);
  final tail = <Widget>[
        SizedBox(
          width: 86,
          child: Column(children: [
            Text(e.done ? '✓' : (n < 0 ? '—' : '$n'), style: ts(28, w: w8, c: cdColor, h: 1)),
            SizedBox(height: 3),
            Text(
              e.done ? 'DONE' : (n < 0 ? 'FINISHED' : (n == 0 ? 'TODAY' : (n == 1 ? 'DAY LEFT' : 'DAYS LEFT'))),
              style: ts(11.5, w: w8, c: C.muted),
            ),
          ]),
        ),
        IconBtn('pencil', tooltip: 'Edit', onTap: () => openForm(a.context, s, 'exam', id: e.id)),
        IconBtn('trash', tooltip: 'Delete', onTap: () async {
          if (await confirmDialog(a.context, 'Delete this exam?')) {
            s.data.exams.remove(e);
            await s.changed();
          }
        }),
      ];
  return Opacity(
    opacity: (e.done || n < 0) ? .55 : 1,
    child: Panel(
      border: ec?.withValues(alpha: .7),
      child: Column(children: [
      Row(children: [
        Checkbox(
          value: e.done,
          onChanged: (_) {
            e.done = !e.done;
            s.changed();
            if (e.done) toast(a.context, 'Moved to Past exams');
          },
        ),
        const SizedBox(width: 10),
        DateBox(d, color: ec),
        SizedBox(width: a.phone ? 12 : 20),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${s.course(e.courseId)?.name ?? 'General'} · ${e.title}',
              style: ts(17, w: w8, c: e.done ? C.muted : C.text).copyWith(
                decoration: e.done ? TextDecoration.lineThrough : null,
                decorationColor: C.muted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(spacing: 16, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: ec == null ? C.soft2 : Color.lerp(C.surface, ec, .28),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(examTypeLabel(e.type), style: ts(11.5, w: w8, c: ec ?? C.body)),
              ),
              _iconText('cal', '${dayName(d.weekday)}, ${monthShort(d.month)} ${d.day}, ${d.year}'),
              if (e.time.isNotEmpty) _iconText('clock', fmtTime(e.time)),
              if (e.room.isNotEmpty) _iconText('pin', e.room),
            ]),
            if (e.notes.isNotEmpty) Padding(padding: EdgeInsets.only(top: 8), child: Text(e.notes, style: ts(13.5, c: C.body))),
          ]),
        ),
        if (!a.phone) ...[const SizedBox(width: 12), ...tail],
      ]),
      if (a.phone) Row(mainAxisAlignment: MainAxisAlignment.end, children: tail),
      ]),
    ),
  );
}

Widget _iconText(String icon, String text, {Color? c, double size = 13.5}) => Row(mainAxisSize: MainAxisSize.min, children: [
      SketchIcon(icon, size: 16, color: c ?? C.muted),
      const SizedBox(width: 6),
      Flexible(child: Text(text, style: ts(size, c: c ?? C.muted))),
    ]);

/* ======================= HOME ======================= */

Widget homePage(ShellState a) {
  final s = a.store;
  final next = s.upcomingExams().firstOrNull;
  final active = s.data.tasks.where((t) => !t.done);
  Widget hero;
  if (next != null) {
    final n = daysUntil(next.date);
    hero = Panel(
      gradient: C.hero,
      border: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(36, 34, 36, 34),
      child: Flex(
        direction: a.wide ? Axis.horizontal : Axis.vertical,
        mainAxisSize: a.wide ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: a.wide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Flexible(
            fit: a.wide ? FlexFit.tight : FlexFit.loose,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [SketchIcon('bell', size: 18, color: C.red), const SizedBox(width: 8), Text('NEXT EXAM', style: ts(12.5, w: w8, c: C.red, ls: .8))]),
              const SizedBox(height: 10),
              Text('${s.course(next.courseId)?.name ?? 'General'} — ${next.title}', style: ts(26, w: w8)),
              const SizedBox(height: 8),
              Wrap(spacing: 16, runSpacing: 6, children: [
                _iconText('calendar', fmtLong(next.date), c: C.body, size: 15),
                if (next.time.isNotEmpty) _iconText('clock', fmtTime(next.time), c: C.body, size: 15),
                if (next.room.isNotEmpty) _iconText('pin', next.room, c: C.body, size: 15),
              ]),
            ]),
          ),
          SizedBox(width: a.wide ? 24 : 0, height: a.wide ? 0 : 20),
          Container(
            constraints: const BoxConstraints(minWidth: 120),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22)),
            child: Column(children: [
              Text('$n', style: ts(42, w: w8, c: C.red, h: 1)),
              const SizedBox(height: 4),
              Text(n == 0 ? 'TODAY!' : (n == 1 ? 'DAY LEFT' : 'DAYS LEFT'), style: ts(12, w: w8, c: C.muted, ls: .6)),
            ]),
          ),
        ],
      ),
    );
  } else {
    hero = Panel(
      gradient: C.hero,
      border: Colors.transparent,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [SketchIcon('star', size: 18, color: C.red), const SizedBox(width: 8), Text('ALL CLEAR', style: ts(12.5, w: w8, c: C.red))]),
        const SizedBox(height: 10),
        Text('No upcoming exams', style: ts(26, w: w8)),
        muted('Add an exam to start a countdown.', size: 15),
      ]),
    );
  }
  final upcoming = s.upcomingExams().take(3).toList();
  final todo = s.sortTasks(active).take(4).toList();
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    SessionsCard(a: a),
    gap(),
    hero,
    gap(),
    twoCols(
      a,
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardTitle('Upcoming exams', trailing: SoftButton('See all', icon: 'chevR', link: true, onTap: () => a.go('exams'))),
          if (upcoming.isEmpty) const EmptyState('sprout', 'No exams scheduled') else Divided([for (final e in upcoming) examRowSmall(a, e)]),
        ]),
      ),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CardTitle('To-do next', trailing: SoftButton('See all', icon: 'chevR', link: true, onTap: () => a.go('tasks'))),
          if (todo.isEmpty) const EmptyState('star', 'Nothing left to do!') else Divided([for (final t in todo) taskRow(a, t)]),
        ]),
      ),
    ),
  ]);
}

/// Today's three sessions with live timers.
class SessionsCard extends StatefulWidget {
  final ShellState a;
  const SessionsCard({super.key, required this.a});
  @override
  State<SessionsCard> createState() => _SessionsCardState();
}

class _SessionsCardState extends State<SessionsCard> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    // tick once a second, but not while the window is minimized/hidden
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      final st = WidgetsBinding.instance.lifecycleState;
      if (st == null || st == AppLifecycleState.resumed || st == AppLifecycleState.inactive) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, s = a.store;
    final now = DateTime.now();
    final items = s.sortedSessions();
    // Friday and Saturday have no classes: count down to Sunday instead.
    final weekend = isWeekend(now);
    final day = weekend ? DateTime(now.year, now.month, now.day + (DateTime.sunday - now.weekday)) : now;
    final states = <(String, Duration, double, Session)>[];
    for (final x in items) {
      final (h, m) = parseHm(x.start);
      final st = DateTime(day.year, day.month, day.day, h, m);
      final en = st.add(Duration(minutes: x.duration));
      if (now.isBefore(st)) {
        states.add(('upcoming', st.difference(now), 0, x));
      } else if (now.isBefore(en)) {
        states.add(('live', en.difference(now), now.difference(st).inSeconds / en.difference(st).inSeconds, x));
      } else {
        states.add(('done', Duration.zero, 1, x));
      }
    }
    // which classes the timetable has for this day
    final dIdx = Store.dayIndex(day);
    List<ClassSlot> cls(int i) => dIdx < 0 ? const [] : s.classesAt(dIdx, i);
    final live = [for (var i = 0; i < states.length; i++) states[i].$1 == 'live' && cls(i).isNotEmpty].any((e) => e);
    var marked = false;
    final tiles = <Widget>[];
    for (var i = 0; i < states.length; i++) {
      var (state, left, pct, x) = states[i];
      final here = cls(i);
      final free = here.isEmpty;
      var isNext = false;
      if (state == 'upcoming' && !free && !live && !marked) {
        isNext = true;
        marked = true;
      }
      final (h, m) = parseHm(x.start);
      Widget status;
      if (free && state != 'done') {
        status = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(state == 'live' ? 'Now' : 'Later', style: ts(12.5, w: w8, c: C.muted)),
          const SizedBox(height: 4),
          Row(children: [SketchIcon('sun', size: 24, color: C.muted), const SizedBox(width: 6), Text('Free period', style: ts(18, w: w8, c: C.muted))]),
        ]);
      } else if (state == 'upcoming') {
        status = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(weekend ? 'Starts Sunday in' : 'Starts in', style: ts(12.5, w: w8, c: C.muted)),
          Text(countdown(left), style: ts(32, w: w8, c: C.redD, h: 1.2).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        ]);
      } else if (state == 'live') {
        status = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const _Pulse(),
            const SizedBox(width: 7),
            Flexible(child: Text('In progress · ends ${clockLabel(h, m + x.duration)}', style: ts(12.5, w: w8, c: C.red))),
          ]),
          Text(hms(left), style: ts(32, w: w8, c: C.redD, h: 1.2).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 10),
          Progress(pct, track: const Color(0x40000000)),
        ]);
      } else {
        status = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Finished', style: ts(12.5, w: w8, c: C.muted)),
          const SizedBox(height: 4),
          Row(children: [SketchIcon('check', size: 24, color: C.muted), const SizedBox(width: 6), Text('Done', style: ts(18, w: w8, c: C.muted))]),
        ]);
      }
      final hot = state == 'live' && !free;
      tiles.add(Opacity(
        opacity: state == 'done' || free ? .55 : 1,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 18),
          decoration: BoxDecoration(
            color: hot ? null : C.soft,
            gradient: hot ? C.hero : null,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: hot ? C.orange : (isNext ? C.peach : Colors.transparent), width: 1.5),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('SESSION ${i + 1}', style: ts(12, w: w8, c: C.muted, ls: .6))),
              IconBtn('pencil', size: 16, tooltip: 'Edit session', onTap: () => openForm(context, s, 'session', id: x.id)),
            ]),
            Text(fmtTime(x.start), style: ts(24, w: w8)),
            const SizedBox(height: 4),
            classLines(s, here),
            const SizedBox(height: 10),
            Divider(height: 1, color: C.line),
            const SizedBox(height: 12),
            status,
          ]),
        ),
      ));
    }
    final allDone = states.every((e) => e.$1 == 'done');
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle(weekend ? "Sunday's sessions" : "Today's sessions",
            trailing: muted(weekend ? 'Weekend · back on Sunday' : (allDone ? 'All done for today' : 'Live timers'), size: 13, w: w7)),
        if (a.wide)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const SizedBox(width: 16), Expanded(child: tiles[i])],
            ]),
          )
        else
          Column(children: [for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const SizedBox(height: 12), tiles[i]]]),
      ]),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse();
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: .25).animate(c),
        child: Dot(C.red, size: 8),
      );
}

/* ======================= TO-DO ======================= */

class QuickAdd extends StatefulWidget {
  final ShellState a;
  const QuickAdd({super.key, required this.a});
  @override
  State<QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends State<QuickAdd> {
  final c = TextEditingController();
  final f = FocusNode();
  @override
  void dispose() {
    c.dispose();
    f.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final t = c.text.trim();
    if (t.isEmpty) return;
    final s = widget.a.store;
    s.data.tasks.add(Task(id: uid(), title: t, courseId: widget.a.nav.taskCourse, due: todayStr()));
    c.clear();
    await s.changed();
    f.requestFocus();
    if (mounted) toast(context, 'Task added');
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: TextField(
            controller: c,
            focusNode: f,
            style: ts(14.5, w: FontWeight.w500),
            cursorColor: C.orange,
            decoration: deco('Write a task and press Enter...'),
            onSubmitted: (_) => add(),
          ),
        ),
        const SizedBox(width: 10),
        GradButton('Add', icon: 'plus', onTap: add),
      ]);
}

Widget tasksPage(ShellState a) {
  final s = a.store;
  final tc = a.nav.taskCourse;
  var list = s.data.tasks.where((t) => a.taskFilter == 'all' || (a.taskFilter == 'done' ? t.done : !t.done));
  if (tc.isNotEmpty) list = list.where((t) => t.courseId == tc);
  final sorted = s.sortTasks(list);
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    QuickAdd(a: a),
    gap(22),
    Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      for (final (f, l) in const [('active', 'To do'), ('done', 'Completed'), ('all', 'All')])
        Pill(l, on: a.taskFilter == f, onTap: () => a.update(() => a.taskFilter = f)),
      const SizedBox(width: 8),
      Pill('All subjects', on: tc.isEmpty, onTap: () => a.setFilter(taskCourse: '')),
      for (final c in s.data.courses) Pill(c.name, on: tc == c.id, onTap: () => a.setFilter(taskCourse: c.id)),
    ]),
    gap(22),
    Panel(child: sorted.isEmpty ? const EmptyState('sprout', 'No tasks here') : Divided([for (final t in sorted) taskRow(a, t)])),
  ]);
}

/* ======================= EXAMS ======================= */

Widget examsPage(ShellState a) {
  final s = a.store;
  final list = a.examTab == 'upcoming' ? s.upcomingExams() : s.pastExams();
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Wrap(spacing: 8, children: [
      Pill('Upcoming', on: a.examTab == 'upcoming', onTap: () => a.update(() => a.examTab = 'upcoming')),
      Pill('Past', on: a.examTab == 'past', onTap: () => a.update(() => a.examTab = 'past')),
    ]),
    gap(22),
    if (list.isEmpty)
      const Panel(child: EmptyState('exam', 'No exams here yet. Use "New exam" to add one.'))
    else
      for (var i = 0; i < list.length; i++) ...[if (i > 0) gap(), examCard(a, list[i])],
  ]);
}

/* ======================= GRADES ======================= */

Widget gradesPage(ShellState a) {
  final s = a.store;
  if (s.data.courses.isEmpty) {
    return Panel(
      child: Column(children: [
        const EmptyState('grade', 'Add a subject first, then enter your marks here.'),
        GradButton('Add a subject', icon: 'plus', onTap: () => openForm(a.context, s, 'course')),
        gap(10),
      ]),
    );
  }
  final c = s.course(a.nav.gradeSel);
  if (c == null) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Divided([
        for (final x in s.data.courses)
          Builder(builder: (_) {
            final cw = earnedMarks(x), m = x.scheme, ready = m.items.isNotEmpty;
            return Hoverable(
              onTap: () => a.openGrade(x.id),
              builder: (h) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                decoration: BoxDecoration(color: h ? C.soft : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Dot(hexColor(x.color), size: 12),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(x.name, style: ts(16, w: w8)),
                      if (x.code.isNotEmpty) muted(x.code, size: 12.5, w: w7),
                      const SizedBox(height: 8),
                      if (ready) ...[
                        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: Progress(cw / m.coursework)),
                        const SizedBox(height: 7),
                      ],
                      Builder(builder: (_) {
                        if (!ready) return muted('Open to set up quizzes, homework and their marks', size: 12, w: w7);
                        if (m.finalMax == 0) return muted('No final exam', size: 12, w: w7);
                        final t = bandOf(x.target);
                        if (t == null) return muted(a.wide ? 'Pick your final grade' : 'Open to pick your final grade', size: 12, w: w7);
                        final need = finalNeeded(x, t), over = need > m.finalMax;
                        return Text(
                          over ? '${t.name}: out of reach (needs ${fmtN(need)} / ${fmtN(m.finalMax)})' : '${t.name}: lowest final mark is ${fmtN(need)} / ${fmtN(m.finalMax)}',
                          style: ts(12.5, w: w7, c: over ? C.redD : C.orangeD),
                        );
                      }),
                    ]),
                  ),
                  const SizedBox(width: 16),
                  if (a.wide && ready && m.finalMax > 0) ...[SizedBox(width: 230, child: targetPicker(s, x)), const SizedBox(width: 24)],
                  if (ready)
                    Text.rich(TextSpan(children: [
                      TextSpan(text: fmtN(cw), style: ts(22, w: w8, c: C.redD)),
                      TextSpan(text: ' / ${fmtN(m.coursework)}', style: ts(14, w: w8, c: C.muted)),
                    ])),
                  const SizedBox(width: 10),
                  SketchIcon('chevR', size: 20, color: C.muted),
                ]),
              ),
            );
          }),
        Hoverable(
          onTap: () => openForm(a.context, s, 'course'),
          builder: (h) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            decoration: BoxDecoration(color: h ? C.soft : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              SketchIcon('plus', size: 20, color: C.orangeD),
              const SizedBox(width: 16),
              Text('Add a subject', style: ts(16, w: w8, c: C.orangeD)),
            ]),
          ),
        ),
      ]),
    );
  }
  final cw = earnedMarks(c), m = c.scheme, ready = m.items.isNotEmpty;
  Widget group(String key, String title) {
    final its = m.items.where((i) => i.group == key).toList();
    if (its.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(title, style: ts(13, w: w8))),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final i in its) GradeBox(key: ValueKey('${c.id}/${i.key}'), store: s, course: c, item: i)]),
      ]),
    );
  }

  Widget partHeader(String l, String r) => Container(
        margin: const EdgeInsets.only(top: 20, bottom: 12),
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          Expanded(child: Text(l, style: ts(12, w: w8, c: C.muted, ls: .6))),
          Text(r, style: ts(12, w: w8, c: C.orangeD)),
        ]),
      );
  final info = [c.code, c.teacher].where((x) => x.isNotEmpty).join(' · ');
  return Align(
    alignment: Alignment.topLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          SoftButton('All subjects', link: true, onTap: () => a.navigate(Nav('grades', lessonCourse: a.nav.lessonCourse, taskCourse: a.nav.taskCourse))),
          const Spacer(),
          SoftButton('Edit', icon: 'pencil', onTap: () => openForm(a.context, s, 'course', id: c.id)),
          const SizedBox(width: 8),
          SoftButton('Delete', icon: 'trash', danger: true, onTap: () => deleteSubject(a, c)),
        ]),
        gap(14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Dot(hexColor(c.color), size: 12), const SizedBox(width: 10), Flexible(child: Text(c.name, style: ts(18, w: w8)))]),
                  if (info.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: muted(info, size: 13, w: w7)),
                ]),
              ),
              if (ready)
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: fmtN(cw), style: ts(30, w: w8, c: C.redD)),
                    TextSpan(text: ' / ${fmtN(m.coursework)}', style: ts(15, w: w8, c: C.muted)),
                  ])),
                  if (m.finalMax > 0) muted('before the final', size: 12, w: w7),
                ]),
            ]),
            if (!ready) ...[
              const EmptyState('grade', 'Decide what counts in this subject: how many quizzes and homework there are, and how many marks each one is worth.'),
              Center(child: GradButton('Set up marks', icon: 'plus', onTap: () => openMarks(a.context, s, course: c))),
              gap(16),
            ] else ...[
              gap(16),
              Progress(cw / m.coursework),
              partHeader('FIRST PART · COURSEWORK', '${fmtN(cw)} / ${fmtN(m.coursework)}'),
              for (final (id, heading, _) in gradeGroups) group(id, heading),
              Align(
                alignment: Alignment.centerLeft,
                child: SoftButton('Change marks system', icon: 'gear', onTap: () => openMarks(a.context, s, course: c)),
              ),
              if (m.finalMax > 0) ...[
                partHeader('SECOND PART · FINAL EXAM', 'out of ${fmtN(m.finalMax)}'),
                FinalTarget(store: s, course: c),
              ],
            ],
          ]),
        ),
      ]),
    ),
  );
}

/// Dropdown of the passing grades with the lowest mark of each.
Widget targetPicker(Store store, Course course) => dropdown<String>(course.target, [
      ('', 'Pick a grade'),
      for (final b in gradeScale)
        if (b.code != 'F') (b.code, '${b.name} (${b.min})'),
    ], (v) {
      course.target = v;
      store.changed();
    });

/// Pick the final grade; shows the lowest final-exam mark that gives it.
/// The mark is always calculated, never typed.
class FinalTarget extends StatelessWidget {
  final Store store;
  final Course course;
  const FinalTarget({super.key, required this.store, required this.course});

  @override
  Widget build(BuildContext context) {
    final cw = fmtN(earnedMarks(course)), max = fmtN(course.scheme.finalMax);
    final band = bandOf(course.target);
    final need = band == null ? 0.0 : finalNeeded(course, band);
    final goal = band == null ? '' : fmtN(marksFor(band, course.scheme));
    final over = need > course.scheme.finalMax;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.soft, border: Border.all(color: C.line, width: 1.5), borderRadius: BorderRadius.circular(4)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('My final grade', style: ts(13, w: w8)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: targetPicker(store, course),
        ),
        if (band != null) ...[
          const SizedBox(height: 14),
          Text('LOWEST FINAL EXAM MARK', style: ts(11.5, w: w8, c: C.muted, ls: .5)),
          Text.rich(TextSpan(children: [
            TextSpan(text: fmtN(need), style: ts(30, w: w8, c: over ? C.redD : C.orangeD)),
            TextSpan(text: ' / $max', style: ts(15, w: w8, c: C.muted)),
          ])),
          Text(
            over
                ? 'Out of reach: $goal - $cw is more than the $max marks in the final.'
                : need == 0
                    ? 'Already reached with your first $cw marks.'
                    : '$goal - $cw = ${fmtN(need)}',
            style: ts(12.5, w: w7, c: over ? C.redD : C.muted),
          ),
        ],
      ]),
    );
  }
}

class GradeBox extends StatefulWidget {
  final Store store;
  final Course course;
  final GradeItem item;
  const GradeBox({super.key, required this.store, required this.course, required this.item});
  @override
  State<GradeBox> createState() => _GradeBoxState();
}

class _GradeBoxState extends State<GradeBox> {
  late final TextEditingController ctrl;
  final focus = FocusNode();

  String _stored() {
    final v = widget.course.grades[widget.item.key];
    return v == null ? '' : fmtN(v);
  }

  @override
  void initState() {
    super.initState();
    ctrl = TextEditingController(text: _stored());
    focus.addListener(() {
      if (!focus.hasFocus) ctrl.text = _stored(); // show the clamped value
    });
  }

  @override
  void didUpdateWidget(GradeBox old) {
    super.didUpdateWidget(old);
    if (!focus.hasFocus && ctrl.text != _stored()) ctrl.text = _stored();
  }

  @override
  void dispose() {
    ctrl.dispose();
    focus.dispose();
    super.dispose();
  }

  void _set(String txt) {
    final t = txt.trim().replaceAll(',', '.');
    final g = widget.course.grades;
    if (t.isEmpty) {
      g.remove(widget.item.key);
    } else {
      final v = double.tryParse(t);
      if (v == null || v.isNaN) return;
      g[widget.item.key] = v.clamp(0, widget.item.max).toDouble();
    }
    widget.store.changed();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final big = i.group == 'final', small = i.group == 'hw';
    OutlineInputBorder? none;
    UnderlineInputBorder u(Color c) => UnderlineInputBorder(borderSide: BorderSide(color: c, width: 1.5));
    return Container(
      constraints: BoxConstraints(minWidth: big ? 140 : (small ? 64 : 92)),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(i.label, style: ts(11.5, w: w7, c: C.muted)),
        const SizedBox(height: 3),
        Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          SizedBox(
            width: big ? 64 : 44,
            child: TextField(
              controller: ctrl,
              focusNode: focus,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: ts(big ? 22 : 17, w: w8),
              cursorColor: C.red,
              decoration: InputDecoration(
                isDense: true,
                hintText: '-',
                hintStyle: ts(big ? 22 : 17, w: w8, c: C.peach),
                contentPadding: const EdgeInsets.symmetric(vertical: 2),
                border: none ?? u(C.peach),
                enabledBorder: u(C.peach),
                focusedBorder: u(C.red),
              ),
              onChanged: _set,
            ),
          ),
          const SizedBox(width: 5),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('/ ${fmtN(i.max)}', style: ts(12.5, w: w7, c: C.muted))),
        ]),
      ]),
    );
  }
}

Future<void> deleteSubject(ShellState a, Course c) async {
  if (!await confirmDialog(a.context, 'Delete "${c.name}" and its grades?\nIts tasks, exams, lessons and sessions will move to "General".')) return;
  await a.store.deleteCourse(c.id);
  if (a.mounted) toast(a.context, 'Subject deleted');
}

/* ======================= LESSONS ======================= */

Widget lessonsPage(ShellState a) {
  final s = a.store;
  final lc = a.nav.lessonCourse;
  var list = s.data.lessons.toList()..sort((x, y) => y.date.compareTo(x.date));
  if (lc.isNotEmpty) list = list.where((l) => l.courseId == lc).toList();
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Wrap(spacing: 8, runSpacing: 8, children: [
      Pill('All subjects', on: lc.isEmpty, onTap: () => a.setFilter(lessonCourse: '')),
      for (final c in s.data.courses) Pill(c.name, on: lc == c.id, onTap: () => a.setFilter(lessonCourse: c.id)),
    ]),
    gap(22),
    if (list.isEmpty)
      const Panel(child: EmptyState('book', 'No lessons yet. Use "New lesson" to add notes and files.'))
    else
      Grid([for (final l in list) lessonCard(a, l)], cols: a.wide ? 2 : 1),
  ]);
}

Widget lessonCard(ShellState a, Lesson l) {
  final s = a.store;
  return Panel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CourseChip(s.course(l.courseId)),
            const SizedBox(height: 6),
            Text(l.title, style: ts(17, w: w8)),
            if (l.date.isNotEmpty) muted(fmtMid(l.date), size: 13),
          ]),
        ),
        IconBtn('pencil', tooltip: 'Edit', onTap: () => openForm(a.context, s, 'lesson', id: l.id)),
        IconBtn('trash', tooltip: 'Delete', onTap: () async {
          if (await confirmDialog(a.context, 'Delete this lesson and its files?')) await s.deleteLesson(l.id);
        }),
      ]),
      if (l.notes.isNotEmpty) ...[
        gap(14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 130),
          child: SingleChildScrollView(child: SelectableText(l.notes, style: ts(14, c: C.body, h: 1.6))),
        ),
      ],
      if (l.files.isNotEmpty) ...[
        gap(14),
        for (final f in l.files)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
            decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              SketchIcon(f.type.startsWith('image/') ? 'image' : (RegExp(r'\.(pdf|docx?|txt|md|rtf|odt|pptx?|xlsx?|csv)$', caseSensitive: false).hasMatch(f.name) ? 'file' : 'clip'), size: 20, color: C.orangeD),
              const SizedBox(width: 12),
              Expanded(
                child: Hoverable(
                  tooltip: 'Open',
                  onTap: () async {
                    if (!await s.openFile(f) && a.mounted) toast(a.context, 'File not found');
                  },
                  builder: (h) => Text(f.name, overflow: TextOverflow.ellipsis, style: ts(13.5, w: w7, c: h ? C.orangeD : C.text).copyWith(decoration: h ? TextDecoration.underline : null, decorationColor: C.orangeD)),
                ),
              ),
              muted(fsize(f.size), size: 12),
              IconBtn('download', size: 17, tooltip: 'Save a copy to Downloads', onTap: () async {
                final ok = await s.downloadFile(f);
                if (a.mounted) toast(a.context, ok ? 'Saved to Downloads' : 'File not found');
              }),
              IconBtn('x', size: 16, tooltip: 'Remove', onTap: () async {
                if (await confirmDialog(a.context, 'Remove this file?', ok: 'Remove')) await s.removeFile(l, f);
              }),
            ]),
          ),
      ],
      gap(14),
      Hoverable(
        onTap: () async {
          final picked = await s.backend.pickFiles();
          if (picked.isEmpty) return;
          final n = await s.addFiles(l, picked);
          if (a.mounted) toast(a.context, n < picked.length ? '${picked.length - n} of ${picked.length} files could not be saved' : '$n file${n == 1 ? '' : 's'} added');
        },
        builder: (h) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: h ? C.orangeL : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.peach, width: 1.5),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SketchIcon('clip', size: 18, color: h ? C.orangeD : C.muted),
            const SizedBox(width: 8),
            Text('Attach files', style: ts(13.5, w: w7, c: h ? C.orangeD : C.muted)),
          ]),
        ),
      ),
    ]),
  );
}

/* ======================= CALENDAR ======================= */

Widget calendarPage(ShellState a) {
  final s = a.store;
  final y = a.calMonth.year, m = a.calMonth.month;
  final first = DateTime(y, m, 1);
  final start = first.subtract(Duration(days: first.weekday % 7)); // weeks start on Sunday
  // College week is Sunday-Thursday, so on a weekend default to the coming Sunday.
  final now0 = today();
  final sel = a.calSel.isNotEmpty ? a.calSel : ds(isWeekend(now0) ? DateTime(now0.year, now0.month, now0.day + DateTime.sunday - now0.weekday) : now0);
  final tdy = todayStr();
  final cellH = a.wide ? 96.0 : 58.0;
  Widget cell(DateTime d) {
    final key = ds(d);
    final ex = s.data.exams.where((e) => e.date == key).toList();
    final tk = s.data.tasks.where((t) => t.due == key && !t.done).toList();
    final out = d.month != m;
    final isSel = key == sel, isToday = key == tdy;
    Widget ev(String text, bool exam, [Color? col]) => Container(
          margin: const EdgeInsets.only(top: 4),
          height: a.wide ? null : 6,
          padding: a.wide ? const EdgeInsets.symmetric(horizontal: 7, vertical: 3) : null,
          decoration: BoxDecoration(color: col != null ? Color.lerp(C.surface, col, .45) : (exam ? C.evExam : C.evTask), borderRadius: BorderRadius.circular(a.wide ? 7 : 3)),
          child: a.wide ? Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w: w8, c: col != null ? C.text : (exam ? C.redD : C.body))) : null,
        );
    return Opacity(
      opacity: out ? .45 : 1,
      child: Hoverable(
        onTap: () => a.openDay(key),
        builder: (h) => Container(
          height: cellH,
          padding: EdgeInsets.all(a.wide ? 8 : 5),
          decoration: BoxDecoration(
            color: isSel ? C.surface : (out ? Colors.transparent : (h ? C.soft2 : C.soft)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isSel ? C.orange : Colors.transparent, width: 2),
          ),
          // a busy day is cut off at the bottom; tapping it shows everything
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Align(
                alignment: Alignment.topLeft,
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: isToday ? C.btn : null, borderRadius: BorderRadius.circular(9)),
                  child: Text('${d.day}', style: ts(13, w: w8, c: isToday ? Colors.white : C.text)),
                ),
              ),
              for (final e in ex) ev(s.course(e.courseId)?.name ?? e.title, true, examColor(e)),
              for (final t in tk.take(1)) ev(t.title, false),
              if (tk.length > 1) ev('+${tk.length - 1} more', false),
            ]),
          ),
        ),
      ),
    );
  }

  final weeks = <Widget>[];
  for (var w = 0; w < 6; w++) {
    final days = [for (var i = 0; i < 5; i++) DateTime(start.year, start.month, start.day + w * 7 + i)]; // Sun..Thu
    if (days.every((d) => d.month != m)) continue;
    weeks.add(Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        for (var i = 0; i < 5; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: cell(days[i]))],
      ]),
    ));
  }
  // Items dated on a Friday/Saturday this month aren't in the grid, so point them out.
  bool offDay(String k) {
    final d = parseDs(k);
    return d != null && d.year == y && d.month == m && isWeekend(d);
  }

  final offCount = s.data.exams.where((e) => offDay(e.date)).length + s.data.tasks.where((t) => !t.done && offDay(t.due)).length;
  final ex = s.data.exams.where((e) => e.date == sel).toList();
  final tk = s.data.tasks.where((t) => t.due == sel).toList();
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconBtn('chevL', size: 22, tooltip: 'Previous month', onTap: () => a.update(() => a.calMonth = DateTime(y, m - 1))),
          Expanded(child: Text('${monthName(m)} $y', textAlign: TextAlign.center, style: ts(19, w: w8))),
          IconBtn('chevR', size: 22, tooltip: 'Next month', onTap: () => a.update(() => a.calMonth = DateTime(y, m + 1))),
        ]),
        gap(18),
        Row(children: [
          for (var i = 0; i < 5; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Text(dayShort(i == 0 ? 7 : i).toUpperCase(), textAlign: TextAlign.center, style: ts(12, w: w8, c: C.muted))),
          ],
        ]),
        ...weeks,
        gap(16),
        Row(children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: C.evExam, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 6),
          muted('Exam', size: 13, w: w7),
          const SizedBox(width: 18),
          Container(width: 12, height: 12, decoration: BoxDecoration(color: C.evTask, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 6),
          muted('Task due', size: 13, w: w7),
          const Spacer(),
          Flexible(
            child: muted(
              offCount > 0 ? '$offCount item${offCount == 1 ? '' : 's'} on Fri/Sat this month (see Exams / To-Do)' : 'Week: Sunday – Thursday',
              size: 13,
              w: w7,
            ),
          ),
        ]),
      ]),
    ),
    gap(),
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle(
          fmtLong(sel),
          trailing: Wrap(spacing: 8, runSpacing: 8, children: [
            SoftButton('Open day', icon: 'chevR', onTap: () => a.openDay(sel)),
            SoftButton('Exam', icon: 'plus', onTap: () => openForm(a.context, s, 'exam', preset: {'date': sel})),
            SoftButton('Task', icon: 'plus', onTap: () => openForm(a.context, s, 'task', preset: {'due': sel})),
          ]),
        ),
        if (ex.isEmpty && tk.isEmpty)
          const EmptyState('sprout', 'Nothing planned for this day')
        else
          Divided([for (final e in ex) examRowSmall(a, e), for (final t in tk) taskRow(a, t)]),
      ]),
    ),
  ]);
}

/* ======================= SUBJECTS ======================= */

Widget subjectsPage(ShellState a) {
  final s = a.store;
  final order = s.sortedSessions();
  final cards = <Widget>[
    for (final c in s.data.courses)
      Builder(builder: (_) {
        final open = s.data.tasks.where((t) => t.courseId == c.id && !t.done).length;
        final ls = s.data.lessons.where((l) => l.courseId == c.id).length;
        final ses = [for (var i = 0; i < order.length; i++) if (order[i].courseId == c.id) 'Session ${i + 1} · ${fmtTime(order[i].start)}'];
        final sub = [c.code, if (c.credits.isNotEmpty) '${c.credits} credits'].where((x) => x.isNotEmpty).join(' · ');
        return Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Dot(hexColor(c.color), size: 12), const SizedBox(width: 10), Flexible(child: Text(c.name, style: ts(19, w: w8)))]),
            if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 22, top: 2), child: muted(sub, size: 13, w: w7)),
            gap(8),
            if (c.teacher.isNotEmpty) infoLine('user', muted(c.teacher)),
            if (c.room.isNotEmpty) infoLine('pin', muted(c.room)),
            if (ses.isNotEmpty) infoLine('clock', muted(ses.join(', '))),
            infoLine('book', muted('$ls lesson${ls == 1 ? '' : 's'} · $open task${open == 1 ? '' : 's'} to do')),
            if (c.notes.isNotEmpty) ...[gap(14), Text(c.notes, style: ts(14, c: C.body, h: 1.6))],
            gap(20),
            Wrap(spacing: 8, runSpacing: 8, children: [
              SoftButton('Lessons', onTap: () => a.go('lessons', lessonCourse: c.id)),
              SoftButton('Tasks', onTap: () => a.go('tasks', taskCourse: c.id)),
              SoftButton('Grades', onTap: () => a.openGrade(c.id)),
              SoftButton('Edit', icon: 'pencil', onTap: () => openForm(a.context, s, 'course', id: c.id)),
              SoftButton('Delete', icon: 'trash', danger: true, onTap: () => deleteSubject(a, c)),
            ]),
          ]),
        );
      }),
    Hoverable(
      onTap: () => openForm(a.context, s, 'course'),
      builder: (h) => Container(
        constraints: const BoxConstraints(minHeight: 220),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: h ? C.orange : C.peach, width: 2)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SketchIcon('plus', size: 30, color: h ? C.redD : C.muted),
          const SizedBox(height: 10),
          Text('Add a subject', style: ts(15, w: w8, c: h ? C.redD : C.muted)),
        ]),
      ),
    ),
  ];
  return Grid(cards, cols: a.wide ? 2 : 1);
}

/* ======================= ONE DAY ======================= */

/// Everything planned for one calendar day: sessions, exams, tasks and lessons.
Widget dayPage(ShellState a) {
  final s = a.store;
  final key = a.nav.day;
  final d = parseDs(key) ?? today();
  final off = isWeekend(d);
  final isToday = key == todayStr();
  final exams = s.data.exams.where((e) => e.date == key).toList();
  final tasks = s.sortTasks(s.data.tasks.where((t) => t.due == key));
  final lessons = s.data.lessons.where((l) => l.date == key).toList();

  // previous / next college day (skips Friday and Saturday)
  String step(int dir) {
    var x = DateTime(d.year, d.month, d.day + dir);
    while (isWeekend(x)) {
      x = DateTime(x.year, x.month, x.day + dir);
    }
    return ds(x);
  }

  Widget section(String icon, String title, int count, Widget? action, Widget body) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            SketchIcon(icon, size: 20, color: C.orangeD),
            const SizedBox(width: 10),
            Expanded(child: Text(count > 0 ? '$title  ·  $count' : title, style: ts(17, w: w8))),
            ?action,
          ]),
          gap(10),
          body,
        ]),
      );

  // sessions on a college day
  final now = DateTime.now();
  final order = s.sortedSessions();
  Widget sessionRow(int i, Session x) {
    final (h, m) = parseHm(x.start);
    final st = DateTime(d.year, d.month, d.day, h, m);
    final en = st.add(Duration(minutes: x.duration));
    String status = '';
    Color sc = C.muted;
    if (isToday) {
      if (now.isBefore(st)) {
        status = 'in ${hms(st.difference(now))}';
        sc = C.orangeD;
      } else if (now.isBefore(en)) {
        status = 'Now · ${hms(en.difference(now))} left';
        sc = C.red;
      } else {
        status = 'Done';
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        SizedBox(width: 92, child: Text('Session ${i + 1}', style: ts(13, w: w8, c: C.muted))),
        SizedBox(width: 170, child: Text('${fmtTime(x.start)} – ${clockLabel(h, m + x.duration)}', style: ts(15, w: w8))),
        Expanded(child: classLines(s, Store.dayIndex(d) < 0 ? const [] : s.classesAt(Store.dayIndex(d), i), details: true)),
        if (status.isNotEmpty) Text(status, style: ts(13, w: w8, c: sc)),
      ]),
    );
  }

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Row(children: [
      SoftButton('Calendar', link: true, onTap: () => a.go('calendar')),
      const Spacer(),
      IconBtn('chevL', size: 22, tooltip: 'Previous day', onTap: () => a.openDay(step(-1))),
      const SizedBox(width: 4),
      SoftButton('Today', onTap: () => a.openDay(todayStr())),
      const SizedBox(width: 4),
      IconBtn('chevR', size: 22, tooltip: 'Next day', onTap: () => a.openDay(step(1))),
    ]),
    gap(14),
    section(
      'clock',
      'Sessions',
      0,
      null,
      off
          ? const EmptyState('sun', 'Weekend: no sessions on Friday and Saturday')
          : (order.isEmpty
              ? const EmptyState('clock', 'No sessions set up')
              : Divided([for (var i = 0; i < order.length; i++) sessionRow(i, order[i])])),
    ),
    gap(),
    section(
      'exam',
      'Exams',
      exams.length,
      SoftButton('Exam', icon: 'plus', small: true, onTap: () => openForm(a.context, s, 'exam', preset: {'date': key})),
      exams.isEmpty
          ? const EmptyState('sprout', 'No exams on this day')
          : Column(children: [for (var i = 0; i < exams.length; i++) ...[if (i > 0) gap(12), examCard(a, exams[i])]]),
    ),
    gap(),
    section(
      'todo',
      'Tasks due',
      tasks.length,
      SoftButton('Task', icon: 'plus', small: true, onTap: () => openForm(a.context, s, 'task', preset: {'due': key})),
      tasks.isEmpty ? const EmptyState('star', 'No tasks due on this day') : Divided([for (final t in tasks) taskRow(a, t)]),
    ),
    gap(),
    section(
      'book',
      'Lessons',
      lessons.length,
      SoftButton('Lesson', icon: 'plus', small: true, onTap: () => openForm(a.context, s, 'lesson', preset: {'date': key})),
      lessons.isEmpty ? const EmptyState('book', 'No lessons saved for this day') : Grid([for (final l in lessons) lessonCard(a, l)], cols: a.wide ? 2 : 1),
    ),
  ]);
}

/* ======================= WEEKLY SCHEDULE ======================= */

final _arabic = RegExp(r'[؀-ۿ]');
TextDirection dirOf(String s) => _arabic.hasMatch(s) ? TextDirection.rtl : TextDirection.ltr;
String kindLabel(String k) => k == 'theory' ? 'Theory' : (k == 'lab' ? 'Lab' : '');

/// Is this timetable cell happening right now?
bool isLiveSlot(Store s, int day, int period) {
  final now = DateTime.now();
  if (Store.dayIndex(now) != day) return false;
  final ps = s.sortedSessions();
  if (period >= ps.length) return false;
  final (h, m) = parseHm(ps[period].start);
  final st = DateTime(now.year, now.month, now.day, h, m);
  return !now.isBefore(st) && now.isBefore(st.add(Duration(minutes: ps[period].duration)));
}

/// One class box, styled after the printed timetable: subject in the middle,
/// room bottom-left, teacher bottom-right.
Widget classBox(ShellState a, ClassSlot x, {bool compact = false, bool live = false}) {
  final s = a.store;
  final col = hexColor(s.slotColor(x));
  final name = s.course(x.courseId)?.name ?? 'Subject';
  final kl = kindLabel(x.kind);
  return Hoverable(
    tooltip: 'Edit class',
    onTap: () => openForm(a.context, s, 'class', id: x.id),
    builder: (h) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: EdgeInsets.fromLTRB(12, compact ? 8 : 12, 12, 9),
      decoration: BoxDecoration(
        color: Color.lerp(C.surface, col, h ? .40 : .30),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: live ? C.orange : col.withValues(alpha: h ? .9 : .55), width: live ? 2.5 : 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (live)
          Align(
            alignment: Alignment.topLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: C.orange, borderRadius: BorderRadius.circular(99)),
              child: Text('NOW', style: ts(10.5, w: w8, c: C.bg, ls: .6)),
            ),
          ),
        Expanded(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                name,
                textAlign: TextAlign.center,
                textDirection: dirOf(name),
                maxLines: compact ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: ts(compact ? 14.5 : 17, w: w8, h: 1.25),
              ),
              if (kl.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(color: col.withValues(alpha: .28), borderRadius: BorderRadius.circular(99)),
                  child: Text(kl, style: ts(11.5, w: w8, c: C.text)),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          if (x.room.isNotEmpty) Text(x.room, textDirection: dirOf(x.room), style: ts(12, w: w7, c: C.body)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              x.teacher,
              textAlign: TextAlign.right,
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(12, w: w7, c: C.body),
            ),
          ),
        ]),
      ]),
    ),
  );
}

Widget _emptyCell(ShellState a, int day, int period) => Hoverable(
      tooltip: 'Add a class here',
      onTap: () => openForm(a.context, a.store, 'class', preset: {'day': '$day', 'period': '$period'}),
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          color: h ? C.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: h ? C.peach : C.line, width: 1.2),
        ),
        child: Center(child: Opacity(opacity: h ? 1 : 0, child: SketchIcon('plus', size: 22, color: C.orangeD))),
      ),
    );

Widget _cell(ShellState a, int day, int period) {
  final list = a.store.classesAt(day, period);
  if (list.isEmpty) return _emptyCell(a, day, period);
  final live = isLiveSlot(a.store, day, period);
  if (list.length == 1) return classBox(a, list.first, live: live);
  // two groups / alternating weeks: show them side by side
  return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    for (var i = 0; i < list.length; i++) ...[if (i > 0) const SizedBox(width: 6), Expanded(child: classBox(a, list[i], compact: true, live: live))],
  ]);
}

Widget schedulePage(ShellState a) {
  final s = a.store;
  final ps = s.sortedSessions();
  final todayIdx = Store.dayIndex(DateTime.now());
  String range(Session p) {
    final (h, m) = parseHm(p.start);
    return '${fmtTime(p.start)} – ${clockLabel(h, m + p.duration)}';
  }

  Widget dayLabel(int d, {bool row = false}) {
    final on = d == todayIdx;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: on ? C.hero : null,
        color: on ? null : C.soft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: on ? C.orange : Colors.transparent, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: row ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Text(schoolDays[d], style: ts(row ? 17 : 19, w: w8, c: on ? C.red : C.text)),
          if (on) Text('TODAY', style: ts(10.5, w: w8, c: C.red, ls: .6)),
        ],
      ),
    );
  }

  if (!a.wide) {
    // phone-width layout: one card per day
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var d = 0; d < 5; d++) ...[
        if (d > 0) gap(16),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            dayLabel(d, row: true),
            for (var p = 0; p < ps.length; p++) ...[
              gap(10),
              Text('${p + 1}  ·  ${range(ps[p])}', style: ts(12.5, w: w8, c: C.muted)),
              gap(6),
              SizedBox(height: 118, child: _cell(a, d, p)),
            ],
          ]),
        ),
      ],
    ]);
  }

  const labelW = 140.0, cellH = 150.0, g = 10.0;
  return Panel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const SizedBox(width: labelW),
        for (var p = 0; p < ps.length; p++) ...[
          const SizedBox(width: g),
          Expanded(
            child: Column(children: [
              Text('${p + 1}', style: ts(24, w: w8, c: C.orangeD, h: 1.1)),
              Text(range(ps[p]), style: ts(12.5, w: w7, c: C.muted)),
            ]),
          ),
        ],
      ]),
      for (var d = 0; d < 5; d++) ...[
        const SizedBox(height: g),
        SizedBox(
          height: cellH,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(width: labelW, child: dayLabel(d)),
            for (var p = 0; p < ps.length; p++) ...[const SizedBox(width: g), Expanded(child: _cell(a, d, p))],
          ]),
        ),
      ],
      gap(16),
      Row(children: [
        SketchIcon('pencil', size: 15, color: C.muted),
        const SizedBox(width: 6),
        Flexible(child: muted('Click a class to edit or remove it · click an empty box to add one', size: 13, w: w7)),
      ]),
    ]),
  );
}

/// The class(es) in one period: colored dot, subject, Theory/Lab, and
/// with [details] also the room and teacher. Shows "Free period" when empty.
Widget classLines(Store s, List<ClassSlot> list, {bool details = false}) {
  if (list.isEmpty) return Text('Free period', style: ts(13.5, w: w7, c: C.muted));
  return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    for (final x in list)
      Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Dot(hexColor(s.slotColor(x)), size: 9),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                s.course(x.courseId)?.name ?? 'Subject',
                textDirection: dirOf(s.course(x.courseId)?.name ?? ''),
                overflow: TextOverflow.ellipsis,
                style: ts(13.5, w: w8, c: C.body),
              ),
            ),
          ]),
          if (kindLabel(x.kind).isNotEmpty) Text('  · ${kindLabel(x.kind)}', style: ts(12.5, w: w7, c: C.muted)),
          if (details && x.room.isNotEmpty) Text('  · ${x.room}', style: ts(12.5, w: w7, c: C.muted)),
          if (details && x.teacher.isNotEmpty) Text('  · ${x.teacher}', overflow: TextOverflow.ellipsis, style: ts(12.5, w: w7, c: C.muted)),
        ]),
      ),
  ]);
}
