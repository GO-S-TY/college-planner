import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'backend.dart';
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

/// Holds all app data. [backend] decides where it is saved.
class Store extends ChangeNotifier {
  /* ---------- courses (terms) ----------
     Each course has its own subjects, schedule, tasks, exams, lessons and
     grades. The theme and the cumulative average are shared by all. */
  List<Term> terms = [];
  String active = '';
  String theme = '';
  // the pixel digits are easy to misread, so new website visitors get a clear font
  String font = kIsWeb ? 'Gelasio' : 'Pixelify Sans';
  List<GpaCourse> gpa = [];

  /// The marks a new subject starts with. The user sets them up.
  GradeScheme scheme = emptyScheme;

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

  final Backend backend = createBackend();

  Future<void> init() async {
    await backend.init();
    backend.onExternalChange = _reload;
    final saved = await backend.readData();
    if (saved != null) {
      try {
        final m = jsonDecode(saved) as Map;
        _loadRoot(m);
        if (_untouchedSamples(m)) await _startEmpty();
      } catch (_) {
        await backend.setAsideData();
        terms = [newTerm('Course 1')];
      }
    } else {
      terms = [newTerm('Course 1')];
    }
    active = term.id;
    _fixAll();
    await save();
  }

  /// Version 1.0 started with sample subjects. True if they are still exactly as they came.
  static bool _untouchedSamples(Map m) {
    final t = m['terms'], g = m['gpa'];
    if (m.containsKey('marks') || t is! List || t.length != 1 || (g is List && g.isNotEmpty)) return false;
    Object? plain(Object? v) => switch (v) {
          Map() => {for (final e in v.entries) if (!const {'id', 'courseId', 'due', 'date'}.contains(e.key)) e.key: plain(e.value)},
          List() => [for (final x in v) plain(x)],
          num() => fmtN(v),
          _ => v,
        };
    var h = 7;
    for (final u in jsonEncode(plain(t.first)).codeUnits) {
      h = (h * 31 + u) % 1000000007;
    }
    return h == 214817474;
  }

  /// Another tab saved something: show it here too, without saving again.
  Future<void> _reload() async {
    final saved = await backend.readData();
    if (saved == null) return;
    try {
      _loadRoot(jsonDecode(saved) as Map);
      notifyListeners();
    } catch (_) {}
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
    // older files have no marks system: keep the 50 + 50 their subjects already use
    final used = terms.any((t) => t.data.courses.isNotEmpty);
    scheme = m['marks'] is Map ? GradeScheme.fromJson(m['marks'] as Map) : (used ? standardScheme : emptyScheme);
    if (!terms.any((t) => t.id == active)) active = terms.first.id;
  }

  Map<String, dynamic> _rootJson() => {
        'format': 2,
        'theme': theme,
        'font': font,
        'active': active,
        'marks': scheme.toJson(),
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
        await _deleteStored(f);
      }
    }
    terms.remove(t);
    if (active == id) active = terms.first.id;
    await changed();
  }

  Future<void> save() => backend.writeData(const JsonEncoder.withIndent(' ').convert(_rootJson()));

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
  String _keyOf(FileRef f) => '${f.id}_${_safe(f.name)}';

  Future<void> _deleteStored(FileRef f) async {
    try {
      await backend.deleteFile(_keyOf(f));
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

  /// Returns how many files were stored.
  Future<int> addFiles(Lesson lesson, List<PickedFile> picked) async {
    var n = 0;
    for (final p in picked) {
      final ref = FileRef(id: uid(), name: p.name, type: guessType(p.name), size: p.size);
      try {
        await backend.writeFile(_keyOf(ref), await p.read());
      } catch (_) {
        continue; // unreadable file, or no space left
      }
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

  // the type comes from the name, not from the saved data, so a backup can't fake it
  Future<bool> openFile(FileRef f) => backend.openFile(_keyOf(f), f.name, guessType(f.name));
  Future<bool> downloadFile(FileRef f) => backend.downloadFile(_keyOf(f), f.name, guessType(f.name));

  /* ---------- backup (works in both the Windows app and the website) ---------- */
  Future<bool> exportBackup() async {
    final files = <String, dynamic>{};
    for (final l in [for (final t in terms) ...t.data.lessons]) {
      for (final f in l.files) {
        final bytes = await backend.readFile(_keyOf(f));
        if (bytes == null) continue;
        files[f.id] = {...f.toJson(), 'data': 'data:${f.type.isEmpty ? 'application/octet-stream' : f.type};base64,${base64Encode(bytes)}'};
      }
    }
    return backend.saveBackup('college-planner-backup-${todayStr()}.json', jsonEncode({'version': 2, 'state': _rootJson(), 'files': files}));
  }

  /// Returns null on success, or an error message.
  Future<String?> importBackup(PickedFile file) async {
    try {
      final m = jsonDecode(utf8.decode(await file.read())) as Map;
      // old backups hold one data set, new ones hold every course
      _loadRoot(m['state'] as Map, keepTheme: true);
      await backend.clearFiles();
      final files = (m['files'] is Map) ? m['files'] as Map : const {};
      final refs = {for (final t in terms) for (final l in t.data.lessons) for (final f in l.files) f.id: f};
      for (final e in files.entries) {
        final ref = refs[e.key.toString()];
        final dataUrl = (e.value is Map) ? (e.value as Map)['data']?.toString() ?? '' : '';
        final comma = dataUrl.indexOf(',');
        if (ref == null || comma < 0) continue;
        await backend.writeFile(_keyOf(ref), base64Decode(dataUrl.substring(comma + 1)));
      }
      _fixAll();
      await changed();
      return null;
    } catch (e) {
      return 'That file is not a valid backup.';
    }
  }

  Future<void> clearAll() async {
    await _startEmpty();
    await changed();
  }

  /// Removes every course, the average and the marks system. The theme stays.
  Future<void> _startEmpty() async {
    terms = [newTerm('Course 1')];
    active = terms.first.id;
    gpa = [];
    scheme = emptyScheme;
    await backend.clearFiles();
  }
}
