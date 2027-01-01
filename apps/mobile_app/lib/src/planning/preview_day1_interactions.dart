import 'package:flutter/material.dart';
import 'package:twogo_home/twogo_home.dart';
import 'package:twogo_places/places.dart';
import 'package:twogo_planning/twogo_planning.dart';
import 'package:twogo_session/twogo_session.dart';
import 'package:twogo_trips/trips.dart';

import '../di/app_dependencies.dart';

/// Day-1 preview bridges: Home cover catalog + lodging/detalhes (#18/#19/#TG-178).
class PreviewDay1Interactions {
  PreviewDay1Interactions(this.dependencies);

  final AppDependencies dependencies;

  Future<List<PreviewCoverCatalogEntry>> loadCoverCatalog() async {
    final destinations = await dependencies.homeContentRepository
        .fetchDestinations();
    final fromHome = destinations
        .map(
          (d) => PreviewCoverCatalogEntry(
            name: d.name,
            providerPlaceId: d.providerPlaceId,
            imageUrl: d.resolvedHeroUrl ?? d.resolvedCardUrl,
            assetPath: d.hasLocalHero ? d.heroAssetPath : null,
            assetPackage: d.hasLocalHero
                ? LocalHomeContentRepository.assetPackage
                : null,
          ),
        )
        .toList(growable: true);

    // Remote Home may return image URLs without packaged assets. Merge local
    // destination heroes so Lisboa/Roma/… still resolve when CDN URLs fail.
    try {
      final local = await LocalHomeContentRepository().fetchDestinations();
      for (final d in local) {
        if (!d.hasLocalHero) continue;
        final existingIndex = fromHome.indexWhere(
          (e) =>
              _sameDestinationName(e.name, d.name) ||
              (e.providerPlaceId != null &&
                  d.providerPlaceId != null &&
                  e.providerPlaceId == d.providerPlaceId),
        );
        if (existingIndex >= 0) {
          final existing = fromHome[existingIndex];
          if (existing.assetPath == null || existing.assetPath!.isEmpty) {
            fromHome[existingIndex] = PreviewCoverCatalogEntry(
              name: existing.name,
              providerPlaceId: existing.providerPlaceId ?? d.providerPlaceId,
              imageUrl: existing.imageUrl,
              assetPath: d.heroAssetPath,
              assetPackage: LocalHomeContentRepository.assetPackage,
            );
          }
        } else {
          fromHome.add(
            PreviewCoverCatalogEntry(
              name: d.name,
              providerPlaceId: d.providerPlaceId,
              imageUrl: d.resolvedHeroUrl ?? d.resolvedCardUrl,
              assetPath: d.heroAssetPath,
              assetPackage: LocalHomeContentRepository.assetPackage,
            ),
          );
        }
      }
    } catch (_) {
      // Local merge is best-effort; DestinationThumbCatalog still covers names.
    }

    return List<PreviewCoverCatalogEntry>.unmodifiable(fromHome);
  }

  static bool _sameDestinationName(String a, String b) {
    return a.trim().toLowerCase() == b.trim().toLowerCase();
  }

  Future<AccommodationCandidate?> openAddLodging(
    BuildContext context, {
    required PlanningPreview preview,
  }) async {
    final bias = await _biasFromPreview(preview);
    if (!context.mounted) return null;
    return showAddAccommodationFlow(
      context,
      controls: TripControls(
        repository: dependencies.tripsRepository,
        reloadTrip: () async {},
        searchHotels: dependencies.searchHotelsUseCase,
        getPlaceDetails: dependencies.getPlaceDetailsUseCase,
      ),
      tripId: 'preview-${preview.id}',
      searchHotels: dependencies.searchHotelsUseCase,
      getPlaceDetails: dependencies.getPlaceDetailsUseCase,
      biasLatitude: bias.$1,
      biasLongitude: bias.$2,
      previewOnly: true,
    );
  }

