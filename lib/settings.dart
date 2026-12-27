import 'package:flutter/material.dart';

import 'icons.dart';
import 'models.dart';
import 'main.dart';
import 'marks.dart';
import 'pages.dart';
import 'ui.dart';
import 'updates.dart';

/* ======================= SETTINGS ======================= */

Widget settingsPage(ShellState a) {
  final s = a.store;
  final current = paletteById(s.theme).id;

  Widget themeCard(Palette p) {
    final on = p.id == current;
    return Hoverable(
      tooltip: on ? 'In use' : 'Use this theme',
      onTap: () {
        if (on) return;
        s.theme = p.id;
        s.changed();
        toast(a.context, '${p.name} theme on');
      },
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: h || on ? C.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? C.orange : (h ? C.peach : C.line), width: on ? 2.5 : 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // a tiny version of the app in this theme
          Container(
            height: 112,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                width: 34,
                decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.all(5),
                child: Column(children: [
                  for (var i = 0; i < 4; i++)
                    Container(
                      height: 6,
                      margin: const EdgeInsets.only(bottom: 5),
                      decoration: BoxDecoration(color: i == 0 ? p.accent : p.soft2, borderRadius: BorderRadius.circular(3)),
                    ),
                ]),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Text('Good evening', style: TextStyle(color: p.text, fontSize: 11, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(gradient: LinearGradient(colors: [p.btnA, p.btnB]), borderRadius: BorderRadius.circular(6)),
                      child: const Text('+ New', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.heroA, p.heroB]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(children: [
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('NEXT EXAM', style: TextStyle(color: p.accent2, fontSize: 7.5, fontWeight: FontWeight.w800)),
                            Text('Mid Exam', style: TextStyle(color: p.text, fontSize: 10, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                        Text('3', style: TextStyle(color: p.accent, fontSize: 18, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(children: [
                    for (final c in [p.surface, p.soft2, p.accent, p.accent2, p.muted])
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4), border: Border.all(color: p.line)),
                      ),
                  ]),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: ts(14.5, w: w8)),
                muted(p.tag, size: 12.5, w: w7),
              ]),
            ),
            if (on) SketchIcon('check', size: 22, color: C.orange),
          ]),
        ]),
      ),
    );
  }

  Widget dataRow(String icon, String title, String desc, Widget button) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(13)),
            child: SketchIcon(icon, size: 21, color: C.orangeD),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(15.5, w: w8)),
              const SizedBox(height: 2),
              Text(desc, style: ts(13, c: C.muted, h: 1.4)),
            ]),
          ),
          const SizedBox(width: 12),
          button,
        ]),
      );

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (s.backend.updater case final u?) ...[
      Panel(child: UpdateRow(u, (title, desc, button) => dataRow('download', title, desc, button))),
      gap(),
    ],
    coursesPanel(a),
    gap(),
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle('Marks system'),
        dataRow('grade', 'What new subjects start with', describeScheme(s.scheme),
            SoftButton(s.scheme.items.isEmpty ? 'Set up' : 'Change', small: false, onTap: () => openMarks(a.context, s))),
        muted('To change only one subject, open it on the Grades page.', size: 12.5, w: w7),
      ]),
    ),
    gap(),
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle('Theme', trailing: muted('Click a theme to use it', size: 13, w: w7)),
        Grid([for (final p in palettes) themeCard(p)], cols: a.wide ? 3 : 1, gap: 14),
      ]),
    ),
    gap(),
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle('Font', trailing: muted('Switch app typography anytime', size: 13, w: w7)),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final f in appFonts)
            Pill(
              f.$2,
              on: usableFont(s.font) == f.$1,
              onTap: () {
                if (s.font == f.$1) return;
                s.font = f.$1;
                s.changed();
                toast(a.context, '${f.$2} font on');
              },
            ),
        ]),
      ]),
    ),
    gap(),
    Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardTitle('Your data'),
        Divided([
          dataRow('download', 'Download backup', 'Saves all your subjects, schedule, grades, tasks, exams and lesson files into one file in Downloads.',
              SoftButton('Download', small: false, onTap: a.downloadBackup)),
          dataRow('upload', 'Restore backup', 'Loads a backup file. This replaces everything that is in the app now.',
              SoftButton('Restore', small: false, onTap: a.restoreBackup)),
          dataRow('eraser', 'Clear everything', 'Deletes all your data and files to start fresh. Download a backup first if you might need it.',
              SoftButton('Clear', small: false, danger: true, onTap: a.clearEverything)),
        ]),
        gap(10),
        muted(s.backend.location, size: 12.5, w: w7),
      ]),
    ),
  ]);
}

/// Courses (terms): open, rename, delete, or start a new one.
Widget coursesPanel(ShellState a) {
  final s = a.store;
  Widget row(Term t) {
    final on = t.id == s.active;
    final d = t.data;
    final info = '${d.courses.length} subject${d.courses.length == 1 ? '' : 's'} · '
        '${d.exams.length} exam${d.exams.length == 1 ? '' : 's'} · '
        '${d.tasks.where((x) => !x.done).length} task${d.tasks.where((x) => !x.done).length == 1 ? '' : 's'} to do';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(gradient: on ? C.btn : null, color: on ? null : C.soft, borderRadius: BorderRadius.circular(13)),
          child: SketchIcon('book', size: 21, color: on ? Colors.white : C.muted),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(t.name, overflow: TextOverflow.ellipsis, style: ts(15.5, w: w8))),
              if (on) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(color: C.soft2, borderRadius: BorderRadius.circular(99)),
                  child: Text('Open now', style: ts(11.5, w: w8, c: C.redD)),
                ),
              ],
            ]),
            const SizedBox(height: 2),
            Text(info, style: ts(13, c: C.muted)),
          ]),
        ),
        if (!on) ...[SoftButton('Open', small: false, onTap: () => a.openTerm(t.id)), const SizedBox(width: 6)],
        IconBtn('pencil', tooltip: 'Rename', onTap: () => a.renameCourse(t.id)),
        if (s.terms.length > 1) IconBtn('trash', tooltip: 'Delete course', onTap: () => a.deleteCourse(t.id)),
      ]),
    );
  }

  return Panel(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CardTitle('Courses', trailing: GradButton('New course', icon: 'plus', onTap: a.newCourse)),
      Text(
        'Each course has its own subjects, schedule, to-do list, exams, grades, lessons and calendar. '
        'A new course starts empty. The cumulative average and the theme are shared by all courses.',
        style: ts(13.5, c: C.body, h: 1.5),
      ),
      gap(6),
      Divided([for (final t in s.terms) row(t)]),
    ]),
  );
}
