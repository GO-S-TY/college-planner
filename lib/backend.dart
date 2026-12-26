import 'dart:typed_data';

// Windows saves to files on disk, the website saves inside the browser.
export 'backend_io.dart' if (dart.library.js_interop) 'backend_web.dart';

/// A file chosen by the user, not stored yet.
class PickedFile {
  final String name;
  final int size;
  final Future<Uint8List> Function() read;
  const PickedFile(this.name, this.size, this.read);
}

/// Everything the app needs from the machine it runs on.
abstract class Backend {
  Future<void> init();

  /// Where the data lives, in words for the Settings page.
  String get location;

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