  /// Lista de restaurantes da prévia. A prévia ainda não tem dia de viagem
  /// para `meal-recommendations`, então a busca usa o destino já carregado.
  Future<PlaceSearchResult?> openMealRecommendations(
    BuildContext context, {
    required PlanningVisibleActivity activity,
    required PlanningPreview preview,
  }) async {
    final destination = preview.visibleDays.isEmpty
        ? ''
        : preview.visibleDays.first.destination;
    final period = activity.period?.trim().isNotEmpty == true
        ? activity.period!.trim()
        : activity.title;
    final query = [
      'restaurante',
      period,
      destination,
    ].where((part) => part.trim().isNotEmpty).join(' ');
    final result = await dependencies.searchPlacesUseCase(query);
    final hits = result.fold(
      (value) => value,
      (_) => const <PlaceSearchResult>[],
    );
    if (!context.mounted) return null;
    return showModalBottomSheet<PlaceSearchResult>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, 8),
                  child: Text(
                    'Recomendações',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ),
                if (hits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Nenhuma recomendação nesta resposta.'),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: hits.length,
                      itemBuilder: (context, index) {
                        final hit = hits[index];
                        return ListTile(
                          title: Text(hit.name),
                          subtitle: hit.formattedAddress == null
                              ? null
                              : Text(hit.formattedAddress!),
                          onTap: () => Navigator.of(ctx).pop(hit),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<PlanningPreview> resolveMapPreview(PlanningPreview preview) async {
    final days = <PlanningVisibleDay>[];
    for (final day in preview.visibleDays) {
      final activities = <PlanningVisibleActivity>[];
      for (final activity in day.activities) {
        activities.add(await _resolveActivity(activity, day.destination));
      }
      days.add(
        PlanningVisibleDay(
          dayNumber: day.dayNumber,
          date: day.date,
          destination: day.destination,
          title: day.title,
          description: day.description,
          activities: activities,
        ),
      );
    }
    return PlanningPreview(
      id: preview.id,
      status: preview.status,
      summary: preview.summary,
      policy: preview.policy,
      visibleDays: days,
      lockedDays: preview.lockedDays,
      unlockOffer: preview.unlockOffer,
    );
  }

  Future<PlanningVisibleActivity> _resolveActivity(
    PlanningVisibleActivity activity,
    String destination,
  ) async {
    if (activity.latitude != null && activity.longitude != null) {
      return activity;
    }
    double? latitude;
    double? longitude;
    final placeId = activity.providerPlaceId?.trim() ?? '';
    if (placeId.isNotEmpty) {
      final result = await dependencies.getPlaceDetailsUseCase(placeId);
      final place = result.getOrNull();
      latitude = place?.latitude;
      longitude = place?.longitude;
    }
    if (latitude == null || longitude == null) {
      final query = [
        activity.title,
        activity.location,
        destination,
      ].where((part) => part != null && part.trim().isNotEmpty).join(', ');
      if (query.isNotEmpty) {
        final result = await dependencies.searchPlacesUseCase(query);
        final hits = result.fold(
          (value) => value,
          (_) => const <PlaceSearchResult>[],
        );
        for (final hit in hits) {
          if (!_nameFits(activity.title, hit.name)) continue;
          latitude = hit.latitude;
          longitude = hit.longitude;
          if (latitude != null && longitude != null) break;
        }
      }
    }
    if (latitude == null || longitude == null) return activity;
    return PlanningVisibleActivity(
      title: activity.title,
      description: activity.description,
      category: activity.category,
      period: activity.period,
      timeLabel: activity.timeLabel,
      duration: activity.duration,
      cost: activity.cost,
      order: activity.order,
      location: activity.location,
      latitude: latitude,
      longitude: longitude,
      providerPlaceId: activity.providerPlaceId,
      imageUrl: activity.imageUrl,
      reservationUrl: activity.reservationUrl,
      ticketUrl: activity.ticketUrl,
      sourceType: activity.sourceType,
      sourceId: activity.sourceId,
    );
  }

  static bool _nameFits(String expected, String actual) {
    final left = expected.trim().toLowerCase();
    final right = actual.trim().toLowerCase();
    if (left.isEmpty || right.isEmpty) return false;
    return left == right || left.contains(right) || right.contains(left);
  }

  /// Opens meal-slot sheet, placed-item sheet → full page, matching #18 variants.
  Future<void> openActivityDetails(
    BuildContext context, {
    required PlanningVisibleActivity activity,
    ValueChanged<Uri>? onOpenUrl,
  }) async {
    final data = _viewDataFromActivity(activity);
    if (!context.mounted) return;

    if (data.isMealSlot) {
      await PlaceDetailsSheet.show(
        context,
        data: data,
        onOpenUrl: onOpenUrl,
        onShowSuggestions: () => Navigator.of(context).maybePop(),
      );
      return;
    }

    await PlaceDetailsSheet.show(
      context,
      data: data,
      onOpenUrl: onOpenUrl,
      onShowDetails: () async {
        if (!context.mounted) return;
        await PlaceDetailsPage.open<void>(
          context,
          data: data,
          onOpenUrl: onOpenUrl,
          onSelect: () => Navigator.of(context).maybePop(),
        );
      },
    );
  }

  static PlaceDetailsViewData _viewDataFromActivity(
    PlanningVisibleActivity activity,
  ) {
    final category = _mapCategory(activity.category);
    final mealSlot = _isPreviewMealSlot(activity);
    final kind = mealSlot
        ? PlaceDetailsKind.mealSlot
        : (activity.isMeal
              ? PlaceDetailsKind.restaurant
              : (category == ItineraryCategory.touristAttraction ||
                        category == ItineraryCategory.museum ||
                        category == ItineraryCategory.park ||
                        category == ItineraryCategory.paidActivity ||
                        category == ItineraryCategory.freeActivity
                    ? PlaceDetailsKind.attraction
                    : PlaceDetailsKind.other));

    final photos = <String>[];
    final image = activity.imageUrl?.trim();
    if (image != null && image.isNotEmpty) photos.add(image);

    final mapsUri = (activity.latitude != null && activity.longitude != null)
        ? PlanningTimelineItem.mapUrl(
            latitude: activity.latitude,
            longitude: activity.longitude,
          )
        : null;

    return PlaceDetailsViewData(
      displayName: activity.title,
      description: activity.description,
      address: activity.location,
      latitude: activity.latitude,
      longitude: activity.longitude,
      mapsUri: mapsUri,
      ticketUri: activity.ticketUrl,
      websiteUri: activity.reservationUrl ?? activity.ticketUrl,
      photoUrls: photos,
      timeLabel: activity.timeLabel,
      period: activity.period,
      durationMinutes: activity.duration,
      recommendedDurationMinutes: activity.duration,
      category: category,
      kind: kind,
      mode: mealSlot ? PlaceDetailsMode.edit : PlaceDetailsMode.pick,
      imageUrl: photos.isNotEmpty ? photos.first : null,
      priceLevelDisplay: activity.cost <= 0
          ? null
          : PlanningTimelineItem.costLabel(activity.cost),
    );
  }

  /// Generic meal period without a concrete place → Modal / Modal-1.
  static bool _isPreviewMealSlot(PlanningVisibleActivity activity) {
    if (!activity.isMeal) return false;
    final hasPlace = activity.providerPlaceId?.trim().isNotEmpty ?? false;
    if (hasPlace) return false;
    final title = activity.title.trim().toLowerCase();
    const slots = {
      'café da manhã',
      'cafe da manha',
      'almoço',
      'almoco',
      'jantar',
      'lanche',
      'pausa',
    };
    if (slots.contains(title)) {
      return (activity.description?.trim() ?? '').isEmpty;
    }
    final desc = activity.description?.trim() ?? '';
    return desc.isEmpty &&
        activity.latitude == null &&
        activity.imageUrl == null;
  }

  static ItineraryCategory _mapCategory(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'MUSEUM':
        return ItineraryCategory.museum;
      case 'RESTAURANT':
        return ItineraryCategory.restaurant;
      case 'CAFE':
        return ItineraryCategory.cafe;
      case 'BAR':
        return ItineraryCategory.bar;
      case 'BEACH':
        return ItineraryCategory.beach;
      case 'PARK':
        return ItineraryCategory.park;
      case 'SHOPPING':
        return ItineraryCategory.shopping;
      case 'EXPERIENCE':
        return ItineraryCategory.experience;
      case 'TRANSPORT':
        return ItineraryCategory.transport;
      case 'EVENT':
        return ItineraryCategory.event;
      case 'NIGHTLIFE':
        return ItineraryCategory.nightlife;
      case 'FREE_ACTIVITY':
        return ItineraryCategory.freeActivity;
      case 'PAID_ACTIVITY':
        return ItineraryCategory.paidActivity;
      case 'TOURIST_ATTRACTION':
      default:
        return ItineraryCategory.touristAttraction;
    }
  }

  /// Prefer activity coords; else resolve first destination `providerPlaceId`
  /// via Places details so hotel autocomplete is biased to the trip city
  /// (without bias, Core/Google returns unrelated CA/MX hits).
  Future<(double?, double?)> _biasFromPreview(PlanningPreview preview) async {
    for (final day in preview.visibleDays) {
      for (final activity in day.activities) {
        if (activity.latitude != null && activity.longitude != null) {
          return (activity.latitude, activity.longitude);
        }
      }
    }

    final placeId = _firstDestinationPlaceId(preview);
    if (placeId == null) return (null, null);

    final result = await dependencies.getPlaceDetailsUseCase(placeId);
    final place = result.getOrNull();
    if (place?.latitude != null && place?.longitude != null) {
      return (place!.latitude, place.longitude);
    }
    return (null, null);
  }

  /// Preview has no trip item yet. The chosen place stays on this screen
  /// until the itinerary is claimed.
  Future<PlanningVisibleActivity?> insertPreviewActivity(
    BuildContext context, {
    required PlanningVisibleDay day,
    required int order,
  }) async {
    final chosen = await showModalBottomSheet<PlaceSearchResult>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _PreviewInsertSheet(
          destinationHint: day.destination,
          search: (query) async {
            final result = await dependencies.searchPlacesUseCase(query);
            return result.getOrNull() ?? const <PlaceSearchResult>[];
          },
        );
      },
    );
    if (chosen == null) return null;
    return PlanningVisibleActivity(
      title: chosen.name,
      description: chosen.formattedAddress,
      category: 'TOURIST_ATTRACTION',
      cost: 0,
      order: order,
      location: chosen.formattedAddress,
      latitude: chosen.latitude,
      longitude: chosen.longitude,
      providerPlaceId: chosen.providerPlaceId,
      imageUrl: chosen.iconUrl,
      sourceType: 'MANUAL',
      sourceId: 'preview-insert-$order-${chosen.providerPlaceId}',
    );
  }

