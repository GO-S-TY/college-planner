import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dates.dart';
import 'forms.dart';
import 'icons.dart';
import 'pages.dart';
import 'store.dart';
import 'ui.dart';
import 'updates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // the app shows no photos, so keep the image cache tiny
  PaintingBinding.instance.imageCache
    ..maximumSize = 50
    ..maximumSizeBytes = 8 << 20;
  final store = Store();
  await store.init();
  C.apply(paletteById(store.theme));
  currentFont = usableFont(store.font);
  runApp(CollegePlannerApp(store: store));
}

class CollegePlannerApp extends StatefulWidget {
  final Store store;
  const CollegePlannerApp({super.key, required this.store});
  @override
  State<CollegePlannerApp> createState() => _CollegePlannerAppState();
}

class _CollegePlannerAppState extends State<CollegePlannerApp> {
  Store get store => widget.store;
  late String _theme = store.theme;
  late String _font = store.font;

  // Only the theme/font live up here, so the whole MaterialApp is rebuilt only
  // when they change, not on every edit.
  void _onStore() {
    if (store.theme == _theme && store.font == _font) return;
    _theme = store.theme;
    _font = store.font;
    C.apply(paletteById(_theme));
    currentFont = usableFont(_font);
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    store.addListener(_onStore);
  }

  @override
  void dispose() {
    store.removeListener(_onStore);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'College Planner',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: Shell(store: store),
      );
}

/// One entry in the back/forward history.
class Nav {
  final String view, gradeSel, lessonCourse, taskCourse, day;
  const Nav(this.view, {this.gradeSel = '', this.lessonCourse = '', this.taskCourse = '', this.day = ''});
  bool same(Nav o) => o.view == view && o.gradeSel == gradeSel && o.lessonCourse == lessonCourse && o.taskCourse == taskCourse && o.day == day;
}

const _views = <(String, String, String)>[
  ('dashboard', 'home', 'Home'),
  ('schedule', 'clock', 'Schedule'),
  ('tasks', 'todo', 'To-Do'),
  ('exams', 'exam', 'Exams'),
  ('grades', 'grade', 'Grades'),
  ('average', 'star', 'Average'),
  ('lessons', 'book', 'Lessons'),
  ('calendar', 'calendar', 'Calendar'),
  ('courses', 'cap', 'Subjects'),
  ('guide', 'flag', 'Guide'),
];

const _meta = <String, (String, String, String)>{
  'dashboard': ('', '', 'task'),
  'schedule': ('Weekly Schedule', 'Your classes from Sunday to Thursday', 'class'),
  'tasks': ('To-Do List', 'Homework, readings and everything in between', 'task'),
  'exams': ('Exams', 'Every exam date in one place', 'exam'),
  'grades': ('Grades', 'Your marks so far, and the lowest final mark for your grade', 'course'),
  'lessons': ('Lessons & Files', 'Your notes and lecture files, by subject', 'lesson'),
  'calendar': ('Calendar', 'Exams and deadlines by month', 'exam'),
  'day': ('', '', 'task'), // one calendar day; title comes from the date
  'courses': ('Subjects', 'Create your subjects and keep all their details here', 'course'),
  'average': ('Cumulative Average', 'Your average for every stage, from your grades', ''),
  'guide': ('Bologna Guide', 'The study rules for Iraqi universities, in English', ''),
  'settings': ('Settings', 'Theme, backups and your data', ''),
};

