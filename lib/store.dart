import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'dates.dart';
import 'models.dart';

const courseColors = ['#c48aa0', '#e3a3bd', '#a87aa8', '#d9a8b0', '#b98fb8', '#9d6f8f', '#f0bfd0', '#c9a0b4'];

/// The timetable PDF's colors, softened for the dark theme:
/// peach, cyan, blue-grey, green, yellow, grey, blue.
const ttColors = ['#e9a98c', '#6fc9cc', '#8fb0b0', '#a6d17a', '#d9cf6e', '#a3a3a3', '#7fa9dd'];

/// Exam colors: red for final exams, orange for midterms, default for quizzes.
const examRed = '#e5484d';
const examOrange = '#ef8a5a';
const examColors = [examRed, examOrange, '#d9cf6e', '#a6d17a', '#6fc9cc', '#7fa9dd', '#b98fb8'];

String examTypeColor(String type) => switch (type) {
      'mid' => examOrange,
      'final' => examRed,
      _ => '',
    };

String examTypeLabel(String type) => switch (type) {
      'mid' => 'Mid',
      'final' => 'Final',
      _ => 'Quiz',
    };

final _rnd = Random();
String uid() => List.generate(10, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[_rnd.nextInt(36)]).join();

/// Holds all app data, saves it to %APPDATA%\College Planner\data.json,
/// and keeps lesson files in %APPDATA%\College Planner\files.
class Store extends ChangeNotifier {
  /* ---------- courses (terms) ----------
     Each course has its own subjects, schedule, tasks, exams, lessons and
     grades. The theme and the cumulative average are shared by all. */
  List<Term> terms = [];
  String active = '';
  String theme = '';
  String font = 'Pixelify Sans';
  List<GpaCourse> gpa = [];

  Term get term => terms.firstWhere((t) => t.id == active, orElse: () => terms.first);

  /// The open course's data. Everything in the app reads and writes this.
  AppData get data => term.data;
  set data(AppData d) {
    if (terms.isEmpty) {
      terms.add(Term(id: uid(), name: 'Course 1', data: d));
      active = terms.first.id;
    } else {
      term.data = d;
    }
  }

  late Directory dir, filesDir;
  late File dbFile;

  Future<void> init() async {
    final base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    dir = Directory('$base${Platform.pathSeparator}College Planner');
    filesDir = Directory('${dir.path}${Platform.pathSeparator}files');
    await filesDir.create(recursive: true);
    dbFile = File('${dir.path}${Platform.pathSeparator}data.json');
    if (await dbFile.exists()) {
      try {
        _loadRoot(jsonDecode(await dbFile.readAsString()) as Map);
      } catch (_) {
        // keep the unreadable file aside instead of losing it
        await dbFile.copy('${dbFile.path}.broken-${DateTime.now().millisecondsSinceEpoch}');
        terms = [];
        await seed();
      }
    } else {
      await seed();
    }
    _fixAll();
    await save();
  }

  /// Reads the saved file. Older files held a single data set; that becomes "Course 1".
  void _loadRoot(Map m, {bool keepTheme = false}) {
    if (m['terms'] is List) {
      terms = [
        for (final t in (m['terms'] as List).whereType<Map>())
          Term(id: t['id']?.toString() ?? uid(), name: t['name']?.toString() ?? 'Course', data: AppData.fromJson((t['data'] as Map?) ?? const {})),
      ];
      active = m['active']?.toString() ?? '';
      final th = m['theme']?.toString() ?? '';
      if (!keepTheme || th.isNotEmpty) theme = th;
      final fn = m['font']?.toString() ?? '';
      if (fn.isNotEmpty) font = fn;
      gpa = [for (final g in (m['gpa'] is List ? m['gpa'] as List : const []).whereType<Map>()) GpaCourse.fromJson(g)];
    } else {
      final d = AppData.fromJson(m);
      terms = [Term(id: uid(), name: 'Course 1', data: d)];
      active = terms.first.id;
      if (!keepTheme || d.theme.isNotEmpty) theme = d.theme;
      gpa = d.gpa;
      d.gpa = [];
      d.theme = '';
    }
    if (terms.isEmpty) terms = [newTerm('Course 1')];
    if (!terms.any((t) => t.id == active)) active = terms.first.id;
  }