  static String? _firstDestinationPlaceId(PlanningPreview preview) {
    final destinations = preview.summary.destinations;
    if (destinations.isEmpty) return null;
    final first = destinations.first;
    if (first is! Map) return null;
    for (final key in ['providerPlaceId', 'placeId']) {
      final raw = first[key]?.toString().trim();
      if (raw != null && raw.isNotEmpty) return raw;
    }
    return null;
  }
}

/// Prévia do convidado com hospedagem, refeição e mapa da sessão atual.
class GuestPlanningPreviewHost extends StatefulWidget {
  const GuestPlanningPreviewHost({
    super.key,
    required this.journeyId,
    required this.bloc,
    required this.dependencies,
    required this.onShare,
    required this.onUnlockRequested,
    this.onBack,
  });

  final String journeyId;
  final PlanningPreviewBloc bloc;
  final AppDependencies dependencies;
  final VoidCallback onShare;
  final void Function(String journeyId, String? productId) onUnlockRequested;
  final VoidCallback? onBack;

  @override
  State<GuestPlanningPreviewHost> createState() =>
      _GuestPlanningPreviewHostState();
}

class _GuestPlanningPreviewHostState extends State<GuestPlanningPreviewHost> {
  AccommodationCandidate? _lodging;
  final Map<String, PlanningVisibleActivity> _meals = {};