class Shell extends StatefulWidget {
  final Store store;
  const Shell({super.key, required this.store});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> with WidgetsBindingObserver {
  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The browser's back button goes back one page inside the planner.
  @override
  Future<bool> didPopRoute() async {
    if (!canBack) return false;
    back();
    return true;
  }

  // page history, like a browser
  final List<Nav> _hist = [const Nav('dashboard')];
  int _idx = 0;
  Nav get nav => _hist[_idx];
  bool get canBack => _idx > 0;

  // in-page choices (not part of history)
  String taskFilter = 'active', examTab = 'upcoming';
  DateTime calMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String calSel = '';
  bool wide = true;
  bool phone = false;

  void navigate(Nav n) {
    if (n.same(nav)) return;
    setState(() {
      _hist.removeRange(_idx + 1, _hist.length);
      _hist.add(n);
      _idx = _hist.length - 1;
    });
  }

  void go(String view, {String? lessonCourse, String? taskCourse}) => navigate(Nav(
        view,
        lessonCourse: lessonCourse ?? nav.lessonCourse,
        taskCourse: taskCourse ?? nav.taskCourse,
      ));

  void openGrade(String id) => navigate(Nav('grades', gradeSel: id, lessonCourse: nav.lessonCourse, taskCourse: nav.taskCourse));

  /// Opens the full page for one calendar day ("yyyy-mm-dd").
  void openDay(String d) {
    calSel = d;
    final dt = parseDs(d);
    if (dt != null) calMonth = DateTime(dt.year, dt.month);
    navigate(Nav('day', day: d, lessonCourse: nav.lessonCourse, taskCourse: nav.taskCourse));
  }

  void setFilter({String? lessonCourse, String? taskCourse}) => setState(() {
        // filters replace the current entry instead of adding history
        _hist[_idx] = Nav(nav.view, gradeSel: nav.gradeSel, day: nav.day, lessonCourse: lessonCourse ?? nav.lessonCourse, taskCourse: taskCourse ?? nav.taskCourse);
      });

  /// Public wrapper so page builders can trigger a rebuild.
  void update(VoidCallback fn) => setState(fn);

  /* ---------- courses ---------- */
  void _freshHistory() {
    _hist
      ..clear()
      ..add(const Nav('dashboard'));
    _idx = 0;
    calSel = '';
    taskFilter = 'active';
    examTab = 'upcoming';
  }

  /// Opens another course: every page now shows that course's data.
  Future<void> openTerm(String id) async {
    if (id == store.active) return;
    await store.switchTerm(id);
    if (!mounted) return;
    setState(_freshHistory);
    toast(context, 'Opened ${store.term.name}');
  }

  Future<void> newCourse() async {
    final n = await askName(context, 'New course', 'Course ${store.terms.length + 1}', ok: 'Create');
    if (n == null || !mounted) return;
    await store.addTerm(n);
    if (!mounted) return;
    setState(_freshHistory);
    toast(context, '${store.term.name} created');
  }

  Future<void> renameCourse(String id) async {
    final t = store.terms.firstWhere((t) => t.id == id);
    final n = await askName(context, 'Rename course', t.name);
    if (n == null || n.isEmpty) return;
    await store.renameTerm(id, n);
  }

  Future<void> deleteCourse(String id) async {
    final t = store.terms.firstWhere((t) => t.id == id);
    if (!await confirmDialog(context, 'Delete "${t.name}" and everything in it?\n(Subjects, schedule, tasks, exams, grades, lessons and files.)')) return;
    final wasOpen = id == store.active;
    await store.deleteTerm(id);
    if (!mounted) return;
    if (wasOpen) setState(_freshHistory);
    toast(context, 'Course deleted');
  }

  Widget _courseSwitcher({VoidCallback? before}) => PopupMenuButton<String>(
        tooltip: 'Switch course',
        color: C.soft2,
        offset: const Offset(0, 62),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (v) {
          before?.call();
          if (v == '__new') {
            newCourse();
          } else if (v == '__manage') {
            navigate(const Nav('settings'));
          } else {
            openTerm(v);
          }
        },
        itemBuilder: (_) => [
          for (final t in store.terms)
            PopupMenuItem(
              value: t.id,
              child: Row(children: [
                SketchIcon(t.id == store.active ? 'check' : 'book', size: 18, color: t.id == store.active ? C.orange : C.muted),
                const SizedBox(width: 10),
                Flexible(child: Text(t.name, overflow: TextOverflow.ellipsis, style: ts(14, w: t.id == store.active ? w8 : w7))),
              ]),
            ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: '__new',
            child: Row(children: [SketchIcon('plus', size: 18, color: C.orangeD), const SizedBox(width: 10), Text('New course', style: ts(14, w: w8, c: C.orangeD))]),
          ),
          PopupMenuItem(
            value: '__manage',
            child: Row(children: [SketchIcon('gear', size: 18, color: C.muted), const SizedBox(width: 10), Text('Manage courses', style: ts(14, w: w7, c: C.muted))]),
          ),
        ],
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
          decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('COURSE', style: ts(10.5, w: w8, c: C.muted, ls: .6)),
                Text(store.term.name, overflow: TextOverflow.ellipsis, style: ts(14.5, w: w8, c: C.redD)),
              ]),
            ),
            Transform.rotate(angle: 1.5708, child: SketchIcon('chevR', size: 16, color: C.muted)),
          ]),
        ),
      );

  /* ---------- Settings actions ---------- */
  Future<void> downloadBackup() async {
    if (await store.exportBackup() && mounted) toast(context, 'Backup saved');
  }

  Future<void> restoreBackup() async {
    final f = await store.backend.pickFiles(backup: true);
    if (f.isEmpty || !mounted) return;
    if (!await confirmDialog(context, 'Replace everything with this backup?', ok: 'Restore')) return;
    final err = await store.importBackup(f.first);
    if (mounted) toast(context, err ?? 'Backup restored');
  }

  Future<void> clearEverything() async {
    if (!await confirmDialog(context, 'Delete ALL subjects, tasks, exams, lessons, grades and files?\n(Download a backup first if you need it.)')) return;
    await store.clearAll();
    if (mounted) toast(context, 'Fresh start');
  }

  void back() {
    if (_idx > 0) setState(() => _idx--);
  }

  void forward() {
    if (_idx < _hist.length - 1) setState(() => _idx++);
  }

  void add() {
    final type = _meta[nav.view]!.$3;
    if (type.isEmpty) return;
    openForm(
      context,
      store,
      type,
      preset: nav.view == 'day'
          ? {'due': nav.day, 'date': nav.day}
          : (nav.view == 'calendar' && calSel.isNotEmpty ? {'date': calSel} : const {}),
      defaultCourse: nav.view == 'lessons' ? nav.lessonCourse : (nav.view == 'tasks' ? nav.taskCourse : ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // mouse side buttons: back / forward, like in a browser
      onPointerDown: (e) {
        // on the website the browser reports these as back/forward itself (see didPopRoute)
        if (kIsWeb || e.kind != PointerDeviceKind.mouse) return;
        if (e.buttons & kBackMouseButton != 0) back();
        if (e.buttons & kForwardMouseButton != 0) forward();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): back,
          const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): forward,
          const SingleActivator(LogicalKeyboardKey.browserBack): back,
          const SingleActivator(LogicalKeyboardKey.browserForward): forward,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: ListenableBuilder(
              listenable: store,
              builder: (context, _) => LayoutBuilder(builder: (context, box) {
                final desktop = box.maxWidth >= 820;
                phone = box.maxWidth < 600;
                wide = (desktop ? box.maxWidth - 250 : box.maxWidth) >= 760;
                final main = _main(desktop);
                return desktop
                    ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_sidebar(), Expanded(child: main)])
                    : Column(children: [Expanded(child: main), _bottomNav()]);
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _main(bool desktop) {
    final pad = desktop ? const EdgeInsets.fromLTRB(48, 40, 48, 60) : const EdgeInsets.fromLTRB(16, 24, 16, 30);
    return SingleChildScrollView(
      key: ValueKey(_idx * 1000 + _hist.length),
      padding: pad,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!desktop) UpdateButton(store.backend.updater, padding: const EdgeInsets.only(bottom: 18)),
            _header(),
            const SizedBox(height: 32),
            buildPage(this),
          ]),
        ),
      ),
    );
  }

  Widget _header() {
    var m = _meta[nav.view]!;
    final h = DateTime.now().hour;
    final isHome = nav.view == 'dashboard';
    if (nav.view == 'day') {
      final n = daysUntil(nav.day);
      final dt = parseDs(nav.day);
      final off = dt != null && isWeekend(dt);
      m = (fmtLong(nav.day), '${n.abs() <= 1 ? rel(n) : (n > 0 ? 'In $n days' : '${-n} days ago')}${off ? ' · Weekend' : ''}', m.$3);
    }
    final greet = h < 12 ? 'Good morning' : (h < 18 ? 'Good afternoon' : 'Good evening');
    final now = DateTime.now();
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final addLabel = {'task': 'New task', 'exam': 'New exam', 'lesson': 'New lesson', 'course': 'New subject', 'class': 'New class'}[m.$3];
    final backBtn = Tooltip(
        message: 'Back (your mouse back button works too)',
        waitDuration: const Duration(milliseconds: 600),
        child: Opacity(
          opacity: canBack ? 1 : .35,
          child: Hoverable(
            onTap: canBack ? back : null,
            builder: (hv) => AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
              decoration: BoxDecoration(
                color: hv && canBack ? C.soft2 : C.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: hv && canBack ? C.peach : C.line),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SketchIcon('chevL', size: 20, color: hv && canBack ? C.redD : C.text),
                const SizedBox(width: 4),
                Text('Back', style: ts(14.5, w: w8, c: hv && canBack ? C.redD : C.text)),
              ]),
            ),
          ),
        ),
      );
    final title = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(isHome ? greet : m.$1, style: ts(wide ? 30 : 24, w: w8, ls: -.3))),
            if (isHome) ...[const SizedBox(width: 10), SketchIcon(h < 18 ? 'sun' : 'moon', size: 28, color: C.orange)],
          ]),
          const SizedBox(height: 6),
          Text(isHome ? '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}  ·  ${store.term.name}' : m.$2, style: ts(15, c: C.muted)),
        ]);
    if (phone) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (canBack || addLabel != null) ...[
          Row(children: [
            if (canBack) backBtn,
            const Spacer(),
            if (addLabel != null) GradButton(addLabel, icon: 'plus', onTap: add),
          ]),
          const SizedBox(height: 18),
        ],
        title,
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      backBtn,
      const SizedBox(width: 16),
      Expanded(child: title),
      const SizedBox(width: 12),
      if (addLabel != null) GradButton(addLabel, icon: 'plus', onTap: add),
    ]);
  }

  Widget _navItem(String view, String icon, String label, {bool compact = false, VoidCallback? before}) {
    final on = nav.view == view || (nav.view == 'day' && view == 'calendar');
    return Hoverable(
      onTap: () {
        before?.call();
        go(view);
      },
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: compact ? const EdgeInsets.symmetric(vertical: 7, horizontal: 4) : const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(color: on ? C.redL : (h ? C.soft : Colors.transparent), borderRadius: BorderRadius.circular(compact ? 12 : 16)),
        child: compact
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                SketchIcon(icon, size: 20, color: on ? C.redD : C.muted),
                const SizedBox(height: 3),
                Text(label, style: ts(10.5, w: w7, c: on ? C.redD : C.muted)),
              ])
            : Row(children: [
                SketchIcon(icon, size: 22, color: on ? C.redD : (h ? C.text : C.muted)),
                const SizedBox(width: 14),
                Text(label, style: ts(15.5, w: w7, c: on ? C.redD : (h ? C.text : C.muted))),
              ]),
      ),
    );
  }

  Widget _sidebar() => Container(
        width: 268,
        padding: const EdgeInsets.fromLTRB(18, 30, 18, 24),
        decoration: BoxDecoration(color: C.surface, border: Border(right: BorderSide(color: C.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(gradient: C.hero, borderRadius: BorderRadius.circular(16)),
                alignment: Alignment.center,
                child: SketchIcon('cap', size: 26, color: C.red),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('College Planner', style: ts(15, w: w8)),
                Text('Your study home', style: ts(12.5, c: C.muted)),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          _courseSwitcher(),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (v, i, l) in _views) Padding(padding: const EdgeInsets.only(bottom: 6), child: _navItem(v, i, l)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          UpdateButton(store.backend.updater, padding: const EdgeInsets.only(bottom: 10)),
          _navItem('settings', 'gear', 'Settings'),
        ]),
      );

  /// Phones show the main pages; the rest and the course switcher are under "More".
  static const _phoneViews = ['dashboard', 'schedule', 'tasks', 'exams', 'grades'];

  Widget _bottomNav() {
    final more = !_phoneViews.contains(nav.view);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.line))),
      child: Row(children: [
        for (final (v, i, l) in _views)
          if (_phoneViews.contains(v)) Expanded(child: _navItem(v, i, l, compact: true)),
        Expanded(
          child: Hoverable(
            onTap: _openMore,
            builder: (_) => Container(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              decoration: BoxDecoration(color: more ? C.redL : Colors.transparent, borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.more_horiz, size: 20, color: more ? C.redD : C.muted),
                const SizedBox(height: 3),
                Text('More', style: ts(10.5, w: w7, c: more ? C.redD : C.muted)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  void _openMore() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: C.surface,
        isScrollControlled: true,
        builder: (sheet) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _courseSwitcher(before: () => Navigator.pop(sheet)),
            const SizedBox(height: 12),
            for (final (v, i, l) in [..._views, ('settings', 'gear', 'Settings')])
              if (!_phoneViews.contains(v)) _navItem(v, i, l, before: () => Navigator.pop(sheet)),
          ]),
        ),
      );
}
