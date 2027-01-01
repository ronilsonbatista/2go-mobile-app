import '../domain/models/home_trip_summary.dart';
import 'home_trip_summary_parser.dart';

/// Maps `GET /trips` into itineraries that are still upcoming.
///
/// The next trip already shown by `GET /home/trip` is excluded. Past trips stay
/// on the expired list. A claimed trip that is not yet paid still belongs here
/// so a second itinerary can be opened from Home.
class HomeUpcomingTripsParser {
  const HomeUpcomingTripsParser({
    this.tripParser = const HomeTripSummaryParser(),
  });

  final HomeTripSummaryParser tripParser;

  List<HomeTripSummary> parse(
    dynamic raw, {
    DateTime? now,
    String? excludeTripId,
  }) {
    final today = _today(now ?? DateTime.now());
    final excluded = excludeTripId?.trim() ?? '';
    final items = _asList(raw);
    final out = <HomeTripSummary>[];
    for (final item in items) {
      final trip = tripParser.parseTripObject(item);
      if (trip == null) continue;
      if (excluded.isNotEmpty && trip.id == excluded) continue;
      final end =
          _calendarDay(item['endDate']) ??
          _calendarDay(item['departureDateTime']) ??
          trip.endDate;
      if (end != null && end.isBefore(today)) continue;
      out.add(trip);
    }
    out.sort((a, b) {
      final aStart = a.startDate ?? a.arrivalDateTime ?? DateTime(9999);
      final bStart = b.startDate ?? b.arrivalDateTime ?? DateTime(9999);
      return aStart.compareTo(bStart);
    });
    return List.unmodifiable(out);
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
