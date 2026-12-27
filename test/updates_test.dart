import 'dart:io';

import 'package:college_planner/backend.dart';
import 'package:college_planner/main.dart';
import 'package:college_planner/store.dart';
import 'package:college_planner/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUpdater implements Updater {
  @override
  final ValueNotifier<UpdateState> state = ValueNotifier(const UpdateState(UpdateStep.idle, current: '1.2.0'));
  final calls = <String>[];
  @override
  void check() => calls.add('check');
  @override
  void download() => calls.add('download');
  @override
  void install() => calls.add('install');
}

class _FakeBackend extends Backend {
  @override
  final Updater? updater;
  _FakeBackend(this.updater);
  @override
  Future<void> init() async {}
  @override
  String get location => '';
  @override
  Future<String?> readData() async => null;
  @override
  Future<void> writeData(String j) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _TestStore extends Store {
  final Backend _b;
  _TestStore(this._b);
  @override
  Backend get backend => _b;
}

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/PixelifySans.ttf').readAsBytesSync();
    await (FontLoader('Pixelify Sans')..addFont(Future.value(ByteData.sublistView(font)))).load();
  });
  for (final size in [const Size(1280, 800), const Size(380, 740)]) {
    testWidgets('the update button follows the update at ${size.width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final u = _FakeUpdater();
      final s = _TestStore(_FakeBackend(u));
      await s.init();
      await t.pumpWidget(CollegePlannerApp(store: s));
      await t.pumpAndSettle();
      final button = find.byWidgetPredicate((w) => w is GradButton && w.icon == 'download');
      expect(button, findsNothing); // nothing to update

      Future<void> show(UpdateState x) async {
        u.state.value = x;
        await t.pumpAndSettle();
      }

      await show(const UpdateState(UpdateStep.available, current: '1.2.0', next: '1.3.0'));
      expect(find.text('Update to 1.3.0'), findsOneWidget);
      await t.tap(button);
      await show(const UpdateState(UpdateStep.downloading, current: '1.2.0', next: '1.3.0', percent: 45));
      expect(find.text('Downloading 45%'), findsOneWidget);
      await t.tap(button); // does nothing now
      await show(const UpdateState(UpdateStep.ready, current: '1.2.0', next: '1.3.0'));
      await t.tap(button);
      expect(u.calls, ['download', 'install']);

      await show(const UpdateState(UpdateStep.latest, current: '1.2.0'));
      expect(button, findsNothing);
      t.state<ShellState>(find.byType(Shell)).go('settings');
      await t.pumpAndSettle();
      expect(find.text('Version 1.2.0'), findsOneWidget);
      expect(find.text('You have the latest version.'), findsOneWidget);
      await t.tap(find.text('Check for updates'));
      expect(u.calls.last, 'check');
      await show(const UpdateState(UpdateStep.idle, current: '1.2.0', failed: true));
      expect(find.textContaining('Could not check'), findsOneWidget);
    });
  }

  testWidgets('no update button where the app cannot update itself', (t) async {
    final s = _TestStore(_FakeBackend(null));
    await s.init();
    await t.pumpWidget(CollegePlannerApp(store: s));
    t.state<ShellState>(find.byType(Shell)).go('settings');
    await t.pumpAndSettle();
    expect(find.text('Check for updates'), findsNothing);
  });
}
