import 'dart:io';

/// Keeps the last profile photo on this device when Core rejects the upload.
class LocalAvatarStore {
  const LocalAvatarStore();

  static const String urlPrefix = 'file://';

  static List<File> candidates() {
    final files = <File>[];
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      files.add(File('$home/Documents/twogo-avatars/current.jpg'));
    }
    files.add(File('${Directory.systemTemp.path}/twogo-avatars/current.jpg'));
    return files;
  }

  File _writableFile() {
    final file = candidates().first;
    file.parent.createSync(recursive: true);
    return file;
  }

  /// Writes [bytes] and returns a `file://` URL the avatar widgets can open.
  String save(List<int> bytes) {
    final file = _writableFile();
    file.writeAsBytesSync(bytes, flush: true);
    return '$urlPrefix${file.path}';
  }

  /// Local photo URL when the file is still on disk.
  String? readUrl() {
    for (final file in candidates()) {
      if (file.existsSync() && file.lengthSync() > 0) {
        return '$urlPrefix${file.path}';
      }
    }
    return null;
  }
}
