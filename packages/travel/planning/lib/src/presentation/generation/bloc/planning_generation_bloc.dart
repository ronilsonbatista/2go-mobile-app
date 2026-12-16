import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:twogo_core/twogo_core.dart';
import '../../../application/get_planning_generation_status_use_case.dart';
import '../../../application/start_planning_generation_use_case.dart';
import '../../../domain/models/guest_journey_status.dart';
import '../../../domain/models/planning_generation_status.dart';
import 'planning_generation_event.dart';
import 'planning_generation_state.dart';

class PlanningGenerationBloc
    extends Bloc<PlanningGenerationEvent, PlanningGenerationState> {
  static const Duration _initialPollDelay = Duration(seconds: 2);
  static const int _maxPollDelaySeconds = 30;

  final StartPlanningGenerationUseCase _startGenerationUseCase;
  final GetPlanningGenerationStatusUseCase _getStatusUseCase;
  Timer? _pollingTimer;
  bool _pollingActive = false;
  Duration _pollDelay = _initialPollDelay;
  String? _pollingJourneyId;

  @visibleForTesting
  Duration? scheduledPollDelay;

  @visibleForTesting
  bool get isPolling => _pollingActive;

  PlanningGenerationBloc({
    required StartPlanningGenerationUseCase startGenerationUseCase,
    required GetPlanningGenerationStatusUseCase getStatusUseCase,
    PlanningGenerationState initialState = const PlanningGenerationState(),
  }) : _startGenerationUseCase = startGenerationUseCase,
       _getStatusUseCase = getStatusUseCase,
       super(initialState) {
    on<StartGenerationEvent>(_onStartGeneration);
    on<CheckGenerationStatusEvent>(_onCheckStatus);
    on<RetryGenerationEvent>(_onRetry);
    on<AppLifecycleStateChangedEvent>(_onAppLifecycleChanged);
  }

  Future<void> _onStartGeneration(
    StartGenerationEvent event,
    Emitter<PlanningGenerationState> emit,
  ) async {
    emit(
      state.copyWith(
        journeyId: event.journeyId,
        status: PlanningGenerationPageStatus.starting,
        errorMessage: null,
      ),
    );

    final result = await _startGenerationUseCase(event.journeyId);

    result.fold(
      (PlanningGenerationStatus genStatus) {
        emit(
          state.copyWith(
            generationStatus: genStatus,
            status: _mapStatusToPageState(genStatus.status),
          ),
        );
        if (_shouldKeepPolling(genStatus)) {
          _startPolling(event.journeyId);
        } else {
          _stopPolling();
        }
      },
      (AppFailure failure) {
        if (_isClientPayloadFailure(failure)) {
          _stopPolling();
          emit(
            state.copyWith(
              status: PlanningGenerationPageStatus.failed,
              errorMessage: failure.message.isNotEmpty
                  ? failure.message
                  : 'Não foi possível gerar o roteiro. Revise os dados e tente novamente.',
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: PlanningGenerationPageStatus.temporaryNetworkFailure,
            errorMessage: 'Conexão instável. Tentando reconectar...',
          ),
        );
        _startPolling(event.journeyId);
      },
    );
  }

  Future<void> _onCheckStatus(
    CheckGenerationStatusEvent event,
    Emitter<PlanningGenerationState> emit,
  ) async {
    final result = await _getStatusUseCase(event.journeyId);

    result.fold(
      (PlanningGenerationStatus genStatus) {
        final pageStatus = _mapStatusToPageState(genStatus.status);
        emit(
          state.copyWith(
            generationStatus: genStatus,
            status: pageStatus,
            errorMessage: genStatus.isFailed
                ? friendlyGenerationFailureMessage(
                    genStatus.generationErrorCode,
                  )
                : null,
          ),
        );

        if (!_shouldKeepPolling(genStatus)) {
          _stopPolling();
        }
      },
      (AppFailure failure) {
        emit(
          state.copyWith(
            status: PlanningGenerationPageStatus.temporaryNetworkFailure,
            errorMessage: 'Verificando conexão...',
          ),
        );
      },
    );

    if (_pollingActive) {
      _bumpPollDelay();
      _armPollTimer();
    }
  }

  Future<void> _onRetry(
    RetryGenerationEvent event,
    Emitter<PlanningGenerationState> emit,
  ) async {
    if (state.journeyId.isNotEmpty) {
      add(StartGenerationEvent(state.journeyId));
    }
  }

  void _onAppLifecycleChanged(
    AppLifecycleStateChangedEvent event,
    Emitter<PlanningGenerationState> emit,
  ) {
    if (event.state == AppLifecycleState.paused ||
        event.state == AppLifecycleState.detached) {
      _stopPolling();
    } else if (event.state == AppLifecycleState.resumed &&
        state.journeyId.isNotEmpty &&
        state.status != PlanningGenerationPageStatus.previewReady &&
        state.status != PlanningGenerationPageStatus.failed) {
      _startPolling(state.journeyId);
      add(CheckGenerationStatusEvent(state.journeyId));
    }
  }

  bool _shouldKeepPolling(PlanningGenerationStatus genStatus) {
    if (genStatus.isPreviewReady || genStatus.isFailed) return false;
    if (genStatus.status == GuestJourneyStatus.expired) return false;
    return true;
  }

  /// 4xx payload / incomplete answers — stop polling; show friendly failure.
  static bool _isClientPayloadFailure(AppFailure failure) {
    final status = failure.statusCode;
    if (status == 400 || status == 422) return true;
    final code = failure.code ?? '';
    return code.startsWith('PLANNING_INVALID') ||
        code == 'PLANNING_INCOMPLETE' ||
        code == 'PLANNING_JOURNEY_LOCKED';
  }

  void _startPolling(String journeyId) {
    _pollingActive = true;
    _pollingJourneyId = journeyId;
    _pollDelay = _initialPollDelay;
    _armPollTimer();
  }

  void _armPollTimer() {
    _pollingTimer?.cancel();
    final journeyId = _pollingJourneyId;
    if (!_pollingActive || journeyId == null || isClosed) {
      scheduledPollDelay = null;
      return;
    }

    final delay = _pollDelay;
    scheduledPollDelay = delay;
    _pollingTimer = Timer(delay, () {
      if (!isClosed && _pollingActive) {
        add(CheckGenerationStatusEvent(journeyId));
      }
    });
  }

  void _bumpPollDelay() {
    final nextSeconds = (_pollDelay.inSeconds * 2).clamp(
      2,
      _maxPollDelaySeconds,
    );
    _pollDelay = Duration(seconds: nextSeconds);
  }

  void _stopPolling() {
    _pollingActive = false;
    _pollingJourneyId = null;
    _pollDelay = _initialPollDelay;
    scheduledPollDelay = null;
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  /// Core failure codes such as `OPENAI_ERROR` stay off the generation screen.
  static String friendlyGenerationFailureMessage(String? codeOrMessage) {
    const friendly =
        'Ocorreu uma instabilidade no serviço de Inteligência Artificial. Por favor, tente novamente.';
    final text = codeOrMessage?.trim() ?? '';
    if (text.isEmpty) return friendly;
    final technicalCode = RegExp(r'^[A-Z][A-Z0-9_]+$');
    if (technicalCode.hasMatch(text)) return friendly;
    return text;
  }

  PlanningGenerationPageStatus _mapStatusToPageState(
    GuestJourneyStatus status,
  ) {
    switch (status) {
      case GuestJourneyStatus.generating:
      case GuestJourneyStatus.unknown:
        return PlanningGenerationPageStatus.generating;
      case GuestJourneyStatus.previewReady:
        return PlanningGenerationPageStatus.previewReady;
      case GuestJourneyStatus.failed:
        return PlanningGenerationPageStatus.failed;
      case GuestJourneyStatus.expired:
        return PlanningGenerationPageStatus.expired;
      default:
        return PlanningGenerationPageStatus.generating;
    }
  }

  @override
  Future<void> close() {
    _stopPolling();
    return super.close();
  }
}