  Map<String, dynamic> _rootJson() => {
        'format': 2,
        'theme': theme,
        'font': font,
        'active': active,
        'gpa': gpa.map((e) => e.toJson()).toList(),
        'terms': [for (final t in terms) {'id': t.id, 'name': t.name, 'data': t.data.toJson()}],
      };

  /// Small repairs, for every course.
  void _fixAll() {
    final keep = active;
    for (final t in terms) {
      active = t.id;
      if (data.sessions.isEmpty) data.sessions = defaultSessions();
      if (data.sessionLen != 120) {
        for (final s in data.sessions) {
          s.duration = 120;
        }
        data.sessionLen = 120;
      }
    }
    active = keep;
  }

  /// A fresh, empty course with the usual three periods.
  Term newTerm(String name) => Term(
        id: uid(),
        name: name,
        data: AppData(sessionLen: 120, ttSeeded: true, sessions: [
          for (final st in ['08:30', '10:30', '12:30']) Session(id: uid(), start: st, duration: 120),
        ]),
      );

  Future<void> addTerm(String name) async {
    final t = newTerm(name.trim().isEmpty ? 'Course ${terms.length + 1}' : name.trim());
    terms.add(t);
    active = t.id;
    await changed();
  }

  Future<void> switchTerm(String id) async {
    if (id == active || !terms.any((t) => t.id == id)) return;
    active = id;
    await changed();
  }

  Future<void> renameTerm(String id, String name) async {
    final t = terms.where((t) => t.id == id).firstOrNull;
    if (t == null || name.trim().isEmpty) return;
    t.name = name.trim();
    await changed();
  }

  /// Deletes a course and its lesson files. The last course can't be deleted.
  Future<void> deleteTerm(String id) async {
    if (terms.length < 2) return;
    final t = terms.where((t) => t.id == id).firstOrNull;
    if (t == null) return;
    for (final l in t.data.lessons) {
      for (final f in l.files) {
        final file = storedFile(f);
        if (await file.exists()) await file.delete();
      }
    }
    terms.remove(t);
    if (active == id) active = terms.first.id;
    await changed();
  }

  Future<void> save() async {
    final tmp = File('${dbFile.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent(' ').convert(_rootJson()), flush: true);
    await tmp.rename(dbFile.path);
  }

  /// Call after changing [data].
  Future<void> changed() async {
    notifyListeners();
    await save();
  }

  /* ---------- lookups ---------- */
  Course? course(String id) {
    for (final c in data.courses) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<Exam> upcomingExams() => data.exams.where((e) => !e.done && daysUntil(e.date) >= 0).toList()
    ..sort((a, b) => (a.date + a.time).compareTo(b.date + b.time));
  List<Exam> pastExams() => data.exams.where((e) => e.done || daysUntil(e.date) < 0).toList()..sort((a, b) => b.date.compareTo(a.date));
  List<Task> sortTasks(Iterable<Task> l) => l.toList()
    ..sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      return (a.due.isEmpty ? '9999' : a.due).compareTo(b.due.isEmpty ? '9999' : b.due);
    });
  List<Session> sortedSessions() => data.sessions.toList()..sort((a, b) => a.start.compareTo(b.start));

  /* ---------- weekly timetable ---------- */
  /// Timetable day for a date: Sunday = 0 ... Thursday = 4, or -1 on Friday/Saturday.
  static int dayIndex(DateTime d) => d.weekday == DateTime.sunday ? 0 : (d.weekday <= DateTime.thursday ? d.weekday : -1);

  List<ClassSlot> classesAt(int day, int period) => data.timetable.where((x) => x.day == day && x.period == period).toList();

  String slotColor(ClassSlot x) => x.color.isNotEmpty ? x.color : (course(x.courseId)?.color ?? '#c48aa0');

  String nextColor() => courseColors[data.courses.length % courseColors.length];

