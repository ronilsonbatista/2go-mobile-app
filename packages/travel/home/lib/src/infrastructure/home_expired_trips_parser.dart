import '../domain/models/home_expired_trip.dart';

/// Maps `GET /trips` into expired paid trips.
///
/// A trip is expired when `premiumUnlockedAt` is set and `endDate` is before
/// the start of [now]'s calendar day. Unpaid drafts stay out. No discount
/// field exists on this response.
class HomeExpiredTripsParser {
  const HomeExpiredTripsParser();

  List<HomeExpiredTrip> parse(dynamic raw, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final items = _asList(raw);
    final out = <HomeExpiredTrip>[];
    for (final item in items) {
      final trip = _parseOne(item, today);
      if (trip != null) out.add(trip);
    }
    return List.unmodifiable(out);
  }

  HomeExpiredTrip? _parseOne(Map<String, dynamic> map, DateTime today) {
    final id = (map['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) return null;

    final unlocked = map['premiumUnlockedAt'];
    if (unlocked == null || unlocked.toString().trim().isEmpty) return null;

    final end = _parseDate(map['endDate']);
    if (end == null) return null;
    if (!_dateOnly(end).isBefore(today)) return null;

    final destination = (map['destination'] as String?)?.trim() ?? '';
    if (destination.isEmpty) return null;

    final cover = (map['coverImage'] as String?)?.trim();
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
    final start = _parseDate(map['startDate']) ?? _parseDate(map['arrivalDateTime']);
    if (start == null) return null;
    final span = _dateOnly(end).difference(_dateOnly(start)).inDays + 1;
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

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString());
  }

  DateTime _dateOnly(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
