import 'dart:io';

import 'package:flutter/material.dart';

/// Loads a profile photo from Core, or from a `file://` URL saved on device.
ImageProvider profileImageProvider(String url) {
  final trimmed = url.trim();
  if (trimmed.startsWith('file://')) {
    return FileImage(File(Uri.parse(trimmed).toFilePath()));
  }
  if (trimmed.startsWith('/')) {
    return FileImage(File(trimmed));
  }
  return NetworkImage(trimmed);
}
