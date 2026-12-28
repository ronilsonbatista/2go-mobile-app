import 'dart:io';

import 'package:flutter/material.dart';

/// Loads a profile photo from Core, or from a `file://` URL saved on device.
ImageProvider profileImageProvider(String url) {
  final trimmed = url.trim();
  if (trimmed.startsWith('file://')) {
    final uri = Uri.parse(trimmed);
    return LocalAvatarImage(
      File(_filePath(uri)),
      version: uri.queryParameters['v'] ?? '',
    );
  }
  if (trimmed.startsWith('/')) {
    return FileImage(File(trimmed));
  }
  return NetworkImage(trimmed);
}

String _filePath(Uri uri) {
  return Uri(scheme: 'file', path: uri.path).toFilePath();
}

/// [FileImage] whose cache key includes the saved-file version.
///
/// A plain [FileImage] keys only on the path. Rewriting the same avatar file
/// would otherwise keep showing the previous photo.
class LocalAvatarImage extends FileImage {
  const LocalAvatarImage(super.file, {required this.version, super.scale});

  final String version;

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return other is LocalAvatarImage &&
        other.file.path == file.path &&
        other.scale == scale &&
        other.version == version;
  }

  @override
  int get hashCode => Object.hash(file.path, scale, version);
}
