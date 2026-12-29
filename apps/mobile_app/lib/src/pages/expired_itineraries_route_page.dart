import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:twogo_profile/profile.dart';
import 'package:twogo_trips/trips.dart';

/// Loads expired paid trips from `GET /trips` for Roteiros expirados.
class ExpiredItinerariesRoutePage extends StatefulWidget {
  const ExpiredItinerariesRoutePage({
    super.key,
    required this.repository,
    this.now,
  });

  final TripsRepository repository;
  final DateTime Function()? now;

  @override
  State<ExpiredItinerariesRoutePage> createState() =>
      _ExpiredItinerariesRoutePageState();
}

class _ExpiredItinerariesRoutePageState
    extends State<ExpiredItinerariesRoutePage> {
  var _loading = true;
  String? _error;
  List<ExpiredItinerary> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final trips = await widget.repository.getMyTrips();
      if (!mounted) return;
      setState(() {
        _items = expiredItinerariesFromTrips(
          trips,
          now: widget.now?.call() ?? DateTime.now(),
        );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Não foi possível carregar os roteiros.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Roteiros expirados')),
        body: Center(child: Text(_error!)),
      );
    }
    return ExpiredItinerariesPage(
      onBack: () => context.pop(),
      items: _items,
      onItemTap: (item) {
        context.push('/planning/new-dates/${Uri.encodeComponent(item.id)}');
      },
    );
  }
}

List<ExpiredItinerary> expiredItinerariesFromTrips(
  List<TripEntity> trips, {
  required DateTime now,
}) {
  final localNow = now.toLocal();
  final today = DateTime(localNow.year, localNow.month, localNow.day);
  final items = <ExpiredItinerary>[];
  for (final trip in trips) {
    final end = trip.endDate ?? trip.departureDateTime;
    if (end == null) continue;
    final endDay = _calendarDay(end);
    if (!endDay.isBefore(today)) continue;
    final destination = trip.destination.trim();
    if (destination.isEmpty) continue;
    items.add(
      ExpiredItinerary(
        id: trip.id,
        destination: destination,
        daysLabel: _daysLabel(trip, endDay),
        imageUrl: trip.coverImage,
      ),
    );
  }
  return items;
}

String? _daysLabel(TripEntity trip, DateTime endDay) {
  if (trip.days.isNotEmpty) {
    final count = trip.days.length;
    return count == 1 ? '1 dia' : '$count dias';
  }
  final start = trip.startDate ?? trip.arrivalDateTime;
  if (start == null) return null;
  final startDay = _calendarDay(start);
  final count = endDay.difference(startDay).inDays + 1;
  if (count <= 0) return null;
  return count == 1 ? '1 dia' : '$count dias';
}

DateTime _calendarDay(DateTime value) {
  final utc = value.toUtc();
  if (utc.hour == 0 &&
      utc.minute == 0 &&
      utc.second == 0 &&
      utc.millisecond == 0) {
    return DateTime(utc.year, utc.month, utc.day);
  }
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}
