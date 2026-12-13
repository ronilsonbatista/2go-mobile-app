import 'dart:developer' as developer;

import 'package:app_roteiros_api/app_roteiros_api.dart';
import 'package:dio/dio.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_security/twogo_security.dart';
import '../../domain/failures/planning_failures.dart';
import '../../domain/models/claim_journey_result.dart';
import '../../domain/models/guest_journey.dart';
import '../../domain/models/planning_activity_window.dart';
import '../../domain/models/planning_destination.dart';
import '../../domain/models/planning_generation_status.dart';
import '../../domain/models/planning_interest.dart';
import '../../domain/models/planning_preview.dart';
import '../../domain/models/planning_travelers.dart';
import '../../domain/repositories/planning_repository.dart';
import '../planning_mapper.dart';

class PlanningRepositoryImpl implements PlanningRepository {
  final PlanningApiClient _apiClient;
  final GuestJourneyCredentialStorage _credentialStorage;

  PlanningRepositoryImpl({
    required PlanningApiClient apiClient,
    required GuestJourneyCredentialStorage credentialStorage,
  }) : _apiClient = apiClient,
       _credentialStorage = credentialStorage;

  @override
  Future<Result<CreatedGuestJourneyResult>> createJourney({
    int? answersVersion,
    int? initialStep,
  }) async {
    try {
      final response = await _apiClient.createSession(
        CreatePlanningSessionDto(
          answersVersion: answersVersion,
          initialStep: initialStep,
        ),
      );
      return Result.success(PlanningMapper.toCreatedResult(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<GuestJourney>> getJourney(String journeyId) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.getSession(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<GuestJourney>> updateJourney({
    required String journeyId,
    int? currentStep,
    List<PlanningDestination>? destinations,
    PlanningTravelers? travelers,
    List<PlanningInterest>? interests,
    PlanningActivityWindow? activityWindow,
    String? budgetLevel,
    String? travelStyle,
  }) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final dto = UpdatePlanningSessionDto(
        currentStep: currentStep,
        destinations: destinations
            ?.map((d) => PlanningMapper.destinationToDto(d))
            .toList(),
        travelers: travelers != null
            ? PlanningMapper.travelersToDto(travelers)
            : null,
        interests: interests?.map((e) => e.toRaw()).toList(),
        activityWindow: activityWindow != null
            ? PlanningMapper.activityWindowToDto(activityWindow)
            : null,
        budgetLevel: budgetLevel,
        travelStyle: travelStyle,
      );

      final response = await _apiClient.updateProgress(
        journeyId,
        dto,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<GuestJourney>> finalizeJourney(String journeyId) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.finalizeQuestionnaire(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<PlanningGenerationStatus>> startGeneration(
    String journeyId,
  ) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.startGeneration(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toGenerationStatusDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<PlanningGenerationStatus>> getGenerationStatus(
    String journeyId,
  ) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.getGenerationStatus(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toGenerationStatusDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<PlanningPreview>> getPreview(String journeyId) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.getPreview(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toPreviewDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  @override
  Future<Result<ClaimJourneyResult>> claimJourney(String journeyId) async {
    final token = await _credentialStorage.readGuestToken(journeyId);
    if (token == null || token.isEmpty) {
      return Result.failure(const MissingGuestJourneyCredentialFailure());
    }

    try {
      final response = await _apiClient.claimJourney(
        journeyId,
        guestToken: token,
      );
      return Result.success(PlanningMapper.toClaimJourneyDomain(response));
    } catch (e) {
      return Result.failure(_mapError(e));
    }
  }

  static const _friendlyClientError =
      'Não foi possível gerar o roteiro. Revise os dados e tente novamente.';
  static const _friendlyNetworkError =
      'Não foi possível concluir. Verifique a conexão e tente novamente.';

  AppFailure _mapError(Object error) {
    if (error is DioException) {
      _logDioFailure(error);
      final status = error.response?.statusCode;
      final data = error.response?.data;
      if (data is Map) {
        final code = _asPlainString(data['code']);
        final message =
            _asPlainString(data['message']) ?? _friendlyClientError;

        switch (code) {
          case 'PLANNING_JOURNEY_NOT_FOUND':
          case 'PLANNING_JOURNEY_INVALID_TOKEN':
            return const GuestJourneyNotFoundFailure();
          case 'PLANNING_JOURNEY_EXPIRED':
            return const GuestJourneyExpiredFailure();
          case 'PLANNING_JOURNEY_LOCKED':
            return const GuestJourneyLockedFailure();
          case 'PLANNING_JOURNEY_ALREADY_CLAIMED':
          case 'PLANNING_JOURNEY_NOT_CLAIMABLE':
          case 'PLANNING_INCOMPLETE':
            return PlanningIncompleteFailure(message);
          case 'PLANNING_INVALID_DESTINATIONS':
          case 'PLANNING_INVALID_TRAVELERS':
          case 'PLANNING_INVALID_ACTIVITY_WINDOW':
          case 'PLANNING_INVALID_DATA':
          case 'PLANNING_INVALID_INTERESTS':
          case 'PLANNING_INVALID_BUDGET':
            return InvalidPlanningDataFailure(message);
        }
      }

      // Never surface Dio's validateStatus dump to the UI.
      if (status == 400 || status == 422) {
        return const InvalidPlanningDataFailure(_friendlyClientError);
      }
      if (status == 401) {
        // Only the Core envelope code PLANNING_JOURNEY_EXPIRED (handled above)
        // means the guest journey expired. Any other 401 is a user-auth issue.
        return const PlanningAuthRequiredFailure();
      }
      if (status == 404) {
        return const GuestJourneyNotFoundFailure();
      }
      return const UnknownPlanningFailure(_friendlyNetworkError);
    }
    developer.log(
      'planning non-Dio failure: $error',
      name: 'PlanningRepository',
    );
    return const UnknownPlanningFailure(_friendlyNetworkError);
  }

  static void _logDioFailure(DioException error) {
    final req = error.requestOptions;
    developer.log(
      'planning API ${req.method} ${req.uri} → ${error.response?.statusCode}\n'
      'request body: ${req.data}\n'
      'response body: ${error.response?.data}',
      name: 'PlanningRepository',
      error: error,
    );
  }

  /// Core sometimes returns `message` as a List of validation strings.
  /// Casting that to `String?` crashed finalize and left Continuar spinning.
  static String? _asPlainString(Object? value) {
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is List) {
      final parts = value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.isEmpty) return null;
      return parts.join(' ');
    }
    final fallback = value.toString().trim();
    return fallback.isEmpty ? null : fallback;
  }
}
