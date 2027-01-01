import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';
import 'package:twogo_places/places.dart';

import '../di/app_dependencies.dart';
import '../planning/new_dates_trip_seed.dart';

/// Loads the saved trip and opens the new-dates flow.
class NewDatesRoutePage extends StatefulWidget {
  const NewDatesRoutePage({
    super.key,
    required this.tripId,
    required this.dependencies,
  });

  final String tripId;
  final AppDependencies dependencies;

  @override
  State<NewDatesRoutePage> createState() => _NewDatesRoutePageState();
}

class _NewDatesRoutePageState extends State<NewDatesRoutePage> {
  NewDatesSeed? _seed;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final trip = await loadTripForNewDates(
        widget.dependencies.tripsRepository,
        widget.tripId,
      );
      if (!mounted) return;
      setState(() => _seed = newDatesSeedFromTrip(trip));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível abrir essa viagem.');
    }
  }

  Future<void> _confirm(List<PlanningDestination> destinations) async {
    final seed = _seed;
    if (seed == null) return;
    if (!seed.hasTravelers ||
        !seed.hasInterests ||
        !seed.hasBudget ||
        !seed.hasActivityWindow) {
      throw Exception(
        'Faltam viajantes, interesses, horário ou estilo nesta viagem.',
      );
    }

    final resolved = <PlanningDestination>[];
    for (final destination in destinations) {
      final withPlace = await _ensurePlaceId(destination);
      resolved.add(withPlace);
    }

    final deps = widget.dependencies;
    await deps.draftStorage.saveDraft(
      PlanningDraft(
        currentStep: 6,
        destinations: resolved.map((d) => d.toJson()).toList(),
        travelers: seed.travelers.toJson(),
        interests: seed.interests.map((i) => i.toRaw()).toList(),
        activityWindow: seed.activityWindow.toJson(),
        budgetLevel: seed.budgetLevel,
        travelStyle: seed.travelStyle,
        isDirty: true,
      ),
    );

    final created = await deps.createPlanningJourneyUseCase();
    final journey = created.getOrNull();
    if (journey == null) {
      throw Exception(
        created.exceptionOrNull()?.message ??
            'Não foi possível criar a jornada.',
      );
    }

    final saved = await deps.savePlanningProgressUseCase(
      journeyId: journey.id,
      currentStep: 6,
      destinations: resolved,
      travelers: seed.travelers,
      interests: seed.interests,
      activityWindow: seed.activityWindow,
      budgetLevel: seed.budgetLevel,
      travelStyle: seed.travelStyle,
    );
    if (saved.isFailure) {
      throw Exception(
        saved.exceptionOrNull()?.message ?? 'Não foi possível salvar as datas.',
      );
    }

    final finalized = await deps.finalizePlanningJourneyUseCase(journey.id);
    if (finalized.isFailure) {
      throw Exception(
        finalized.exceptionOrNull()?.message ??
            'Não foi possível gerar o roteiro.',
      );
    }
    if (!mounted) return;
    context.go('/planning/generation/${journey.id}');
  }

  /// `preferences.destinations` has no place id. Resolve it with the existing
  /// places search, and only accept a result whose name matches the destination.
  Future<PlanningDestination> _ensurePlaceId(
    PlanningDestination destination,
  ) async {
    final existing = destination.providerPlaceId?.trim() ?? '';
    if (existing.isNotEmpty && !existing.startsWith('catalog:')) {
      return destination;
    }
    final result = await widget.dependencies.searchPlacesUseCase(
      destination.name,
    );
    final places = result.getOrNull() ?? const <PlaceSearchResult>[];
    final needle = destination.name.trim().toLowerCase();
    PlaceSearchResult? match;
    for (final place in places) {
      if (place.name.trim().toLowerCase() == needle) {
        match = place;
        break;
      }
    }
    if (match == null) {
      // Reactivation can continue with the destination already saved on the
      // trip. The places search is only used to fill a missing place id.
      return destination;
    }
    return destination.copyWith(
      providerPlaceId: match.providerPlaceId,
      coverImage: destination.coverImage ?? match.iconUrl,
      country: destination.country,
    );
  }

  @override
  Widget build(BuildContext context) {
    final seed = _seed;
    if (_error != null) {
      return Scaffold(body: Center(child: Text(_error!)));
    }
    if (seed == null) {
      return const Scaffold(body: Center(child: TwoGoLoadingIndicator()));
    }
    if (seed.destinations.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Essa viagem não trouxe destino.')),
      );
    }
    return NewDatesPage(
      seed: seed,
      onExit: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/app/home');
        }
      },
      onConfirm: _confirm,
    );
  }
}
