import 'package:flutter/foundation.dart';

// Windows saves to files on disk, the website saves inside the browser.
export 'backend_io.dart' if (dart.library.js_interop) 'backend_web.dart';

/// A file chosen by the user, not stored yet.
class PickedFile {
  final String name;
  final int size;
  final Future<Uint8List> Function() read;
  const PickedFile(this.name, this.size, this.read);
}

/// In order: from [available] on, there is a new version.
enum UpdateStep { idle, checking, latest, available, downloading, ready, installing }

class UpdateState {
  final UpdateStep step;
  final String current, next;
  final int percent;

  /// The last check or download did not work.
  final bool failed;
  const UpdateState(this.step, {this.current = '', this.next = '', this.percent = 0, this.failed = false});
}

/// Finds and installs new versions of the app.
abstract class Updater {
  ValueListenable<UpdateState> get state;
  void check();
  void download();

  /// Restarts the app in the new version.
  void install();
}

/// Everything the app needs from the machine it runs on.
abstract class Backend {
  Future<void> init();

  /// Where the data lives, in words for the Settings page.
  String get location;

  /// Only the installed Electron app can update itself.
  Updater? get updater => null;

  /// Called when another window changed the saved data (website only).
  void Function()? onExternalChange;

  /* the main data, as JSON text */
  Future<String?> readData();
  Future<void> writeData(String json);

  /// Keeps an unreadable copy aside instead of losing it.
  Future<void> setAsideData();

  /* lesson files, by key */
  Future<Uint8List?> readFile(String key);
  Future<void> writeFile(String key, Uint8List bytes);
  Future<void> deleteFile(String key);
  Future<void> clearFiles();

  /// Shows a stored file. False if it is missing.
  Future<bool> openFile(String key, String name, String type);

  /// Saves a copy to Downloads. False if it is missing.
  Future<bool> downloadFile(String key, String name, String type);

  /* dialogs */
  Future<List<PickedFile>> pickFiles({bool backup = false});

  /// Lets the user save a backup. False if they cancelled.
  Future<bool> saveBackup(String name, String json);
}
