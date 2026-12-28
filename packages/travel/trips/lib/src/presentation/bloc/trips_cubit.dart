import 'package:flutter/foundation.dart';
import '../../domain/entities/trip_entity.dart';
import '../../domain/repositories/trips_repository.dart';

enum TripsStatus { initial, loading, loaded, error }

class TripsState {
  final TripsStatus status;
  final List<TripEntity> trips;
  final String? errorMessage;

  const TripsState({
    required this.status,
    this.trips = const [],
    this.errorMessage,
  });

  factory TripsState.initial() => const TripsState(status: TripsStatus.initial);
  factory TripsState.loading() => const TripsState(status: TripsStatus.loading);
  factory TripsState.loaded(List<TripEntity> trips) =>
      TripsState(status: TripsStatus.loaded, trips: trips);
  factory TripsState.error(String message) =>
      TripsState(status: TripsStatus.error, errorMessage: message);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TripsState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          listEquals(trips, other.trips) &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => status.hashCode ^ trips.hashCode ^ errorMessage.hashCode;
}

class TripsCubit extends ValueNotifier<TripsState> {
  final TripsRepository _tripsRepository;

  TripsCubit({required TripsRepository tripsRepository})
    : _tripsRepository = tripsRepository,
      super(TripsState.initial());

  /// Viagem do handoff. Sem id a aba fica vazia e não consulta lista.
  Future<void> loadTrip(String? tripId) async {
    final id = tripId?.trim() ?? '';
    if (id.isEmpty) {
      value = TripsState.loaded(const []);
      return;
    }

    // Reload after delete/reorder must keep the itinerary mounted.
    // Replacing it with a spinner disposes the view and drops the empty slot.
    final keepVisible =
        value.status == TripsStatus.loaded && value.trips.isNotEmpty;
    if (!keepVisible) {
      value = TripsState.loading();
    }
    try {
      final trip = await _tripsRepository.getTripById(id);
      value = TripsState.loaded([trip]);
    } catch (e) {
      if (!keepVisible) {
        value = TripsState.error(e.toString());
      }
    }
  }

  Future<void> loadMyTrips() async {
    value = TripsState.loading();
    try {
      final trips = await _tripsRepository.getMyTrips();
      value = TripsState.loaded(trips);
    } catch (e) {
      value = TripsState.error(e.toString());
    }
  }

  Future<void> createTrip(String title, String destination) async {
    value = TripsState.loading();
    try {
      await _tripsRepository.createTrip(title: title, destination: destination);
      await loadMyTrips();
    } catch (e) {
      value = TripsState.error(e.toString());
    }
  }
}
