import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';

import 'home_asset_image.dart';

/// Destination media: Core remote URL first, then local stub asset.
///
/// Staging `GET /home/destinations` may return 0 items until seed; the app
/// falls back to [LocalHomeContentRepository] assets. Prefer remote when
/// present (`imageUrl` / `cardImageUrl`). If that download fails, use the
/// other registered URL, then the packaged JPEG for the same destination.
/// Capadócia arrives without a remote URL so this widget paints the packaged
/// balloon landscape.
class HomeDestinationImage extends StatelessWidget {
  const HomeDestinationImage({
    this.imageUrl,
    this.fallbackImageUrl,
    this.assetPath,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String? imageUrl;

  /// Other Core URL for the same destination (card thumb when the hero fails).
  final String? fallbackImageUrl;
  final String? assetPath;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = _nonEmpty(imageUrl);
    if (url != null) {
      return _network(url, onError: _afterPrimaryFailure);
    }
    return _afterPrimaryFailure();
  }

  Widget _afterPrimaryFailure() {
    final fallback = _nonEmpty(fallbackImageUrl);
    final primary = _nonEmpty(imageUrl);
    if (fallback != null && fallback != primary) {
      return _network(fallback, onError: _localOrFallback);
    }
    return _localOrFallback();
  }

  Widget _network(String url, {required Widget Function() onError}) {
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, __, ___) => onError(),
    );
  }

  Widget _localOrFallback() {
    final path = assetPath?.trim();
    if (path != null && path.isNotEmpty) {
      return HomeAssetImage(
        assetPath: path,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() => const ColoredBox(color: TwoGoColors.surfaceSecondary);

  static String? _nonEmpty(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }
}
