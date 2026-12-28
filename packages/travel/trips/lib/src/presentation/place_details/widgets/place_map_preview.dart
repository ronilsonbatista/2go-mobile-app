import 'package:flutter/material.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

import '../place_details_tokens.dart';

/// Mini-map card with pin + address (opens Maps via [onOpenMaps]).
class PlaceMapPreview extends StatelessWidget {
  final String? address;
  final double? latitude;
  final double? longitude;
  final VoidCallback? onOpenMaps;
  final ImageProvider Function(String url)? imageProviderBuilder;

  const PlaceMapPreview({
    super.key,
    this.address,
    this.latitude,
    this.longitude,
    this.onOpenMaps,
    this.imageProviderBuilder,
  });

  bool get _hasPin => latitude != null && longitude != null;

  @override
  Widget build(BuildContext context) {
    if (address == null && latitude == null) return const SizedBox.shrink();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenMaps,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PlaceDetailsTokens.cardBorder),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: PlaceDetailsTokens.mapHeight,
                  child: !_hasPin
                      ? Container(
                          color: PlaceDetailsTokens.chipSurface,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.map_outlined,
                            color: PlaceDetailsTokens.muted,
                            size: 40,
                          ),
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            if (imageProviderBuilder != null)
                              Image(
                                image: imageProviderBuilder!(
                                  'https://tile.openstreetmap.org/15/0/0.png',
                                ),
                                fit: BoxFit.cover,
                              )
                            else
                              OsmTileBasemap(
                                centerLat: latitude!,
                                centerLng: longitude!,
                                zoom: 15,
                              ),
                            const Center(
                              child: Icon(
                                Icons.location_on,
                                color: PlaceDetailsTokens.mapPin,
                                size: 36,
                              ),
                            ),
                          ],
                        ),
                ),
                if (address != null && address!.trim().isNotEmpty)
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 18,
                          color: PlaceDetailsTokens.mapPin,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            address!,
                            style: TwoGoTypography.bodySmall.copyWith(
                              color: PlaceDetailsTokens.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
