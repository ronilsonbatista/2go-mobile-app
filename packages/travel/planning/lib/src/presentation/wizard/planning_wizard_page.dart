import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_places/places.dart';
import '../../domain/models/planning_highlighted_destination.dart';
import '../bloc/planning_wizard_bloc.dart';
import '../bloc/planning_wizard_event.dart';
import '../bloc/planning_wizard_state.dart';
import 'planning_wizard_scaffold.dart';
import 'widgets/activity_hours_step_content.dart';
import 'widgets/budget_step_content.dart';
import 'widgets/destinations_step_content.dart';
import 'widgets/interests_step_content.dart';
import 'form_course_tokens.dart';
import 'widgets/planning_confirmation_sheet.dart';
import 'widgets/review_step_content.dart';
import 'widgets/travelers_step_content.dart';

class PlanningWizardPage extends StatelessWidget {
  final PlanningWizardBloc? bloc;
  final SearchPlacesUseCase? searchPlacesUseCase;
  final Future<List<PlanningHighlightedDestination>> Function()?
  loadHighlightedDestinations;
  final VoidCallback? onExit;
  final ValueChanged<String>? onReadyToGenerate;

  const PlanningWizardPage({
    super.key,
    this.bloc,
    this.searchPlacesUseCase,
    this.loadHighlightedDestinations,
    this.onExit,
    this.onReadyToGenerate,
  });

  static const List<String> _stepTitles = [
    'Para onde você quer viajar?',
    'Quem vai?',
    'Selecione os interesses que combinam com você.',
    'Defina o horário das atividades',
    'Qual o estilo da viagem?',
    'Tudo pronto para criarmos seu roteiro?',
  ];

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider.value(
        value: bloc!,
        child: _PlanningWizardView(
          searchPlacesUseCase: searchPlacesUseCase,
          loadHighlightedDestinations: loadHighlightedDestinations,
          onExit: onExit,
          onReadyToGenerate: onReadyToGenerate,
        ),
      );
    }
    return _PlanningWizardView(
      searchPlacesUseCase: searchPlacesUseCase,
      loadHighlightedDestinations: loadHighlightedDestinations,
      onExit: onExit,
      onReadyToGenerate: onReadyToGenerate,
    );
  }
}

class _PlanningWizardView extends StatefulWidget {
  final SearchPlacesUseCase? searchPlacesUseCase;
  final Future<List<PlanningHighlightedDestination>> Function()?
  loadHighlightedDestinations;
  final VoidCallback? onExit;
  final ValueChanged<String>? onReadyToGenerate;

  const _PlanningWizardView({
    this.searchPlacesUseCase,
    this.loadHighlightedDestinations,
    this.onExit,
    this.onReadyToGenerate,
  });

  @override
  State<_PlanningWizardView> createState() => _PlanningWizardViewState();
}

class _PlanningWizardViewState extends State<_PlanningWizardView> {
  List<PlanningHighlightedDestination> _highlighted = const [];
  var _datePickerOpen = false;
  var _exited = false;

  @override
  void initState() {
    super.initState();
    _loadHighlighted();
  }

  Future<void> _loadHighlighted() async {
    final load = widget.loadHighlightedDestinations;
    if (load == null) return;
    try {
      final items = await load();
      if (!mounted) return;
      setState(() => _highlighted = items);
    } catch (_) {
      // The strip stays hidden when the Home list cannot be read.
    }
  }

  Future<void> _handleFinalizeConfirmation(BuildContext context) async {
    final confirmed = await PlanningConfirmationSheet.show(context);
    if (confirmed == true && context.mounted) {
      context.read<PlanningWizardBloc>().add(const FinalizeWizardEvent());
    }
  }

