import 'dart:io';

import 'package:college_planner/main.dart';
import 'package:college_planner/marks.dart';
import 'package:college_planner/models.dart';
import 'package:college_planner/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Never touches the real data file.
class _MemoryStore extends Store {
  @override
  Future<void> changed() async => notifyListeners();
}

/// Every page must fit a small phone and a desktop window without overflowing.
void main() {
  setUpAll(() async {
    final font = File('assets/fonts/PixelifySans.ttf').readAsBytesSync();
    await (FontLoader('Pixelify Sans')..addFont(Future.value(ByteData.sublistView(font)))).load();
  });
  for (final (name, size) in [('phone', const Size(360, 740)), ('tablet', const Size(700, 1000)), ('desktop', const Size(1280, 800))]) {
    testWidgets('all pages fit on a $name', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final day = DateTime.now().add(const Duration(days: 2)).toIso8601String().substring(0, 10);
      final s = _MemoryStore()..theme = 'p1';
      s.data = AppData(sessionLen: 120)
        ..courses = [Course(id: 'a', name: 'Introduction to Network Programming', teacher: 'Dr. Smith', target: 'A', grades: {'exam1': 6}), Course(id: 'b', name: 'Not set up yet', scheme: emptyScheme)]
        ..tasks = [Task(id: 't', title: 'Finish the second homework about sockets', courseId: 'a', due: day, priority: 'high')]
        ..exams = [Exam(id: 'e', courseId: 'a', title: 'Final Exam', date: day, time: '10:00', room: 'Hall B12')]
        ..lessons = [Lesson(id: 'l', courseId: 'a', title: 'Sockets', date: day, notes: 'Notes')]
        ..timetable = [ClassSlot(id: 'c', day: 1, period: 0, courseId: 'a', kind: 'theory', teacher: 'Dr. Smith', room: 'Room 3')];
      s.data.sessions = s.defaultSessions();
      s.gpa = [GpaCourse(id: 'g', stage: 1, name: 'Mathematics', grade: 'E')];
      final problems = <String>{};
      var page = '';
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final at = RegExp(r'lib/\w+\.dart:\d+').firstMatch(d.toString())?.group(0) ?? '';
        problems.add('$page: ${d.exceptionAsString().split('\n').first} $at');
      };
      page = 'dashboard';
      await t.pumpWidget(CollegePlannerApp(store: s));
      final shell = t.state<ShellState>(find.byType(Shell));
      for (final v in ['dashboard', 'schedule', 'tasks', 'exams', 'grades', 'average', 'lessons', 'calendar', 'courses', 'guide', 'settings']) {
        page = v;
        shell.go(v);
        await t.pump(const Duration(milliseconds: 500));
      }
      page = 'one subject';
      shell.openGrade('a');
      await t.pump(const Duration(milliseconds: 500));
      page = 'subject without marks';
      shell.openGrade('b');
      await t.pump(const Duration(milliseconds: 500));
      page = 'marks system';
      openMarks(shell.context, s, course: s.data.courses.first);
      await t.pumpAndSettle();
      expect(find.byType(MarksForm), findsOneWidget);
      Navigator.pop(t.element(find.byType(MarksForm)));
      await t.pumpAndSettle();
      page = 'day';
      shell.openDay(day);
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpWidget(const SizedBox());
      FlutterError.onError = old;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