  List<Session> defaultSessions() => [
        for (var i = 0; i < 3; i++)
          Session(
            id: uid(),
            start: ['08:30', '10:30', '12:30'][i],
            duration: 120,
            courseId: i < data.courses.length ? data.courses[i].id : '',
          ),
      ];

  /* ---------- deleting ---------- */
  Future<void> deleteCourse(String id) async {
    for (final t in data.tasks) {
      if (t.courseId == id) t.courseId = '';
    }
    for (final e in data.exams) {
      if (e.courseId == id) e.courseId = '';
    }
    for (final l in data.lessons) {
      if (l.courseId == id) l.courseId = '';
    }
    for (final s in data.sessions) {
      if (s.courseId == id) s.courseId = '';
    }
    data.timetable.removeWhere((x) => x.courseId == id);
    data.courses.removeWhere((c) => c.id == id);
    await changed();
  }

  Future<void> deleteLesson(String id) async {
    final l = data.lessons.where((x) => x.id == id).firstOrNull;
    if (l != null) {
      for (final f in l.files) {
        await _deleteStored(f);
      }
    }
    data.lessons.removeWhere((x) => x.id == id);
    await changed();
  }

  /* ---------- lesson files ---------- */
  String _safe(String name) => name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  File storedFile(FileRef f) => File('${filesDir.path}${Platform.pathSeparator}${f.id}_${_safe(f.name)}');

