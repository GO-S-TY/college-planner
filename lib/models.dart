// Data model. Field names match the backup format of the earlier web version,
// so a backup made there can be restored here.

String _s(dynamic v) => v == null ? '' : v.toString();
double? _d(dynamic v) {
  if (v == null || v == '') return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int _i(dynamic v, int def) => _d(v)?.round() ?? def;
List _l(dynamic v) => v is List ? v : const [];

class FileRef {
  String id, name, type;
  int size;
  FileRef({required this.id, required this.name, this.type = '', this.size = 0});
  factory FileRef.fromJson(Map m) =>
      FileRef(id: _s(m['id']), name: _s(m['name']), type: _s(m['type']), size: _i(m['size'], 0));
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'type': type, 'size': size};
}

class Course {
  String id, name, teacher, color, code, room, notes, credits;
  Map<String, double> grades;

  /// The final grade wanted for this subject: a [GradeBand] code, or '' when not picked.
  String target;

  /// What counts in this subject and for how many marks.
  GradeScheme scheme;
  Course({
    required this.id,
    required this.name,
    this.teacher = '',
    this.color = '#c48aa0',
    this.code = '',
    this.room = '',
    this.notes = '',
    this.credits = '',
    this.target = '',
    this.scheme = standardScheme,
    Map<String, double>? grades,
  }) : grades = grades ?? {};
  factory Course.fromJson(Map m) {
    final g = <String, double>{};
    if (m['grades'] is Map) {
      (m['grades'] as Map).forEach((k, v) {
        final d = _d(v);
        if (d != null) g[k.toString()] = d;
      });
    }
    return Course(
      id: _s(m['id']),
      name: _s(m['name']),
      teacher: _s(m['teacher']),
      color: m['color'] == null ? '#c48aa0' : _s(m['color']),
      code: _s(m['code']),
      room: _s(m['room']),
      notes: _s(m['notes']),
      credits: _s(m['credits']),
      target: bandOf(_s(m['target']))?.code ?? '',
      scheme: m['scheme'] is Map ? GradeScheme.fromJson(m['scheme'] as Map) : standardScheme,
      grades: g,
    );
  }
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'teacher': teacher,
        'color': color,
        'code': code,
        'room': room,
        'notes': notes,
        'credits': credits,
        'target': target,
        'scheme': scheme.toJson(),
        'grades': grades,
      };
}

class Task {
  String id, title, courseId, due, priority;
  bool done;
  Task({required this.id, required this.title, this.courseId = '', this.due = '', this.priority = 'medium', this.done = false});
  factory Task.fromJson(Map m) => Task(
        id: _s(m['id']),
        title: _s(m['title']),
        courseId: _s(m['courseId']),
        due: _s(m['due']),
        priority: m['priority'] == null ? 'medium' : _s(m['priority']),
        done: m['done'] == true,
      );
  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'courseId': courseId, 'due': due, 'priority': priority, 'done': done};
}

class Exam {
  String id, courseId, title, date, time, room, notes, color, type;
  bool done;
  Exam({
    required this.id,
    required this.title,
    required this.date,
    this.courseId = '',
    this.time = '',
    this.room = '',
    this.notes = '',
    this.color = '',
    this.type = 'quiz',
    this.done = false,
  });
  static String _inferType(String title) {
    final t = title.toLowerCase();
    if (t.contains('final')) return 'final';
    if (t.contains('mid')) return 'mid';
    return 'quiz';
  }

  factory Exam.fromJson(Map m) {
    final title = _s(m['title']);
    final rawType = _s(m['type']);
    return Exam(
      id: _s(m['id']),
      courseId: _s(m['courseId']),
      title: title,
      date: _s(m['date']),
      time: _s(m['time']),
      room: _s(m['room']),
      notes: _s(m['notes']),
      color: _s(m['color']),
      type: rawType.isEmpty ? _inferType(title) : rawType,
      done: m['done'] == true,
    );
  }
  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'date': date,
        'time': time,
        'room': room,
        'notes': notes,
        'color': color,
        'type': type,
        'done': done,
      };
}

