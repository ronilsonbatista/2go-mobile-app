/// A destination from the same list Home shows in "Destinos em alta".
///
/// The wizard does not invent cities. The app fills this from
/// `GET /home/destinations` (with the Home fallback catalog).
class PlanningHighlightedDestination {
  const PlanningHighlightedDestination({
    required this.name,
    this.country,
    this.providerPlaceId,
    this.imageUrl,
    this.fallbackImageUrl,
    this.assetPath,
    this.assetPackage,
  });

  final String name;
  final String? country;
  final String? providerPlaceId;
  final String? imageUrl;
  final String? fallbackImageUrl;
  final String? assetPath;
  final String? assetPackage;
}
