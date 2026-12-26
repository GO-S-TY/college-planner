import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'backend.dart';

Backend createBackend() => _WindowsBackend();

/// Data in %APPDATA%\College Planner\data.json, lesson files in the "files" folder next to it.
class _WindowsBackend extends Backend {
  static final _sep = Platform.pathSeparator;
  final dir = Directory('${Platform.environment['APPDATA'] ?? Directory.systemTemp.path}${_sep}College Planner');
  late final filesDir = Directory('${dir.path}${_sep}files');
  late final _db = File('${dir.path}${_sep}data.json');

  File _file(String key) => File('${filesDir.path}$_sep$key');

  @override
  Future<void> init() => filesDir.create(recursive: true);

  @override
  String get location => 'Your data is saved on this computer in: ${dir.path}';

  @override
  Future<String?> readData() async => await _db.exists() ? await _db.readAsString() : null;

  @override
  Future<void> writeData(String json) async {
    final tmp = File('${_db.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename(_db.path);
  }

  @override
  Future<void> setAsideData() => _db.copy('${_db.path}.broken-${DateTime.now().millisecondsSinceEpoch}');

  @override
  Future<Uint8List?> readFile(String key) async => await _file(key).exists() ? await _file(key).readAsBytes() : null;

  @override
  Future<void> writeFile(String key, Uint8List bytes) => _file(key).writeAsBytes(bytes);

  @override
  Future<void> deleteFile(String key) async {
    if (await _file(key).exists()) await _file(key).delete();
  }

  @override
  Future<void> clearFiles() async {
    if (await filesDir.exists()) await filesDir.delete(recursive: true);
    await filesDir.create(recursive: true);
  }

  /// Opens a file with its default Windows program.
  @override
  Future<bool> openFile(String key, String name, String type) async {
    if (!await _file(key).exists()) return false;
    await Process.run('explorer.exe', [_file(key).path]);
    return true;
  }

  /// Copies a file to Downloads and shows it in File Explorer.
  @override
  Future<bool> downloadFile(String key, String name, String type) async {
    if (!await _file(key).exists()) return false;
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final dl = Directory('${Platform.environment['USERPROFILE'] ?? dir.path}${_sep}Downloads');
    await dl.create(recursive: true);
    var target = File('${dl.path}$_sep$safe');
    var i = 1;
    while (await target.exists()) {
      final dot = safe.lastIndexOf('.');
      final base = dot > 0 ? safe.substring(0, dot) : safe;
      final ext = dot > 0 ? safe.substring(dot) : '';
      target = File('${dl.path}$_sep$base ($i)$ext');
      i++;
    }
    await _file(key).copy(target.path);
    await Process.run('explorer.exe', ['/select,', target.path]);
    return true;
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

  @override
  Future<List<PickedFile>> pickFiles({bool backup = false}) async {
    final title = backup ? 'Choose a backup file' : 'Attach files';
    final filter = backup ? 'Backup file (*.json)|*.json' : 'All files (*.*)|*.*';
    final out = await _ps(r'$d = New-Object System.Windows.Forms.OpenFileDialog; '
        '\$d.Title = "$title"; \$d.Filter = "$filter"; \$d.Multiselect = \$${backup ? 'false' : 'true'}; '
        r'if ($d.ShowDialog($owner) -eq "OK") { $d.FileNames -join "|" }');
    return [
      for (final p in out.split('|'))
        if (p.isNotEmpty && await File(p).exists()) PickedFile(p.split(RegExp(r'[\\/]')).last, await File(p).length(), File(p).readAsBytes),
    ];
  }

  @override
  Future<bool> saveBackup(String name, String json) async {
    final path = await _ps(r'$d = New-Object System.Windows.Forms.SaveFileDialog; '
        '\$d.FileName = "$name"; \$d.Filter = "Backup file (*.json)|*.json"; '
        r'if ($d.ShowDialog($owner) -eq "OK") { $d.FileName }');
    if (path.isEmpty) return false;
    await File(path).writeAsString(json);
    return true;
  }
}
