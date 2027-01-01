import 'package:twogo_planning/twogo_planning.dart';

import 'entities/itinerary_item_entity.dart';
import 'entities/trip_day_entity.dart';
import 'entities/trip_entity.dart';
import 'place_details_view_data.dart';
import 'place_photo_cache.dart';

/// Maps an owned [TripEntity] into a [PlanningPreview] shell so the
/// Day-1 preview widgets can render the itinerary.
///
/// Paid trips keep every day visible. A claimed trip that is still unpaid
/// keeps Day 1 and marks the later days locked, matching Core, which
/// returns those days with `items: []` until `premiumUnlockedAt` is set.
PlanningPreview tripToPlanningPreview(TripEntity trip) {
  final days = [...trip.days]
    ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
  final destinations = _preferenceDestinations(trip);
  final unpaid = !trip.isPremium;
  final visible = [
    for (final day in days)
      if (!unpaid || day.dayNumber <= 1) _mapDay(day, trip, destinations),
  ];
  final locked = [
    if (unpaid)
      for (final day in days)
        if (day.dayNumber > 1) _mapLockedDay(day, trip, destinations),
  ];
  final start = trip.arrivalDateTime ?? trip.startDate;
  final end = trip.departureDateTime ?? trip.endDate;

  return PlanningPreview(
    id: trip.id,
    status: unpaid ? GuestJourneyStatus.previewReady : GuestJourneyStatus.paid,
    summary: PlanningPreviewSummary(
      destinations: destinations.isEmpty
          ? [
              {
                'name': trip.destination,
                if (trip.coverImage != null &&
                    trip.coverImage!.trim().isNotEmpty)
                  'coverImage': trip.coverImage,
              },
            ]
          : destinations,
      startDate: start?.toIso8601String(),
      endDate: end?.toIso8601String(),
      totalDays: days.isEmpty ? 1 : days.length,
      coverImageUrl: trip.coverImage,
    ),
    policy: PlanningPreviewPolicy(
      visibleDayCount: unpaid ? 1 : (days.isEmpty ? 1 : days.length),
      autoPaywallDelaySeconds: 0,
    ),
    visibleDays: visible,
    lockedDays: locked,
    unlockOffer: PlanningUnlockOffer(
      code: unpaid ? 'LOCKED' : 'PAID',
      name: 'Roteiro completo',
      price: 0,
      amount: 0,
      currency: 'BRL',
      days: days.length,
      tier: '',
      available: unpaid,
    ),
  );
}

List<Map<String, dynamic>> _preferenceDestinations(TripEntity trip) {
  final raw = trip.preferences?['destinations'];
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}

String _destinationForDate(
  TripEntity trip,
  String? dateKey,
  List<Map<String, dynamic>> destinations,
) {
  if (dateKey != null) {
    Map<String, dynamic>? match;
    for (final destination in destinations) {
      final arrival = dayDateKey(destination['arrivalDate']?.toString());
      final departure = dayDateKey(destination['departureDate']?.toString());
      if (arrival == null || departure == null) continue;
      if (dateKey.compareTo(arrival) >= 0 &&
          dateKey.compareTo(departure) <= 0) {
        match = destination;
      }
    }
    final name =
        match?['name']?.toString().trim() ??
        match?['city']?.toString().trim() ??
        '';
    if (name.isNotEmpty) return name;
  }
  return trip.destination.trim();
}

PlanningLockedDay _mapLockedDay(
  TripDayEntity day,
  TripEntity trip,
  List<Map<String, dynamic>> destinations,
) {
  final date = _calendarDateKey(day.date);
  return PlanningLockedDay(
    dayNumber: day.dayNumber,
    date: date,
    destination: _destinationForDate(trip, date, destinations),
    title: day.title?.trim().isNotEmpty == true
        ? day.title!.trim()
        : 'Dia ${day.dayNumber}',
  );
}

PlanningVisibleDay _mapDay(
  TripDayEntity day,
  TripEntity trip,
  List<Map<String, dynamic>> destinations,
) {
  final items = [...day.items]..sort((a, b) => a.order.compareTo(b.order));
  final date = _calendarDateKey(day.date);
  return PlanningVisibleDay(
    dayNumber: day.dayNumber,
    date: date,
    destination: _destinationForDate(trip, date, destinations),
    title: day.title?.trim().isNotEmpty == true
        ? day.title!.trim()
        : 'Dia ${day.dayNumber}',
    description: day.description,
    activities: items.map(_mapItem).toList(growable: false),
  );
}

String? _calendarDateKey(DateTime? date) {
  if (date == null) return null;
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

PlanningVisibleActivity _mapItem(ItineraryItemEntity item) {
  return PlanningVisibleActivity(
    title: item.title,
    description: item.description,
    category: _categoryString(item.category),
    period: item.period,
    timeLabel: item.timeLabel,
    duration: item.duration,
    cost: item.cost ?? 0,
    order: item.order,
    location: item.location,
    latitude: item.latitude,
    longitude: item.longitude,
    providerPlaceId: item.providerPlaceId,
    imageUrl: _cardImageUrl(item),
    reservationUrl: item.externalLink,
    ticketUrl: null,
    sourceType: 'TRIP_ITEM',
    sourceId: item.id,
  );
}

/// Card do roteiro salvo. Refeição genérica sem foto própria fica na arte local.
String? _cardImageUrl(ItineraryItemEntity item) {
  final url = photoUrlForItem(item);
  if (url == null || url.isEmpty) return null;
  if (!categoryIsFood(item.category)) return url;
  final hasPlace = item.providerPlaceId?.trim().isNotEmpty ?? false;
  if (!hasPlace && _genericMealTitle(item.title)) return null;
  return url;
}

bool _genericMealTitle(String title) {
  final text = title.trim().toLowerCase();
  return text == 'café da manhã' ||
      text == 'cafe da manha' ||
      text == 'almoço' ||
      text == 'almoco' ||
      text == 'jantar' ||
      text == 'lanche' ||
      text == 'pausa';
}

String _categoryString(ItineraryCategory category) {
  switch (category) {
    case ItineraryCategory.cafe:
      return 'CAFE';
    case ItineraryCategory.restaurant:
      return 'RESTAURANT';
    case ItineraryCategory.bar:
      return 'BAR';
    case ItineraryCategory.transport:
      return 'TRANSPORT';
    case ItineraryCategory.museum:
      return 'MUSEUM';
    case ItineraryCategory.beach:
      return 'BEACH';
    case ItineraryCategory.park:
      return 'PARK';
    case ItineraryCategory.shopping:
      return 'SHOPPING';
    case ItineraryCategory.experience:
      return 'EXPERIENCE';
    case ItineraryCategory.event:
      return 'EVENT';
    case ItineraryCategory.nightlife:
      return 'NIGHTLIFE';
    case ItineraryCategory.freeActivity:
      return 'FREE_ACTIVITY';
    case ItineraryCategory.paidActivity:
      return 'PAID_ACTIVITY';
    case ItineraryCategory.touristAttraction:
      return 'ATTRACTION';
  }
}

/// Finds the itinerary item for a mapped preview activity (`sourceId`).
ItineraryItemEntity? findTripItemForActivity(
  TripEntity trip,
  PlanningVisibleActivity activity,
) {
  final id = activity.sourceId?.trim();
  if (id == null || id.isEmpty) return null;
  for (final day in trip.days) {
    for (final item in day.items) {
      if (item.id == id) return item;
    }
  }
  return null;
}

TripDayEntity? findTripDay(TripEntity trip, int dayNumber) {
  for (final day in trip.days) {
    if (day.dayNumber == dayNumber) return day;
  }
  return null;
}
