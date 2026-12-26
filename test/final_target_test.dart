import 'package:college_planner/models.dart';
import 'package:college_planner/pages.dart';
import 'package:college_planner/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Never touches the real data file.
class _MemoryStore extends Store {
  @override
  Future<void> changed() async => notifyListeners();
}

void main() {
  testWidgets('picking a grade shows and keeps the final mark needed', (t) async {
    final c = Course(id: 'x', name: 'X', grades: {'exam1': 6, 'exam2': 6, 'exam3': 6, 'hw1': 1, 'hw2': 1, 'hw3': 1, 'hw4': 1, 'hw5': 1, 'mid': 10, 'labFinal': 14});
    final s = _MemoryStore();
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: ListenableBuilder(listenable: s, builder: (_, _) => FinalTarget(store: s, course: c))),
    ));
    Future<void> pick(String from, String to) async {
      await t.tap(find.text(from).last);
      await t.pumpAndSettle();
      await t.tap(find.text(to).last);
      await t.pumpAndSettle();
    }

    await pick('Pick a grade', 'Very Good (80)');
    expect(find.text('80 - 47 = 33'), findsOneWidget);
    expect(find.byType(TextField), findsNothing); // the mark cannot be typed
    expect(Course.fromJson(c.toJson()).target, 'B');
    await pick('Very Good (80)', 'Excellent (90)');
    expect(find.text('90 - 47 = 43'), findsOneWidget);
    c.grades['labFinal'] = 1; // coursework 34
    await s.changed();
    await t.pumpAndSettle();
    expect(find.textContaining('Out of reach'), findsOneWidget);
  });
}