  Future<void> _deleteStored(FileRef f) async {
    try {
      final file = storedFile(f);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  static String guessType(String name) {
    final e = name.split('.').last.toLowerCase();
    const img = ['png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp'];
    if (img.contains(e)) return 'image/$e';
    if (e == 'pdf') return 'application/pdf';
    if (e == 'txt' || e == 'md' || e == 'py') return 'text/plain';
    return '';
  }

  Future<int> addFiles(Lesson lesson, List<String> paths) async {
    var n = 0;
    for (final p in paths) {
      final src = File(p);
      if (!await src.exists()) continue;
      final name = p.split(RegExp(r'[\\/]')).last;
      final ref = FileRef(id: uid(), name: name, type: guessType(name), size: await src.length());
      await src.copy(storedFile(ref).path);
      lesson.files.add(ref);
      n++;
    }
    await changed();
    return n;
  }

  Future<void> removeFile(Lesson lesson, FileRef f) async {
    lesson.files.removeWhere((x) => x.id == f.id);
    await _deleteStored(f);
    await changed();
  }

  /// Opens a file with its default Windows program.
  Future<bool> openFile(FileRef f) async {
    final file = storedFile(f);
    if (!await file.exists()) return false;
    await Process.run('explorer.exe', [file.path]);
    return true;
  }

  /// Copies a file to Downloads and shows it in File Explorer.
  Future<String?> downloadFile(FileRef f) async {
    final file = storedFile(f);
    if (!await file.exists()) return null;
    final dl = Directory('${Platform.environment['USERPROFILE'] ?? dir.path}${Platform.pathSeparator}Downloads');
    await dl.create(recursive: true);
    var target = File('${dl.path}${Platform.pathSeparator}${_safe(f.name)}');
    var i = 1;
    while (await target.exists()) {
      final dot = f.name.lastIndexOf('.');
      final base = dot > 0 ? f.name.substring(0, dot) : f.name;
      final ext = dot > 0 ? f.name.substring(dot) : '';
      target = File('${dl.path}${Platform.pathSeparator}${_safe('$base ($i)$ext')}');
      i++;
    }
    await file.copy(target.path);
    await Process.run('explorer.exe', ['/select,', target.path]);
    return target.path;
  }

  /* ---------- Windows file dialogs (no plugins needed) ---------- */
  static Future<String> _ps(String script) async {
    final full = '[Console]::OutputEncoding = [Text.Encoding]::UTF8; Add-Type -AssemblyName System.Windows.Forms; '
        r'$owner = New-Object System.Windows.Forms.Form -Property @{TopMost = $true; ShowInTaskbar = $false}; '
        '$script';
    final bytes = <int>[];
    for (final c in full.codeUnits) {
      bytes
        ..add(c & 0xff)
        ..add(c >> 8);
    }
    final r = await Process.run(
      'powershell.exe',
      ['-NoProfile', '-NonInteractive', '-STA', '-WindowStyle', 'Hidden', '-EncodedCommand', base64Encode(bytes)],
      stdoutEncoding: utf8,
    );
    return (r.stdout as String).trim();
  }

  static Future<List<String>> pickFiles({String title = 'Attach files', String filter = 'All files (*.*)|*.*', bool multi = true}) async {
    final out = await _ps(r'$d = New-Object System.Windows.Forms.OpenFileDialog; '
        '\$d.Title = "${title.replaceAll('"', '')}"; \$d.Filter = "$filter"; \$d.Multiselect = \$${multi ? 'true' : 'false'}; '
        r'if ($d.ShowDialog($owner) -eq "OK") { $d.FileNames -join "|" }');
    return out.isEmpty ? [] : out.split('|').where((s) => s.isNotEmpty).toList();
  }

  static Future<String?> pickSavePath(String suggested) async {
    final out = await _ps(r'$d = New-Object System.Windows.Forms.SaveFileDialog; '
        '\$d.FileName = "$suggested"; \$d.Filter = "Backup file (*.json)|*.json"; '
        r'if ($d.ShowDialog($owner) -eq "OK") { $d.FileName }');
    return out.isEmpty ? null : out;
  }

  /* ---------- backup (same format as the web version) ---------- */
  Future<String?> exportBackup() async {
    final path = await pickSavePath('college-planner-backup-${todayStr()}.json');
    if (path == null) return null;
    final files = <String, dynamic>{};
    for (final l in [for (final t in terms) ...t.data.lessons]) {
      for (final f in l.files) {
        final file = storedFile(f);
        if (!await file.exists()) continue;
        final b64 = base64Encode(await file.readAsBytes());
        files[f.id] = {...f.toJson(), 'data': 'data:${f.type.isEmpty ? 'application/octet-stream' : f.type};base64,$b64'};
      }
    }
    await File(path).writeAsString(jsonEncode({'version': 2, 'state': _rootJson(), 'files': files}));
    return path;
  }

  /// Returns null on success, or an error message.
  Future<String?> importBackup(String path) async {
    try {
      final m = jsonDecode(await File(path).readAsString()) as Map;
      // old backups hold one data set, new ones hold every course
      _loadRoot(m['state'] as Map, keepTheme: true);
      if (await filesDir.exists()) await filesDir.delete(recursive: true);
      await filesDir.create(recursive: true);
      final files = (m['files'] is Map) ? m['files'] as Map : const {};
      final refs = {for (final t in terms) for (final l in t.data.lessons) for (final f in l.files) f.id: f};
      for (final e in files.entries) {
        final ref = refs[e.key.toString()];
        final dataUrl = (e.value is Map) ? (e.value as Map)['data']?.toString() ?? '' : '';
        final comma = dataUrl.indexOf(',');
        if (ref == null || comma < 0) continue;
        await storedFile(ref).writeAsBytes(base64Decode(dataUrl.substring(comma + 1)));
      }
      _fixAll();
      await changed();
      return null;
    } catch (e) {
      return 'That file is not a valid backup.';
    }
  }

  Future<void> clearAll() async {
    // every course and the average are removed; the theme stays
    terms = [newTerm('Course 1')];
    active = terms.first.id;
    gpa = [];
    if (await filesDir.exists()) await filesDir.delete(recursive: true);
    await filesDir.create(recursive: true);
    await changed();
  }

  /* ---------- demo data for the first start ---------- */
  Future<void> seed() async {
    final cs = [
      Course(id: uid(), name: 'Calculus II', teacher: 'Dr. Haddad', color: courseColors[0], code: 'MATH 201', room: 'Room 114', credits: '4'),
      Course(id: uid(), name: 'Organic Chemistry', teacher: 'Dr. Rivera', color: courseColors[1], code: 'CHEM 210', room: 'Science Bldg, Lab 3', credits: '3'),
      Course(id: uid(), name: 'Computer Science', teacher: 'Prof. Kim', color: courseColors[4], code: 'CS 150', room: 'Room 204', credits: '4'),
      Course(id: uid(), name: 'English Literature', teacher: 'Ms. Laurent', color: courseColors[3], code: 'ENG 105', room: 'Room 12', credits: '3'),
    ];
    cs[0].grades.addAll({'exam1': 5, 'exam2': 5.5, 'hw1': 1, 'hw2': 1, 'hw3': 1, 'hw4': 0.5, 'mid': 8});
    cs[1].grades.addAll({'exam1': 6, 'exam2': 4.5, 'hw1': 1, 'hw2': 1, 'mid': 9, 'report': 2.5});
    cs[2].grades.addAll({'exam1': 5.5, 'hw1': 1, 'hw2': 1, 'hw3': 1});
    final calc = cs[0].id, chem = cs[1].id, cs1 = cs[2].id, eng = cs[3].id;
    data = AppData(courses: cs, sessionLen: 120);
    data.exams = [
      Exam(id: uid(), courseId: calc, title: 'Midterm Exam', date: addDays(4), time: '10:00', room: 'Hall B12', notes: 'Chapters 5-8: integration techniques & series'),
      Exam(id: uid(), courseId: chem, title: 'Lab Practical', date: addDays(11), time: '13:30', room: 'Lab 3', notes: 'Bring goggles + lab coat'),
      Exam(id: uid(), courseId: cs1, title: 'Final Exam', date: addDays(19), time: '09:00', room: 'Room 204', notes: 'Algorithms, data structures, Big-O'),
      Exam(id: uid(), courseId: eng, title: 'Poetry Quiz', date: addDays(-6), time: '11:00', room: 'Room 12'),
    ];
    Task t(String title, String c, int d, String p, [bool done = false]) =>
        Task(id: uid(), title: title, courseId: c, due: addDays(d), priority: p, done: done);
    data.tasks = [
      t('Finish linked-list assignment', cs1, 0, 'high'),
      t('Solve problem set 7', calc, 1, 'high'),
      t('Read chapter 12 - Alkenes', chem, 2, 'medium'),
      t('Review lecture notes for midterm', calc, 3, 'medium'),
      t('Write essay outline: Romantic poets', eng, 5, 'medium'),
      t('Submit quiz corrections', eng, -3, 'low', true),
    ];
    Lesson l(String c, String title, int d, String notes) => Lesson(id: uid(), courseId: c, title: title, date: addDays(d), notes: notes);
    data.lessons = [
      l(calc, 'Lecture 1 - Integration by Parts', -14, '∫u dv = uv − ∫v du\nPick u with LIATE: Log, Inverse trig, Algebraic, Trig, Exponential.'),
      l(calc, 'Lecture 2 - Trigonometric Integrals', -10, 'Odd power of sin → save one sin, convert the rest with sin² = 1 − cos².'),
      l(chem, 'Intro to Alkanes & Naming', -9, 'Find the longest carbon chain, number from the end nearest a substituent.'),
      l(cs1, 'Linked Lists', -5, 'Insert at head: O(1)\nSearch: O(n)\nRemember to update the tail pointer!'),
      l(eng, 'Wordsworth & Nature', -7, '"Poetry is the spontaneous overflow of powerful feelings."'),
    ];
    Future<void> demoFile(Lesson les, String name, String text) async {
      final ref = FileRef(id: uid(), name: name, type: 'text/plain', size: utf8.encode(text).length);
      await storedFile(ref).writeAsString(text);
      les.files.add(ref);
    }

    await demoFile(data.lessons[0], 'Lecture1-summary.txt', 'Integration by Parts - summary\n\n∫u dv = uv − ∫v du\nExample: ∫x·eˣ dx = x·eˣ − eˣ + C\n');
    await demoFile(data.lessons[3], 'linked_list.py', 'class Node:\n    def __init__(self, val):\n        self.val = val\n        self.next = None\n');
    data.sessions = defaultSessions();
  }
}