  void _showFriendlyToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: FormCourseTokens.ink,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlanningWizardBloc, PlanningWizardState>(
      listener: (context, state) {
        if (state.status == PlanningWizardStatus.exit && !_exited) {
          _exited = true;
          if (widget.onExit != null) {
            widget.onExit!();
          } else {
            Navigator.of(context).maybePop();
          }
        }

        if (state.status == PlanningWizardStatus.finalized) {
          final journeyId = state.journey?.id ?? state.draft?.activeJourneyId;
          if (journeyId != null && journeyId.isNotEmpty) {
            // confirm → Gerando (animate) → preview/pay. Never toast success.
            if (widget.onReadyToGenerate != null) {
              widget.onReadyToGenerate!(journeyId);
            }
          } else if (state.errorMessage != null) {
            _showFriendlyToast(context, state.errorMessage!);
          }
        }

        if (state.status == PlanningWizardStatus.failure &&
            state.errorMessage != null) {
          // Friendly toast on save/finalize/generate failure — never red Dio dump.
          _showFriendlyToast(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        if (state.status == PlanningWizardStatus.loading) {
          return const Scaffold(body: Center(child: TwoGoLoadingIndicator()));
        }

        final stepIndex = (state.currentStep - 1).clamp(0, 5);
        final title = PlanningWizardPage._stepTitles[stepIndex];

        Widget stepBody;
        switch (state.currentStep) {
          case 1:
            stepBody = DestinationsStepContent(
              destinations: state.destinations,
              searchPlacesUseCase: widget.searchPlacesUseCase,
              highlightedDestinations: _highlighted,
              onDestinationChanged: (dest) {
                context.read<PlanningWizardBloc>().add(
                  UpdateDestinationAtEvent(dest.order, dest),
                );
              },
              onAddDestination: () {
                context.read<PlanningWizardBloc>().add(
                  const AddDestinationEvent(),
                );
              },
              onRemoveDestination: (idx) {
                context.read<PlanningWizardBloc>().add(
                  RemoveDestinationEvent(idx),
                );
              },
              onDatePickerChanged: (open) {
                if (_datePickerOpen == open) return;
                setState(() => _datePickerOpen = open);
              },
            );
            break;
          case 2:
            stepBody = TravelersStepContent(
              travelers: state.travelers,
              onChanged: (updated) {
                context.read<PlanningWizardBloc>().add(
                  UpdateTravelersEvent(updated),
                );
              },
            );
            break;
          case 3:
            stepBody = InterestsStepContent(
              selectedInterests: state.interests,
              onToggleInterest: (interest) {
                context.read<PlanningWizardBloc>().add(
                  ToggleInterestEvent(interest),
                );
              },
            );
            break;
          case 4:
            stepBody = ActivityHoursStepContent(
              activityWindow: state.activityWindow,
              onChanged: (updated) {
                context.read<PlanningWizardBloc>().add(
                  UpdateActivityWindowEvent(updated),
                );
              },
            );
            break;
          case 5:
            stepBody = BudgetStepContent(
              selectedBudgetLevel: state.budgetLevel,
              onSelectBudgetLevel: (level) {
                context.read<PlanningWizardBloc>().add(
                  SelectBudgetLevelEvent(level),
                );
              },
            );
            break;
          case 6:
          default:
            stepBody = ReviewStepContent(
              destinations: state.destinations,
              travelers: state.travelers,
              interests: state.interests,
              activityWindow: state.activityWindow,
              budgetLevel: state.budgetLevel,
              onEditSection: (targetStep) {
                context.read<PlanningWizardBloc>().add(
                  EditSectionEvent(targetStep),
                );
              },
            );
            break;
        }

        return PlanningWizardScaffold(
          currentStep: state.currentStep,
          totalSteps: state.totalSteps,
          title: title,
          isSubmitting: state.status == PlanningWizardStatus.submitting,
          isButtonEnabled: state.isCurrentStepValid,
          buttonText: state.status == PlanningWizardStatus.failure
              ? 'Tentar novamente'
              : 'Continuar',
          onBack: () {
            context.read<PlanningWizardBloc>().add(const PreviousStepEvent());
          },
          onNext: () {
            if (state.currentStep == 6 &&
                state.status != PlanningWizardStatus.failure) {
              _handleFinalizeConfirmation(context);
            } else {
              context.read<PlanningWizardBloc>().add(const NextStepEvent());
            }
          },
          showFooter:
              state.currentStep != 1 ||
              (!_datePickerOpen &&
                  state.destinations.any((d) => d.name.trim().isNotEmpty)),
          body: stepBody,
        );
      },
    );
  }
}