class Lesson {
  String id, courseId, title, date, notes;
  List<FileRef> files;
  Lesson({required this.id, required this.title, this.courseId = '', this.date = '', this.notes = '', List<FileRef>? files})
      : files = files ?? [];
  factory Lesson.fromJson(Map m) => Lesson(
        id: _s(m['id']),
        courseId: _s(m['courseId']),
        title: _s(m['title']),
        date: _s(m['date']),
        notes: _s(m['notes']),
        files: _l(m['files']).whereType<Map>().map(FileRef.fromJson).toList(),
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'date': date,
        'notes': notes,
        'files': files.map((f) => f.toJson()).toList(),
      };
}

class Session {
  String id, title, start, courseId;
  int duration;
  Session({required this.id, required this.start, this.title = '', this.courseId = '', this.duration = 120});
  factory Session.fromJson(Map m) => Session(
        id: _s(m['id']),
        title: _s(m['title']),
        start: m['start'] == null ? '08:30' : _s(m['start']),
        courseId: _s(m['courseId']),
        duration: _i(m['duration'], 120),
      );
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'start': start, 'courseId': courseId, 'duration': duration};
}

/// One class in the weekly timetable.
/// [day]: 0 = Sunday ... 4 = Thursday. [period]: index into the sorted sessions (0 = 8:30).
/// [kind]: 'theory' or 'lab'. [color]: '' means use the subject's color.
class ClassSlot {
  String id, courseId, kind, teacher, room, color;
  int day, period;
  ClassSlot({
    required this.id,
    required this.day,
    required this.period,
    this.courseId = '',
    this.kind = 'theory',
    this.teacher = '',
    this.room = '',
    this.color = '',
  });
  factory ClassSlot.fromJson(Map m) => ClassSlot(
        id: _s(m['id']),
        day: _i(m['day'], 0),
        period: _i(m['period'], 0),
        courseId: _s(m['courseId']),
        kind: m['kind'] == null ? 'theory' : _s(m['kind']),
        teacher: _s(m['teacher']),
        room: _s(m['room']),
        color: _s(m['color']),
      );
  Map<String, dynamic> toJson() =>
      {'id': id, 'day': day, 'period': period, 'courseId': courseId, 'kind': kind, 'teacher': teacher, 'room': room, 'color': color};
}

class AppData {
  List<Course> courses;
  List<Task> tasks;
  List<Exam> exams;
  List<Lesson> lessons;
  List<Session> sessions;
  List<ClassSlot> timetable;
  List<GpaCourse> gpa;
  int sessionLen;
  bool ttSeeded;
  String theme;
  AppData({
    List<Course>? courses,
    List<Task>? tasks,
    List<Exam>? exams,
    List<Lesson>? lessons,
    List<Session>? sessions,
    List<ClassSlot>? timetable,
    List<GpaCourse>? gpa,
    this.sessionLen = 120,
    this.ttSeeded = false,
    this.theme = '',
  })  : courses = courses ?? [],
        tasks = tasks ?? [],
        exams = exams ?? [],
        lessons = lessons ?? [],
        sessions = sessions ?? [],
        timetable = timetable ?? [],
        gpa = gpa ?? [];

  factory AppData.fromJson(Map m) => AppData(
        courses: _l(m['courses']).whereType<Map>().map(Course.fromJson).toList(),
        tasks: _l(m['tasks']).whereType<Map>().map(Task.fromJson).toList(),
        exams: _l(m['exams']).whereType<Map>().map(Exam.fromJson).toList(),
        lessons: _l(m['lessons']).whereType<Map>().map(Lesson.fromJson).toList(),
        sessions: _l(m['sessions']).whereType<Map>().map(Session.fromJson).toList(),
        timetable: _l(m['timetable']).whereType<Map>().map(ClassSlot.fromJson).toList(),
        gpa: _l(m['gpa']).whereType<Map>().map(GpaCourse.fromJson).toList(),
        sessionLen: _i(m['sessionLen'], 0),
        ttSeeded: m['ttSeeded'] == true,
        theme: _s(m['theme']),
      );
  Map<String, dynamic> toJson() => {
        'courses': courses.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'exams': exams.map((e) => e.toJson()).toList(),
        'lessons': lessons.map((e) => e.toJson()).toList(),
        'sessions': sessions.map((e) => e.toJson()).toList(),
        'timetable': timetable.map((e) => e.toJson()).toList(),
        'gpa': gpa.map((e) => e.toJson()).toList(),
        'sessionLen': sessionLen,
        'ttSeeded': ttSeeded,
        'theme': theme,
      };
}

