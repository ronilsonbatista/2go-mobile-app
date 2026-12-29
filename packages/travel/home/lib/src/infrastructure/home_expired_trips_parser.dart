import '../domain/models/home_expired_trip.dart';

/// Maps `GET /trips` into itineraries whose travel dates are already past.
///
/// A saved trip expires when its end date is before today. Payment unlock is
/// not required: a claimed trip with a past date still belongs on this list.
/// No discount field exists on this response.
class HomeExpiredTripsParser {
  const HomeExpiredTripsParser();

  List<HomeExpiredTrip> parse(dynamic raw, {DateTime? now}) {
    final today = _today(now ?? DateTime.now());
    final items = _asList(raw);
    final out = <HomeExpiredTrip>[];
    for (final item in items) {
      final trip = _parseOne(item, today);
      if (trip != null) out.add(trip);
    }
    return List.unmodifiable(out);
  }

  HomeExpiredTrip? _parseOne(Map<String, dynamic> map, DateTime today) {
    final id = map['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;

    final end =
        _calendarDay(map['endDate']) ?? _calendarDay(map['departureDateTime']);
    if (end == null) return null;
    if (!end.isBefore(today)) return null;

    final destination = map['destination']?.toString().trim() ?? '';
    if (destination.isEmpty) return null;

    final cover = map['coverImage']?.toString().trim();
    return HomeExpiredTrip(
      id: id,
      destination: destination,
      coverImageUrl: (cover != null && cover.isNotEmpty) ? cover : null,
      dayCount: _dayCount(map, end),
    );
  }

  int? _dayCount(Map<String, dynamic> map, DateTime end) {
    final days = map['days'];
    if (days is List && days.isNotEmpty) return days.length;
    final start =
        _calendarDay(map['startDate']) ?? _calendarDay(map['arrivalDateTime']);
    if (start == null) return null;
    final span = end.difference(start).inDays + 1;
    return span > 0 ? span : null;
  }

  List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final nested = map['data'] ?? map['items'] ?? map['trips'];
      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false);
      }
    }
    return const [];
  }

  /// UTC midnight is how Core stores a calendar day. Use that date, not the
  /// previous evening in Brazil.
  DateTime? _calendarDay(dynamic raw) {
    if (raw == null) return null;
    final parsed = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (parsed == null) return null;
    final utc = parsed.toUtc();
    if (utc.hour == 0 &&
        utc.minute == 0 &&
        utc.second == 0 &&
        utc.millisecond == 0) {
      return DateTime(utc.year, utc.month, utc.day);
    }
    final local = parsed.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  DateTime _today(DateTime now) {
    final local = now.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
