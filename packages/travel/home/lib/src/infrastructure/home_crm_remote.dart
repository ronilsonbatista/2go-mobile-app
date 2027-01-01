import 'package:dio/dio.dart';

import '../domain/models/home_crm_snapshot.dart';
import '../domain/models/home_expired_trip.dart';
import '../domain/models/home_tip.dart';
import '../domain/models/home_trip_summary.dart';
import 'home_expired_trips_parser.dart';
import 'home_tips_parser.dart';
import 'home_trip_summary_parser.dart';
import 'home_upcoming_trips_parser.dart';

/// Loads paid-trip Home CRM from Core:
/// - `GET /home/trip` (Bearer) — next unlocked paid trip or `trip: null`
/// - `GET /home/tips` (Bearer) — max 3 per destination (fallback if trip tips empty)
/// - `GET /trips` (Bearer) — expired trips and other upcoming itineraries
class HomeCrmRemote {
  HomeCrmRemote({
    required Dio dio,
    this.tripPath = '/home/trip',
    this.tipsPath = '/home/tips',
    this.tripsPath = '/trips',
    HomeTripSummaryParser tripParser = const HomeTripSummaryParser(),
    HomeTipsParser tipsParser = const HomeTipsParser(),
    HomeExpiredTripsParser expiredParser = const HomeExpiredTripsParser(),
    HomeUpcomingTripsParser upcomingParser = const HomeUpcomingTripsParser(),
    DateTime Function()? now,
  }) : _dio = dio,
       _tripParser = tripParser,
       _tipsParser = tipsParser,
       _expiredParser = expiredParser,
       _upcomingParser = upcomingParser,
       _now = now ?? DateTime.now;

  final Dio _dio;
  final String tripPath;
  final String tipsPath;
  final String tripsPath;
  final HomeTripSummaryParser _tripParser;
  final HomeTipsParser _tipsParser;
  final HomeExpiredTripsParser _expiredParser;
  final HomeUpcomingTripsParser _upcomingParser;
  final DateTime Function() _now;

  Future<HomeCrmSnapshot> fetch({required bool isAuthenticated}) async {
    if (!isAuthenticated) return HomeCrmSnapshot.empty;

    try {
      final response = await _dio.get<dynamic>(tripPath);
      final trip = _tripParser.parseHomeTripResponse(response.data);
      final listed = await _fetchTripLists(excludeTripId: trip?.id);
      if (trip == null) {
        final guestTrip = await _fetchSharedGuestTrip();
        if (guestTrip == null) {
          return HomeCrmSnapshot(
            expiredTrips: listed.expired,
            otherUpcomingTrips: listed.upcoming,
          );
        }
        var tips = guestTrip.tips;
        if (tips.isEmpty) {
          tips = await _fetchTipsForTrip(
            guestTrip.destinationKeys,
            guestTrip.destinationNames,
          );
        }
        return HomeCrmSnapshot(
          trip: guestTrip,
          tips: tips,
          expiredTrips: listed.expired,
          otherUpcomingTrips: listed.upcoming
              .where((item) => item.id != guestTrip.id)
              .toList(growable: false),
        );
      }

      var tips = trip.tips;
      if (tips.isEmpty) {
        tips = await _fetchTipsForTrip(
          trip.destinationKeys,
          trip.destinationNames,
        );
      }

      return HomeCrmSnapshot(
        trip: trip,
        tips: tips,
        expiredTrips: listed.expired,
        otherUpcomingTrips: listed.upcoming,
      );
    } on DioException catch (e) {
      // 401/403 → treat as no CRM (discovery). Other errors bubble to fallback.
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        return HomeCrmSnapshot.empty;
      }
      // Endpoint not deployed yet (pre-merge staging): soft empty.
      if (e.response?.statusCode == 404) {
        return HomeCrmSnapshot.empty;
      }
      rethrow;
    }
  }

  /// Quando `GET /home/trip` não traz viagem, a Home do convidado ainda
  /// lista a viagem aceita em `GET /users/me/shared-trips`.
  Future<HomeTripSummary?> _fetchSharedGuestTrip() async {
    try {
      final response = await _dio.get<dynamic>('/users/me/shared-trips');
      final trips = _sharedTripMaps(response.data);
      final now = _now();
      for (final map in trips) {
        final parsed = _tripParser.parseTripObject(map);
        if (parsed == null) continue;
        final end = parsed.endDate;
        if (end != null &&
            end.isBefore(DateTime(now.year, now.month, now.day))) {
          continue;
        }
        return parsed;
      }
    } catch (_) {
      // Sem viagem compartilhada, a Home segue o estado vazio.
    }
    return null;
  }

  List<Map<String, dynamic>> _sharedTripMaps(dynamic raw) {
    dynamic list = raw;
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      list = map['data'] ?? map['items'] ?? map['trips'] ?? raw;
    }
    if (list is! List) return const [];
    return [
      for (final item in list)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<({List<HomeExpiredTrip> expired, List<HomeTripSummary> upcoming})>
  _fetchTripLists({String? excludeTripId}) async {
    try {
      final response = await _dio.get<dynamic>(tripsPath);
      return (
        expired: _expiredParser.parse(response.data, now: _now()),
        upcoming: _upcomingParser.parse(
          response.data,
          now: _now(),
          excludeTripId: excludeTripId,
        ),
      );
    } catch (_) {
      // Home still renders when the trip list fails.
      return (
        expired: const <HomeExpiredTrip>[],
        upcoming: const <HomeTripSummary>[],
      );
    }
  }

  Future<List<HomeTip>> _fetchTipsForTrip(
    List<String> keys,
    List<String> names,
  ) async {
    final out = <HomeTip>[];
    final seen = <String>{};

    Future<void> load({String? key, String? name}) async {
      try {
        final query = <String, dynamic>{'limit': HomeTipsParser.defaultMaxTips};
        if (key != null && key.isNotEmpty) {
          query['destinationKey'] = key;
        } else if (name != null && name.isNotEmpty) {
          query['destination'] = name;
        } else {
          return;
        }
        final response = await _dio.get<dynamic>(
          tipsPath,
          queryParameters: query,
        );
        for (final tip in _tipsParser.parse(response.data)) {
          if (seen.add(tip.id)) out.add(tip);
        }
      } catch (_) {
        // Soft-fail per destination — CRM still shows the trip card.
      }
    }

    if (keys.isNotEmpty) {
      for (final key in keys) {
        await load(key: key);
      }
    } else {
      for (final name in names) {
        await load(name: name);
      }
    }
    return List.unmodifiable(out);
  }
}
