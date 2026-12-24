import 'dart:io';

/// Keeps the last profile photo on this device when Core rejects the upload.
///
/// Files are scoped to the account that saved them so a later login on the
/// same device does not inherit another person's photo.
class LocalAvatarStore {
  const LocalAvatarStore();

  static const String urlPrefix = 'file://';

  static List<Directory> directories() {
    final dirs = <Directory>[];
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      dirs.add(Directory('$home/Documents/twogo-avatars'));
    }
    dirs.add(Directory('${Directory.systemTemp.path}/twogo-avatars'));
    return dirs;
  }

  /// Test helper: every avatar file this store may have written.
  static List<File> candidates() {
    final files = <File>[];
    for (final dir in directories()) {
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync()) {
        if (entity is File) files.add(entity);
      }
    }
    // Also the unscoped file written by the previous fallback.
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      files.add(File('$home/Documents/twogo-avatars/current.jpg'));
    }
    files.add(File('${Directory.systemTemp.path}/twogo-avatars/current.jpg'));
    return files;
  }

  static String _safeUserId(String userId) {
    final cleaned = userId.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return cleaned.isEmpty ? 'unknown' : cleaned;
  }

  File _writableFile(String userId) {
    final file = File(
      '${directories().first.path}/user-${_safeUserId(userId)}.jpg',
    );
    file.parent.createSync(recursive: true);
    return file;
  }

  /// Writes [bytes] for [userId] and returns a versioned `file://` URL.
  ///
  /// The path stays stable per account. The `v` query changes when the bytes
  /// change so the image cache does not keep showing the previous photo.
  String save(List<int> bytes, {required String userId}) {
    final file = _writableFile(userId);
    file.writeAsBytesSync(bytes, flush: true);
    return urlFor(file);
  }

  /// Local photo URL for [userId] when that account saved a photo here.
  String? readUrl(String userId) {
    if (userId.trim().isEmpty) return null;
    final name = 'user-${_safeUserId(userId)}.jpg';
    for (final dir in directories()) {
      final file = File('${dir.path}/$name');
      if (file.existsSync() && file.lengthSync() > 0) {
        return urlFor(file);
      }
    }
    return null;
  }

  /// `file://` URL whose query changes with the file contents.
  static String urlFor(File file) {
    String stamp = '0';
    try {
      if (file.existsSync()) {
        stamp =
            '${file.lastModifiedSync().millisecondsSinceEpoch}-${file.lengthSync()}';
      }
    } on FileSystemException {
      stamp = '0';
    }
    return '$urlPrefix${file.path}?v=$stamp';
  }
}
