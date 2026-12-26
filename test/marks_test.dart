import 'dart:convert';
import 'dart:io';

import 'package:college_planner/backend.dart';
import 'package:college_planner/marks.dart';
import 'package:college_planner/models.dart';
import 'package:college_planner/store.dart';
import 'package:college_planner/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps everything in memory, so tests never touch the real data file.
class _FakeBackend extends Backend {
  String? json;
  bool cleared = false;
  _FakeBackend([this.json]);
  @override
  Future<void> init() async {}
  @override
  String get location => '';
  @override
  Future<String?> readData() async => json;
  @override
  Future<void> writeData(String j) async => json = j;
  @override
  Future<void> clearFiles() async => cleared = true;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _TestStore extends Store {
  @override
  final Backend backend;
  _TestStore(this.backend);
}

Future<(_TestStore, _FakeBackend)> _start([String? json]) async {
  final b = _FakeBackend(json);
  final s = _TestStore(b);
  await s.init();
  return (s, b);
}

void main() {
  final samples = File('test/samples_1_0.json').readAsStringSync();

  test('a new install starts empty', () async {
    final (s, _) = await _start();
    final d = s.data;
    expect([d.courses, d.tasks, d.exams, d.lessons, d.timetable, s.gpa, s.scheme.items], everyElement(isEmpty));
    expect(d.sessions.length, 3);
  });

  test('untouched samples from version 1.0 are removed, edited ones stay', () async {
    final (s, b) = await _start(samples);
    expect(s.data.courses, isEmpty);
    expect(b.cleared, isTrue);
    final (s2, b2) = await _start(samples.replaceFirst('Calculus II', 'Calculus 3'));
    expect(s2.data.courses.length, 4);
    expect(b2.cleared, isFalse);
  });

  test('older data keeps its marks and the 50 + 50 system, also after saving', () async {
    final old = jsonDecode(samples) as Map;
    old['terms'][0]['data']['courses'][0]['name'] = 'Mine';
    final (s, b) = await _start(jsonEncode(old));
    final (again, _) = await _start(b.json);
    for (final x in [s, again]) {
      expect(earnedMarks(x.data.courses.first), 22);
      expect(x.data.courses.first.scheme.total, 100);
      expect(x.scheme.items.length, 11);
    }
  });

  test('the needed final mark follows the marks system', () {
    final c = Course(id: 'x', name: 'X', grades: {'q': 10}, scheme: const GradeScheme([GradeItem('q', 'Quiz 1', 20, 'exams'), GradeItem('h', 'HW 1', 20, 'hw')], 60));
    expect(finalNeeded(c, bandOf('E')!), 40);
    c.scheme = const GradeScheme([GradeItem('q', 'Quiz 1', 60, 'exams')], 60); // out of 120
    expect(finalNeeded(c, bandOf('B')!), 86);
    c.scheme = const GradeScheme([GradeItem('q', 'Quiz 1', 23, 'exams')], 60.33); // rounds up, never down
    expect(finalNeeded(c, bandOf('B')!) + 10, greaterThanOrEqualTo(marksFor(bandOf('B')!, c.scheme)));
  });

  testWidgets('set up, change and shrink the marks system', (t) async {
    t.view
      ..physicalSize = const Size(900, 1600)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (s, b) = await _start();
    s.data.courses = [
      Course(id: 'a', name: 'Networks', scheme: s.scheme),
      Course(id: 'b', name: 'Security', scheme: s.scheme),
    ];
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: Scaffold(body: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }))));
    Future<void> open(Course? c) async {
      openMarks(ctx, s, course: c);
      await t.pumpAndSettle();
    }

    Future<void> press(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    final save = find.widgetWithText(GradButton, 'Save');
    final marks = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Marks');
    final a = s.data.courses[0], b2 = s.data.courses[1];

    await open(a);
    await press(find.byKey(const ValueKey('add-exams')));
    await press(save); // no marks typed yet
    expect(find.textContaining('type how many marks "Quiz 1"'), findsOneWidget);
    await t.enterText(marks.at(0), '15');
    await press(find.byKey(const ValueKey('add-exams'))); // takes the 15 too
    await press(find.byKey(const ValueKey('add-hw')));
    await t.enterText(marks.at(2), '20');
    await t.pump();
    expect(find.text('50 before the final + 50 final = 100'), findsOneWidget);
    await press(save);
    expect(find.byType(MarksForm), findsNothing);
    for (final m in [a.scheme, b2.scheme, s.scheme]) {
      expect([for (final i in m.items) '${i.label} ${fmtN(i.max)}'], ['Quiz 1 15', 'Quiz 2 15', 'HW 1 20']);
    }
    expect((jsonDecode(b.json!) as Map)['marks']['items'], hasLength(3));

    // a mark that is already entered is never cut or deleted silently
    a.grades[a.scheme.items[0].key] = 12;
    await open(a);
    await t.enterText(marks.at(0), '10');
    await press(save);
    expect(find.textContaining('Networks: Quiz 1 (12)'), findsOneWidget);
    await press(find.byTooltip('Remove').first);
    await press(save);
    expect(find.textContaining('deletes marks'), findsOneWidget);
    await press(find.text('Cancel').last);
    expect(a.grades.values, [12]);
    await press(save);
    await press(find.text('Delete them'));
    expect(a.grades, isEmpty);
    expect(a.scheme.items.length, 2);
    expect(b2.scheme.items.length, 3); // only this subject changed
  });

  test('marks move by name when another subject takes over a system', () {
    final c = Course(id: 'x', name: 'X', grades: {'exam1': 5, 'report': 2});
    final f = fitMarks(c, const GradeScheme([GradeItem('n1', 'Quiz 1', 4, 'exams')], 50));
    expect(f.grades, {'n1': 5});
    expect(f.over, ['Quiz 1 (5)']);
    expect(f.lost, ['Lab report (2)']);
  });
}
