import 'package:twogo_places/places.dart';

/// Candidate lodging chosen from Places or manual address entry.
class AccommodationCandidate {
  final String name;
  final String? address;
  final String? neighborhood;
  final String? zipCode;
  final double? latitude;
  final double? longitude;
  final String? providerPlaceId;

  const AccommodationCandidate({
    required this.name,
    this.address,
    this.neighborhood,
    this.zipCode,
    this.latitude,
    this.longitude,
    this.providerPlaceId,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  AccommodationCandidate copyWith({
    String? name,
    String? address,
    String? neighborhood,
    String? zipCode,
    double? latitude,
    double? longitude,
    String? providerPlaceId,
  }) {
    return AccommodationCandidate(
      name: name ?? this.name,
      address: address ?? this.address,
      neighborhood: neighborhood ?? this.neighborhood,
      zipCode: zipCode ?? this.zipCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      providerPlaceId: providerPlaceId ?? this.providerPlaceId,
    );
  }
}

/// Picks the first Places hit that has coordinates for a typed lodging address.
AccommodationCandidate candidateWithResolvedPlace(
  AccommodationCandidate candidate,
  Iterable<PlaceSearchResult> hits,
) {
  if (candidate.hasCoordinates) return candidate;
  for (final hit in hits) {
    if (hit.latitude == null || hit.longitude == null) continue;
    return candidate.copyWith(
      latitude: hit.latitude,
      longitude: hit.longitude,
      providerPlaceId: candidate.providerPlaceId ??
          (hit.providerPlaceId.isEmpty ? null : hit.providerPlaceId),
      address: candidate.address ?? hit.formattedAddress,
    );
  }
  return candidate;
}
