import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'backend.dart';

Backend createBackend() => _BrowserBackend();

const _key = 'college-planner';

/// Provided by desktop/preload.js; missing on the website.
@JS('plannerUpdates')
external _UpdateBridge? get _updateBridge;

extension type _UpdateBridge(JSObject _) implements JSObject {
  external void listen(JSFunction onState);
  external void act(String action);
}

class _ElectronUpdater implements Updater {
  final _UpdateBridge _bridge;
  @override
  final ValueNotifier<UpdateState> state = ValueNotifier(const UpdateState(UpdateStep.idle));

  _ElectronUpdater(this._bridge) {
    _bridge.listen(((JSString json) {
      final m = jsonDecode(json.toDart) as Map;
      state.value = UpdateState(
        UpdateStep.values.asNameMap()[m['step']] ?? UpdateStep.idle,
        current: '${m['current']}',
        next: '${m['next']}',
        percent: (m['percent'] as num).toInt(),
        failed: m['failed'] == true,
      );
    }).toJS);
  }
  @override
  void check() => _bridge.act('check');
  @override
  void download() => _bridge.act('download');
  @override
  void install() => _bridge.act('install');
}

/// Everything stays in this browser: the data in localStorage, lesson files in
/// IndexedDB. Nothing is sent to a server.
class _BrowserBackend extends Backend {
  web.IDBDatabase? _db;
  bool _warned = false;

  @override
  final Updater? updater = switch (_updateBridge) { final b? => _ElectronUpdater(b), _ => null };

  @override
  Future<void> init() async {
    // keep two open tabs in step
    web.window.addEventListener(
      'storage',
      ((web.StorageEvent e) {
        if (e.key == _key && e.newValue != null) onExternalChange?.call();
      }).toJS,
    );
    try {
      final open = web.window.indexedDB.open(_key, 1);
      open.onupgradeneeded = ((web.Event _) {
        (open.result as web.IDBDatabase).createObjectStore('files');
      }).toJS;
      _db = await _wait(open) as web.IDBDatabase;
    } catch (_) {
      // private windows can block IndexedDB; the planner still works without files
    }
  }

  @override
  String get location => web.window.navigator.userAgent.contains('Electron/')
      ? 'Your data is saved only in this app, on this computer. Download a backup now and then.'
      : 'Your data is saved only in this browser, on this device. Clearing the browser data deletes it, so download a backup now and then.';

  static Future<JSAny?> _wait(web.IDBRequest r) {
    final c = Completer<JSAny?>();
    r.onsuccess = ((web.Event _) => c.complete(r.result)).toJS;
    r.onerror = ((web.Event _) => c.completeError(StateError(r.error?.message ?? 'Browser storage failed'))).toJS;
    return c.future;
  }

  web.IDBObjectStore _files([bool write = false]) {
    final db = _db;
    if (db == null) throw StateError('This browser is blocking file storage');
    return db.transaction('files'.toJS, write ? 'readwrite' : 'readonly').objectStore('files');
  }

  @override
  Future<String?> readData() async {
    try {
      return web.window.localStorage.getItem(_key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeData(String json) async {
    try {
      web.window.localStorage.setItem(_key, json);
    } catch (_) {
      if (_warned) return;
      _warned = true;
      web.window.alert('This browser is blocking storage or is full, so your changes will not be saved. Download a backup from Settings before you close the page.');
    }
  }

  @override
  Future<void> setAsideData() async {
    final s = await readData();
    if (s != null) web.window.localStorage.setItem('$_key.broken', s);
  }

  @override
  Future<Uint8List?> readFile(String key) async {
    if (_db == null) return null;
    final v = await _wait(_files().get(key.toJS));
    return v == null ? null : (v as JSUint8Array).toDart;
  }

  @override
  Future<void> writeFile(String key, Uint8List bytes) async {
    // ask once, so the browser does not clean the files up on its own
    web.window.navigator.storage.persist().toDart.ignore();
    await _wait(_files(true).put(bytes.toJS, key.toJS));
  }

  @override
  Future<void> deleteFile(String key) async {
    if (_db != null) await _wait(_files(true).delete(key.toJS));
  }

  @override
  Future<void> clearFiles() async {
    if (_db != null) await _wait(_files(true).clear());
  }

  void _save(Uint8List bytes, String name, String type) {
    final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type)));
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body!.append(a);
    a.click();
    a.remove();
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  }

  /// Images, PDFs and text open in a new tab; anything else is downloaded, so
  /// an attached web page can never run inside this site.
  @override
  Future<bool> openFile(String key, String name, String type) async {
    if (type.isEmpty) return downloadFile(key, name, type);
    // open the tab before reading, or the browser treats it as a pop-up
    final tab = web.window.open('', '_blank');
    final bytes = await readFile(key);
    if (bytes == null || tab == null) {
      tab?.close();
      if (bytes != null) _save(bytes, name, type);
      return bytes != null;
    }
    final t = type == 'text/plain' ? 'text/plain;charset=utf-8' : type;
    final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: t)));
    tab.location.href = url;
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return true;
  }

  @override
  Future<bool> downloadFile(String key, String name, String type) async {
    final bytes = await readFile(key);
    if (bytes == null) return false;
    _save(bytes, name, 'application/octet-stream');
    return true;
  }

  @override
  Future<List<PickedFile>> pickFiles({bool backup = false}) {
    final done = Completer<List<PickedFile>>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..multiple = !backup
      ..accept = backup ? '.json,application/json' : '';
    input.style.display = 'none';
    web.document.body!.append(input);
    void finish() {
      if (done.isCompleted) return;
      final l = input.files;
      done.complete([
        for (var i = 0; i < (l?.length ?? 0); i++) _picked(l!.item(i)!),
      ]);
      input.remove();
    }

    input.addEventListener('change', ((web.Event _) => finish()).toJS);
    input.addEventListener('cancel', ((web.Event _) => finish()).toJS);
    input.click();
    return done.future;
  }

  PickedFile _picked(web.File f) => PickedFile(f.name, f.size, () async => (await f.arrayBuffer().toDart).toDart.asUint8List());

  @override
  Future<bool> saveBackup(String name, String json) async {
    _save(utf8.encode(json), name, 'application/json');
    return true;
  }
}