  @override
  Widget build(BuildContext context) {
    final interactions = PreviewDay1Interactions(widget.dependencies);
    return PlanningPreviewPage(
      journeyId: widget.journeyId,
      bloc: widget.bloc,
      accountLinked:
          widget.dependencies.sessionCubit.state.status ==
          SessionStatus.authenticated,
      loadCoverCatalog: interactions.loadCoverCatalog,
      lodgingTitle: _lodging?.name,
      lodgingAddress: _lodging?.address,
      mealOverrides: _meals,
      resolveMapPreview: interactions.resolveMapPreview,
      onAddLodging: () async {
        final current = widget.bloc.state;
        if (current is! PlanningPreviewLoadedState) return;
        final chosen = await interactions.openAddLodging(
          context,
          preview: current.preview,
        );
        if (chosen == null || !mounted) return;
        setState(() => _lodging = chosen);
      },
      onActivityTap: (activity) {
        interactions.openActivityDetails(context, activity: activity);
      },
      onMealRecommendationsTap: (activity) async {
        final current = widget.bloc.state;
        if (current is! PlanningPreviewLoadedState) return;
        final chosen = await interactions.openMealRecommendations(
          context,
          activity: activity,
          preview: current.preview,
        );
        if (chosen == null || !mounted) return;
        final dayNumber = current.selectedDayNumber;
        setState(() {
          _meals['$dayNumber:${activity.order}'] = PlanningVisibleActivity(
            title: chosen.name,
            description: activity.description,
            category: activity.category,
            period: activity.period,
            timeLabel: activity.timeLabel,
            duration: activity.duration,
            cost: activity.cost,
            order: activity.order,
            location: chosen.formattedAddress,
            latitude: chosen.latitude,
            longitude: chosen.longitude,
            providerPlaceId: chosen.providerPlaceId,
            imageUrl: activity.imageUrl,
            reservationUrl: activity.reservationUrl,
            ticketUrl: activity.ticketUrl,
            sourceType: activity.sourceType,
            sourceId: activity.sourceId,
          );
        });
      },
      onItemMenuTap: (activity) {
        interactions.openActivityDetails(context, activity: activity);
      },
      onInsertActivity: (day, order) =>
          interactions.insertPreviewActivity(context, day: day, order: order),
      onShare: widget.onShare,
      onUnlockRequested: widget.onUnlockRequested,
      onBack: widget.onBack,
    );
  }
}

class _PreviewInsertSheet extends StatefulWidget {
  const _PreviewInsertSheet({required this.search, this.destinationHint});

  final Future<List<PlaceSearchResult>> Function(String query) search;
  final String? destinationHint;

  @override
  State<_PreviewInsertSheet> createState() => _PreviewInsertSheetState();
}

class _PreviewInsertSheetState extends State<_PreviewInsertSheet> {
  final _controller = TextEditingController();
  var _loading = false;
  List<PlaceSearchResult> _results = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final hint = widget.destinationHint?.trim() ?? '';
    final query = [
      _controller.text.trim(),
      if (hint.isNotEmpty) hint,
    ].where((part) => part.isNotEmpty).join(' ');
    if (query.isEmpty) return;
    setState(() => _loading = true);
    final results = await widget.search(query);
    if (!mounted) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Inserir nova atividade',
            ),
            onSubmitted: (_) => _run(),
          ),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          SizedBox(
            height: 240,
            child: ListView(
              children: [
                for (final place in _results)
                  ListTile(
                    title: Text(place.name),
                    subtitle: place.formattedAddress == null
                        ? null
                        : Text(place.formattedAddress!),
                    onTap: () => Navigator.of(context).pop(place),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
