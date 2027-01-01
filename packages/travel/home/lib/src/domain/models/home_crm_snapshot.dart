import 'package:equatable/equatable.dart';

import 'home_expired_trip.dart';
import 'home_tip.dart';
import 'home_trip_summary.dart';

/// Authenticated Home from `GET /home/trip` and, when there is no next trip,
/// expired paid trips from `GET /trips`.
///
/// When [trip] is null and the user is a guest, the app stays on discovery.
/// An authenticated user with [trip] null sees the empty-suitcase Home.
class HomeCrmSnapshot extends Equatable {
  const HomeCrmSnapshot({
    this.trip,
    this.tips = const [],
    this.expiredTrips = const [],
    this.otherUpcomingTrips = const [],
  });

  static const empty = HomeCrmSnapshot();

  /// Next paid unlocked trip, or null.
  final HomeTripSummary? trip;

  /// Tips for the trip (from aggregate or `GET /home/tips`). Already ≤3/dest.
  final List<HomeTip> tips;

  /// Paid trips whose end date is already past. Empty when `GET /trips` has none.
  final List<HomeExpiredTrip> expiredTrips;

  /// Other saved itineraries whose end date is still ahead, excluding [trip].
  final List<HomeTripSummary> otherUpcomingTrips;

  bool get hasPaidTrip => trip != null;

  /// Convenience: single-item list for PageView when a trip exists.
  List<HomeTripSummary> get upcomingTrips => trip == null ? const [] : [trip!];

  bool get hasUpcoming => hasPaidTrip;

  @override
  List<Object?> get props => [trip, tips, expiredTrips, otherUpcomingTrips];
}
