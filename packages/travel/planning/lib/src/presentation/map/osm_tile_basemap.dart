import 'dart:math' as math;

import 'package:flutter/material.dart';

/// OpenStreetMap raster tiles for a Web Mercator viewport.
///
/// `staticmap.openstreetmap.de` is unreachable from the test network, so the
/// day map and place previews draw the same projection from
/// `tile.openstreetmap.org`.
class OsmTileBasemap extends StatelessWidget {
  const OsmTileBasemap({
    super.key,
    required this.centerLat,
    required this.centerLng,
    required this.zoom,
    this.pan = Offset.zero,
  });

  final double centerLat;
  final double centerLng;
  final int zoom;

  /// Deslocamento em pixels do gesto de arraste. Positivo move o mapa com o dedo.
  final Offset pan;

  static const _headers = {'User-Agent': '2GO-mobile-app/1.0 (itinerary map)'};

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (width <= 0 || height <= 0) {
          return const ColoredBox(color: Color(0xFFE7E4E0));
        }

        final world = 256 * math.pow(2, zoom).toDouble();
        final centerX = (centerLng + 180) / 360 * world;
        final centerY = _mercatorY(centerLat) * world;
        final left = centerX - width / 2 - pan.dx;
        final top = centerY - height / 2 - pan.dy;
        final tileCount = math.pow(2, zoom).toInt();
        final minTileX = (left / 256).floor();
        final maxTileX = ((left + width - 1) / 256).floor();
        final minTileY = (top / 256).floor();
        final maxTileY = ((top + height - 1) / 256).floor();

        final tiles = <Widget>[];
        for (var tileX = minTileX; tileX <= maxTileX; tileX++) {
          for (var tileY = minTileY; tileY <= maxTileY; tileY++) {
            if (tileY < 0 || tileY >= tileCount) continue;
            final wrappedX = tileX % tileCount;
            final normalizedX = wrappedX < 0 ? wrappedX + tileCount : wrappedX;
            tiles.add(
              Positioned(
                left: tileX * 256 - left,
                top: tileY * 256 - top,
                width: 256,
                height: 256,
                child: Image.network(
                  'https://tile.openstreetmap.org/$zoom/$normalizedX/$tileY.png',
                  headers: _headers,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Color(0xFFE7E4E0)),
                ),
              ),
            );
          }
        }

        return ColoredBox(
          color: const Color(0xFFE7E4E0),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ...tiles,
              const Positioned(
                right: 6,
                bottom: 4,
                child: Text(
                  '© OpenStreetMap',
                  style: TextStyle(fontSize: 9, color: Color(0xFF5C6160)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static double _mercatorY(double lat) {
    final latRad = lat * math.pi / 180;
    return (1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) /
        2;
  }
}
