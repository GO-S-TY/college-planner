import 'package:flutter/material.dart';

import 'average.dart';
import 'main.dart';
import 'models.dart';
import 'pages.dart';
import 'ui.dart';

/* ======================= BOLOGNA GUIDE (English) ======================= */
// Translated from "دليل بولونيا للطالب" - Ministry of Higher Education and
// Scientific Research, academic year 2026/2027.

Widget _stat(String big, String title, String desc, {Color? color}) => Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(big, style: ts(30, w: w8, c: color ?? C.redD, h: 1.1)),
        const SizedBox(height: 6),
        Text(title, style: ts(14.5, w: w8)),
        if (desc.isNotEmpty) ...[const SizedBox(height: 4), Text(desc, style: ts(12.5, c: C.muted, h: 1.45))],
      ]),
    );

Widget _box(String title, String body, {Color? tint}) => Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: tint == null ? C.soft : Color.lerp(C.surface, tint, .22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: ts(15, w: w8)),
        const SizedBox(height: 6),
        Text(body, style: ts(13.5, c: C.body, h: 1.5)),
      ]),
    );

Widget _note(String t) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(t, style: ts(13.5, c: C.muted, h: 1.5)),
    );

Widget _section(int n, String title, List<Widget> body) => Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(gradient: C.btn, borderRadius: BorderRadius.circular(11)),
            child: Text('$n', style: ts(15, w: w8, c: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: ts(19, w: w8))),
        ]),
        gap(16),
        ...body,
      ]),
    );