/* ---------- marks ---------- */
/// Parts of the coursework: id, heading, and the name a new item gets.
const gradeGroups = [
  ('exams', 'Quizzes', 'Quiz'),
  ('hw', 'Homework', 'HW'),
  ('mid', 'Midterm', 'Midterm'),
  ('lab', 'Laboratory', 'Lab'),
  ('other', 'Other', 'Other'),
];

/// One thing that counts, e.g. "Quiz 1" worth [max] marks. [key] links it to [Course.grades].
class GradeItem {
  final String key, label, group;
  final double max;
  const GradeItem(this.key, this.label, this.max, this.group);
  Map<String, dynamic> toJson() => {'key': key, 'label': label, 'group': group, 'max': max};
}

/// How a subject is marked. The user decides the items and what each is worth.
class GradeScheme {
  final List<GradeItem> items;
  final double finalMax;
  const GradeScheme(this.items, this.finalMax);

  factory GradeScheme.fromJson(Map m) {
    final items = <GradeItem>[];
    for (final i in _l(m['items']).whereType<Map>()) {
      final key = _s(i['key']), max = _d(i['max']) ?? 0;
      if (key.isEmpty || max <= 0 || items.any((x) => x.key == key)) continue;
      final group = gradeGroups.any((g) => g.$1 == i['group']) ? _s(i['group']) : 'other';
      items.add(GradeItem(key, _s(i['label']), max, group));
    }
    final f = _d(m['final']) ?? 0;
    return GradeScheme(items, f < 0 ? 0 : f);
  }
  Map<String, dynamic> toJson() => {'final': finalMax, 'items': [for (final i in items) i.toJson()]};

  double get coursework => items.fold(0, (a, i) => a + i.max);
  double get total => coursework + finalMax;
}

/// The Bologna 50 + 50. Subjects saved before the marks could be changed use this.
const standardScheme = GradeScheme([
  GradeItem('exam1', 'Quiz 1', 6, 'exams'),
  GradeItem('exam2', 'Quiz 2', 6, 'exams'),
  GradeItem('exam3', 'Quiz 3', 6, 'exams'),
  GradeItem('hw1', 'HW 1', 1, 'hw'),
  GradeItem('hw2', 'HW 2', 1, 'hw'),
  GradeItem('hw3', 'HW 3', 1, 'hw'),
  GradeItem('hw4', 'HW 4', 1, 'hw'),
  GradeItem('hw5', 'HW 5', 1, 'hw'),
  GradeItem('mid', 'Midterm exam', 10, 'mid'),
  GradeItem('labFinal', 'Lab final exam', 14, 'lab'),
  GradeItem('report', 'Lab report', 3, 'lab'),
], 50);

/// Nothing set up yet.
const emptyScheme = GradeScheme([], 50);

/// Marks entered so far. The final exam is never entered, only calculated.
double earnedMarks(Course c) => c.scheme.items.fold(0, (a, i) => a + (c.grades[i.key] ?? 0));

typedef MarksFit = ({Map<String, double> grades, List<String> lost, List<String> over});

/// The marks of [c] moved to the scheme [to]: the same item, or one with the same name.
/// [lost] have no place in it, [over] are higher than the item is now worth.
MarksFit fitMarks(Course c, GradeScheme to) {
  final grades = <String, double>{}, lost = <String>[], over = <String>[];
  for (final old in c.scheme.items) {
    final v = c.grades[old.key];
    if (v == null) continue;
    final free = to.items.where((i) => !grades.containsKey(i.key));
    final now = free.where((i) => i.key == old.key).firstOrNull ?? free.where((i) => i.group == old.group && i.label == old.label).firstOrNull;
    if (now == null) {
      lost.add('${old.label} (${fmtN(v)})');
      continue;
    }
    grades[now.key] = v;
    if (v > now.max) over.add('${now.label} (${fmtN(v)})');
  }
  return (grades: grades, lost: lost, over: over);
}

