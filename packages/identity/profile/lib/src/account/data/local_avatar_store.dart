import 'dart:io';

/// Keeps the last profile photo on this device when Core rejects the upload.
class LocalAvatarStore {
  const LocalAvatarStore();

  static const String urlPrefix = 'file://';

  File get _file {
    final home = Platform.environment['HOME'];
    final root = (home != null && home.isNotEmpty)
        ? '$home/Documents'
        : Directory.systemTemp.path;
    final dir = Directory('$root/twogo-avatars');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return File('${dir.path}/current.jpg');
  }

  /// Writes [bytes] and returns a `file://` URL the avatar widgets can open.
  String save(List<int> bytes) {
    final file = _file;
    file.writeAsBytesSync(bytes, flush: true);
    return '$urlPrefix${file.path}';
  }

  /// Local photo URL when the file is still on disk.
  String? readUrl() {
    final file = _file;
    if (!file.existsSync() || file.lengthSync() == 0) return null;
    return '$urlPrefix${file.path}';
  }
}
