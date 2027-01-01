import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:twogo_home/twogo_home.dart';
import 'package:twogo_planning/twogo_planning.dart';

import '../di/app_dependencies.dart';

/// Owns one wizard bloc for the lifetime of `/planning/wizard`.
///
/// The route builder used to create a new bloc on every rebuild. Back then
/// restored the draft step and the questionnaire opened again.
class PlanningWizardRoutePage extends StatefulWidget {
  const PlanningWizardRoutePage({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<PlanningWizardRoutePage> createState() =>
      _PlanningWizardRoutePageState();
}

class _PlanningWizardRoutePageState extends State<PlanningWizardRoutePage> {
  late final PlanningWizardBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = widget.dependencies.createPlanningWizardBloc();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _leaveWizard() {
    // `/planning/wizard` is pushed on the root navigator while the shell
    // location can stay `/app/home`. `go('/app/home')` is then a no-op and
    // the questionnaire stays on screen.
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/app/home');
  }

  Future<List<PlanningHighlightedDestination>> _loadHighlighted() async {
    final destinations = await widget.dependencies.homeContentRepository
        .fetchDestinations();
    widget.dependencies.homeCubit.applyDestinations(destinations);
    return [
      for (final destination in destinations)
        PlanningHighlightedDestination(
          name: destination.name,
          country: destination.country,
          providerPlaceId: destination.providerPlaceId,
          imageUrl: destination.stripImageUrl,
          fallbackImageUrl: destination.resolvedHeroUrl,
          assetPath: destination.stripAssetPath,
          assetPackage: destination.stripAssetPath == null
              ? null
              : LocalHomeContentRepository.assetPackage,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PlanningWizardPage(
      bloc: _bloc,
      searchPlacesUseCase: widget.dependencies.searchPlacesUseCase,
      loadHighlightedDestinations: _loadHighlighted,
      onExit: _leaveWizard,
      onReadyToGenerate: (journeyId) {
        context.go('/planning/generation/$journeyId');
      },
    );
  }
}