String fmtN(num n) {
  final s = n.toStringAsFixed(2);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

/* ---------- cumulative average (Bologna) ---------- */
/// A grade on the Bologna scale. [value] is the mark counted when you only
/// pick the grade (the lowest mark of its range); a typed mark overrides it.
class GradeBand {
  final String code, name, meaning;
  final int min, max;
  final double value;
  const GradeBand(this.code, this.name, this.meaning, this.min, this.max, this.value);
  String get range => code == 'F' ? 'below 45' : '$min – $max';
}

const gradeScale = <GradeBand>[
  GradeBand('A', 'Excellent', 'Outstanding performance', 90, 100, 90),
  GradeBand('B', 'Very Good', 'Above average, with some errors', 80, 89, 80),
  GradeBand('C', 'Good', 'Sound work, with notable errors', 70, 79, 70),
  GradeBand('D', 'Medium', 'Acceptable, with major shortcomings', 60, 69, 60),
  GradeBand('E', 'Acceptable', 'Meets the minimum', 50, 59, 50),
  GradeBand('FX', 'Pass by decision', 'Fixed with extra work from the teacher', 45, 49, 45),
  GradeBand('F', 'Weak (Fail)', 'Fail, retake the course', 0, 44, 0),
];

GradeBand? bandOf(String code) => gradeScale.where((b) => b.code == code).firstOrNull;

/// Total marks needed for the lowest mark of [band], e.g. 80, or 96 when a subject is out of 120.
double marksFor(GradeBand band, GradeScheme s) => band.min * s.total / 100;

/// Marks needed in the final exam to reach [band]. More than the final is worth
/// means out of reach. Rounded up, so the shown mark is always enough.
double finalNeeded(Course c, GradeBand band) {
  final n = marksFor(band, c.scheme) - earnedMarks(c);
  return n <= 0 ? 0 : (n * 100 - 1e-6).ceil() / 100;
}

/// The grade a mark falls in (marks are rounded to a whole number first).
GradeBand bandForMark(double mark) {
  final m = mark.round();
  return gradeScale.firstWhere((b) => m >= b.min, orElse: () => gradeScale.last);
}

/// One finished (or ongoing) course in the average calculator.
/// [stage]: 1-4 (year). [semester]: 1 = Fall, 2 = Spring. [grade]: a [GradeBand] code or '' (not graded yet).
class GpaCourse {
  String id, name, grade;
  int stage, semester;
  double units;
  double? mark;
  GpaCourse({required this.id, required this.stage, this.semester = 1, this.name = '', this.units = 5, this.grade = '', this.mark});
  factory GpaCourse.fromJson(Map m) => GpaCourse(
        id: _s(m['id']),
        stage: _i(m['stage'], 1),
        semester: _i(m['semester'], 1),
        name: _s(m['name']),
        units: _d(m['units']) ?? 5,
        grade: _s(m['grade']),
        mark: _d(m['mark']),
      );
  Map<String, dynamic> toJson() => {'id': id, 'stage': stage, 'semester': semester, 'name': name, 'units': units, 'grade': grade, 'mark': mark};

  /// The mark used in the average, or null if the course has no grade yet.
  double? get value => mark != null ? mark!.roundToDouble() : bandOf(grade)?.value;
}

/// Weighted average: sum(units x mark) / sum(units). Null when nothing is graded.
({double? avg, double units, int count}) weightedAverage(Iterable<GpaCourse> list) {
  var sum = 0.0, units = 0.0, n = 0;
  for (final c in list) {
    final v = c.value;
    if (v == null || c.units <= 0) continue;
    sum += v * c.units;
    units += c.units;
    n++;
  }
  return (avg: units == 0 ? null : sum / units, units: units, count: n);
}

/// The grade an average falls in. Averages are not rounded (Bologna guide),
/// so 79.59 is still Good (C), not Very Good.
GradeBand bandForAverage(double avg) => gradeScale.firstWhere((b) => avg >= b.min, orElse: () => gradeScale.last);

/// A course (term / semester) with its own subjects, schedule, tasks, exams and lessons.
class Term {
  String id, name;
  AppData data;
  Term({required this.id, required this.name, required this.data});
}