Widget guidePage(ShellState a) {
  final cols = a.wide ? 3 : 1;
  final cols4 = a.wide ? 4 : 2;
  const red = Color(0xFFE38A9A), amber = Color(0xFFE3B07F), rose = Color(0xFFD99A80);

  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    // header card
    Panel(
      gradient: C.hero,
      border: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('MINISTRY OF HIGHER EDUCATION AND SCIENTIFIC RESEARCH · ACADEMIC YEAR 2026/2027', style: ts(11.5, w: w8, c: C.red, ls: .6)),
        const SizedBox(height: 10),
        Text('Bologna Student Guide', style: ts(30, w: w8)),
        const SizedBox(height: 6),
        Text(
          'The most important points for you from the guide for adopting the Bologna Process in Iraqi universities, on one page.',
          style: ts(14.5, c: C.body, h: 1.5),
        ),
        const SizedBox(height: 20),
        Grid([
          _stat('25', 'Study hours', 'of student work equal one ECTS unit'),
          _stat('240', 'Units', "for a bachelor's degree (4 years)"),
          _stat('30', 'Units', 'in one semester'),
          _stat('50%', 'Pass mark', 'for every course'),
        ], cols: cols4),
      ]),
    ),
    gap(),
    _section(1, 'The study system', [
      Grid([
        _stat('2', 'Semesters: Fall and Spring', '15 weeks each, not counting exams'),
        _stat('8', 'Weeks of summer semester (optional)', 'The university opens it when it has the resources'),
        _stat('60', 'Units at most per year', 'No more than 30 units per semester'),
      ], cols: cols),
    ]),
    gap(),
    _section(2, 'Program length and the maximum number of semesters', [
      Grid([
        _stat('6', 'Two-level diploma', 'semesters at most · 120 units', color: amber),
        _stat('12', "Four-level bachelor's", 'semesters at most · 240 units'),
        _stat('15', "Five-level bachelor's", 'semesters at most · 300 units'),
        _stat('18', "Six-level bachelor's", 'semesters at most · 360 units'),
      ], cols: cols4),
      _note('Summer semesters and deferred semesters do not count toward the maximum.'),
    ]),
    gap(),
    _section(3, 'How is a course grade divided?', [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 64,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 40, child: _bar('40%', 'Formative assessment', const Color(0xFF4E6E6A))),
            Expanded(flex: 10, child: _bar('10%', 'Midterm', const Color(0xFF8A6A3E))),
            Expanded(flex: 50, child: _bar('50%', 'Final exam', const Color(0xFF4A3240))),
          ]),
        ),
      ),
      _note(
        'Formative assessment: daily quizzes, homework, reports, projects and discussions. '
        'Your formative score must be at least 35% for you to be allowed into the final exam.',
      ),
    ]),
    gap(),
    _section(4, 'The grading scale', [
      for (final b in gradeScale)
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Color.lerp(C.surface, bandColor(b.code), b.code == 'F' ? .35 : .20),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            SizedBox(width: 38, child: Text(b.code, style: ts(16, w: w8, c: bandColor(b.code)))),
            SizedBox(width: a.wide ? 190 : 120, child: Text(b.name, style: ts(15, w: w8))),
            Expanded(
              child: Text(
                b.code == 'FX' ? 'Fixed with extra work set by the course teacher' : b.meaning,
                style: ts(13.5, c: C.body),
              ),
            ),
            Text(b.code == 'F' ? 'Below 45' : '${b.min} – ${b.max}', style: ts(14.5, w: w8)),
          ]),
        ),
      _note('Fractions are rounded to the nearest whole mark for each course. Remedial (FX) marks can add no more than five marks.'),
    ]),
    gap(),
    _section(5, 'Attendance and absence', [
      Grid([
        _box('7% · Written and electronic warning', 'Equal to the hours of one study week.', tint: amber),
        _box('14% · Final warning', 'Equal to the hours of two weeks, without an official excuse.', tint: rose),
        _box('21% · Highest limit with a valid excuse', 'By decision of the college council (3 weeks).', tint: red),
      ], cols: cols),
      _note('Going over the allowed limit means failing because of absence, and taking the course again (attending and exam).'),
    ]),
    gap(),
    _section(6, 'Exam attempts', [
      Grid([
        _stat('4', 'Attempts for each course', 'Your enrollment is cancelled if you fail after the fourth'),
        _stat('2', 'Attempts in each semester', 'Fall and Spring'),
        _stat('1', 'Attempt in the summer semester', 'Not counted among the attempts'),
      ], cols: cols),
      _note(
        'After using all four attempts, you can ask to come back and take two extra attempts for a fee. '
        'The fee is charged even if you only have to sit the exam. '
        'If you miss the first attempt with a valid excuse approved by the college council, you keep your formative assessment score.',
      ),
    ]),
    gap(),
    _section(7, 'Registration and deferral', [
      Grid([
        _box('Registering for courses', 'Up to 30 units per semester, 7 days before the semester starts. In the summer semester, no more than 20 units.'),
        _box('Withdrawing', 'From one course only, with the approval of the department and your academic advisor, within two weeks of the start of the semester.'),
        _box('Deferral', 'One or two semesters for valid reasons. Apply at least 30 days before the final exams.'),
      ], cols: cols),
      gap(12),
      Grid([
        _box('Cheating in any exam', 'You fail every course you are registered in that semester. If it happens again: dismissal from the college and cancelled enrollment.', tint: red),
        _box('When your studies end', 'If you do not register for two years in a row, use up your attempts, or go over the maximum number of semesters.', tint: rose),
      ], cols: a.wide ? 2 : 1),
    ]),
    gap(),
    _section(8, 'Calculating your average', [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(gradient: C.hero, borderRadius: BorderRadius.circular(16)),
        child: Text(
          'Semester average = sum of (course units × course mark) ÷ sum of units',
          textAlign: TextAlign.center,
          style: ts(16.5, w: w8),
        ),
      ),
      gap(12),
      Grid([
        _box('Graduation average (CGPA)', "Sum of (units × mark) for all courses ÷ 240, for a four-year bachelor's degree."),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Example from the guide', style: ts(15, w: w8)),
            const SizedBox(height: 6),
            Text('5 courses, 30 units in total:\n(5×80 + 6×70 + 7×90 + 4×80 + 8×90) ÷ 30', style: ts(13.5, c: C.body, h: 1.5)),
            const SizedBox(height: 4),
            Text('= 83%', style: ts(28, w: w8, c: C.redD)),
          ]),
        ),
      ], cols: a.wide ? 2 : 1),
      _note(
        'Averages are not rounded to a whole number. The mark that counts for a course is the one you passed it with, '
        'no matter which attempt it was.',
      ),
      gap(12),
      Align(alignment: Alignment.centerLeft, child: GradButton('Open my average calculator', icon: 'star', onTap: () => a.go('average'))),
    ]),
    gap(),
    _section(9, 'Transfer and hosting', [
      Grid([
        _box('Transfer', 'First-year students cannot transfer. From the second year up it is allowed, with the approval of both sides and depending on capacity.'),
        _box('Distance', 'Between two colleges that are 100 km or more apart (except the universities of Baghdad).'),
        _box('Hosting', 'No more than two semesters, for cultural and academic exchange between universities.'),
      ], cols: cols),
    ]),
    gap(18),
    Text(
      'Source: Guide for adopting the Bologna Process in Iraqi universities, 2025/2026, Ministry of Higher Education and Scientific Research. '
      'For details and special cases, see the full guide or your department.',
      style: ts(12.5, c: C.muted, h: 1.5),
    ),
  ]);
}

Widget _bar(String big, String label, Color color) => Container(
      color: color,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(big, style: ts(18, w: w8, c: Colors.white)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w: w7, c: const Color(0xDDFFFFFF))),
      ])),
    );
