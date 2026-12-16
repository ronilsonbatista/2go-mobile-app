import 'paid_trip_controls.dart';
import 'place_details_view_data.dart';

/// Client-side meal filters. Core has no filter query on meal recommendations.
class MealRecommendationFilter {
  const MealRecommendationFilter({
    this.cuisines = const {},
    this.location,
    this.priceLevels = const {},
  });

  static const empty = MealRecommendationFilter();

  static const cuisineOptions = [
    'Italiana',
    'Internacional',
    'Mediterrânia',
    'Oriental',
    'Pizza',
  ];

  static const priceOptions = [
    (level: '\$', label: 'Econômica'),
    (level: '\$\$', label: 'Confortável'),
    (level: '\$\$\$', label: 'Premium'),
    (level: '\$\$\$\$', label: 'Luxuosa'),
  ];

  final Set<String> cuisines;
  final String? location;
  final Set<String> priceLevels;

  bool get isActive =>
      cuisines.isNotEmpty ||
      (location != null && location!.isNotEmpty) ||
      priceLevels.isNotEmpty;

  bool matches(MealRecommendation meal) {
    if (cuisines.isNotEmpty && !_cuisineMatches(meal.cuisineType)) {
      return false;
    }
    if (location != null && location!.isNotEmpty) {
      final address = meal.address?.trim();
      if (address != location) return false;
    }
    if (priceLevels.isNotEmpty) {
      final price = priceDisplay(meal);
      if (price == null || !priceLevels.contains(price)) return false;
    }
    return true;
  }

  bool _cuisineMatches(String? raw) {
    final text = raw?.toLowerCase() ?? '';
    if (text.isEmpty) return false;
    for (final cuisine in cuisines) {
      for (final alias in _aliases(cuisine)) {
        if (text.contains(alias)) return true;
      }
    }
    return false;
  }

  static List<String> _aliases(String cuisine) {
    if (cuisine == 'Mediterrânia') {
      return const ['mediterrânia', 'mediterrânea', 'mediterranea'];
    }
    return [cuisine.toLowerCase()];
  }

  static String? priceDisplay(MealRecommendation meal) {
    final range = meal.priceRange?.trim();
    if (range != null && RegExp(r'^\$+$').hasMatch(range)) return range;
    return formatPriceLevelDisplay(meal.priceLevel) ??
        formatPriceLevelDisplay(range);
  }

  static List<String> locationOptions(List<MealRecommendation> meals) {
    final seen = <String>{};
    final options = <String>[];
    for (final meal in meals) {
      final address = meal.address?.trim();
      if (address == null || address.isEmpty || !seen.add(address)) continue;
      options.add(address);
    }
    return options;
  }
}
