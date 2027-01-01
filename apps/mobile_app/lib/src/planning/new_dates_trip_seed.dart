import 'package:twogo_planning/twogo_planning.dart';
import 'package:twogo_trips/trips.dart';

/// Loads the trip for new dates from `GET /trips`.
///
/// The list already includes destination, dates and preferences. `GET /trips/:id`
/// also repairs coordinates and attaches photos, and that detail read can exceed
/// the app timeout on a long itinerary. The detail read stays as fallback when
/// the trip is not in the owned list.
Future<TripEntity> loadTripForNewDates(
  TripsRepository repository,
  String tripId,
) async {
  try {
    final trips = await repository.getMyTrips();
    for (final trip in trips) {
      if (trip.id == tripId) return trip;
    }
  } catch (_) {
    // Keep the detail read when the list is unavailable.
  }
  return repository.getTripById(tripId);
}

/// Builds the new-dates seed from a trip returned by `GET /trips` or
/// `GET /trips/:id`.
NewDatesSeed newDatesSeedFromTrip(TripEntity trip) {
  final prefs = trip.preferences ?? const <String, dynamic>{};
  final destinations = _destinations(trip, prefs);
  final travelersRaw = prefs['travelers'];
  final travelers = travelersRaw is Map
      ? PlanningTravelers.fromJson(Map<String, dynamic>.from(travelersRaw))
      : const PlanningTravelers(adults: 0, children: 0, elders: 0);
  final interests = <PlanningInterest>[];
  final rawInterests = prefs['interests'];
  if (rawInterests is List) {
    for (final item in rawInterests) {
      final parsed = PlanningInterest.fromRaw(item.toString());
      if (parsed != null) interests.add(parsed);
    }
  }
  final hoursRaw = prefs['activityHours'];
  final hasHours = hoursRaw is Map;
  final window = hasHours
      ? PlanningActivityWindow.fromJson(Map<String, dynamic>.from(hoursRaw))
      : const PlanningActivityWindow();
  final budget = prefs['budgetLevel']?.toString();
  final style = prefs['travelStyle']?.toString();

  return NewDatesSeed(
    tripId: trip.id,
    destinations: destinations,
    travelers: travelers,
    interests: interests,
    activityWindow: window,
    budgetLevel: (budget != null && budget.trim().isNotEmpty) ? budget : null,
    travelStyle: (style != null && style.trim().isNotEmpty) ? style : null,
    originalArrivalDate: destinations.isEmpty
        ? null
        : destinations.first.arrivalDate,
    originalDepartureDate: destinations.isEmpty
        ? null
        : destinations.last.departureDate,
    hasActivityWindow: hasHours,
  );
}

List<PlanningDestination> _destinations(
  TripEntity trip,
  Map<String, dynamic> prefs,
) {
  final raw = prefs['destinations'];
  if (raw is List && raw.isNotEmpty) {
    return [
      for (final item in raw)
        if (item is Map)
          PlanningDestination.fromJson(Map<String, dynamic>.from(item)),
    ].where((d) => d.name.trim().isNotEmpty).toList(growable: false);
  }

  final arrival = trip.arrivalDateTime ?? trip.startDate;
  final departure = trip.departureDateTime ?? trip.endDate;
  return [
    PlanningDestination(
      name: trip.destination,
      coverImage: trip.coverImage,
      arrivalDate: _dateOnly(arrival),
      arrivalTime: _timeOnly(trip.arrivalDateTime),
      departureDate: _dateOnly(departure),
      departureTime: _timeOnly(trip.departureDateTime),
    ),
  ];
}

String _dateOnly(DateTime? value) {
  if (value == null) return '';
  final local = value.toUtc();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _timeOnly(DateTime? value) {
  if (value == null) return '';
  final local = value.toUtc();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
