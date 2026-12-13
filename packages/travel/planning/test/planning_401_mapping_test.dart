import 'package:app_roteiros_api/app_roteiros_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_planning/twogo_planning.dart';
import 'package:twogo_security/twogo_security.dart';

class _MemoryGuestStorage implements GuestJourneyCredentialStorage {
  final Map<String, String> tokens = {};

  @override
  Future<void> saveGuestToken({
    required String journeyId,
    required String guestToken,
  }) async {
    tokens[journeyId] = guestToken;
  }

  @override
  Future<String?> readGuestToken(String journeyId) async => tokens[journeyId];

  @override
  Future<void> clearGuestToken(String journeyId) async {
    tokens.remove(journeyId);
  }

  @override
  Future<void> clearAllGuestTokens() async => tokens.clear();
}

/// Only [claimJourney] is exercised; it always fails with the configured 401.
class _Claim401ApiClient implements PlanningApiClient {
  _Claim401ApiClient(this.body);

  final Object? body;

  @override
  Future<ClaimGuestJourneyResponseDto> claimJourney(
    String id, {
    required String guestToken,
  }) async {
    final options = RequestOptions(path: '/planning-sessions/$id/claim');
    throw DioException(
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: 401,
        data: body,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, Object?> _envelope(String code, String message) => {
  'success': false,
  'code': code,
  'message': message,
  'statusCode': 401,
  'timestamp': '2026-12-06T12:00:00.000Z',
  'path': '/planning-sessions/j-1/claim',
};

Future<PlanningRepositoryImpl> _repoWith(Object? body) async {
  final storage = _MemoryGuestStorage();
  await storage.saveGuestToken(journeyId: 'j-1', guestToken: 'guest-secret');
  return PlanningRepositoryImpl(
    apiClient: _Claim401ApiClient(body),
    credentialStorage: storage,
  );
}

void main() {
  group('PlanningRepositoryImpl 401 mapping (claim)', () {
    test('PLANNING_JOURNEY_EXPIRED envelope -> GuestJourneyExpiredFailure',
        () async {
      final repo = await _repoWith(
        _envelope('PLANNING_JOURNEY_EXPIRED', 'Sessão expirada'),
      );
      final result = await repo.claimJourney('j-1');
      expect(result.exceptionOrNull(), isA<GuestJourneyExpiredFailure>());
    });

    test('PLANNING_JOURNEY_INVALID_TOKEN envelope -> not found (not expired)',
        () async {
      final repo = await _repoWith(
        _envelope('PLANNING_JOURNEY_INVALID_TOKEN', 'Token inválido'),
      );
      final failure = (await repo.claimJourney('j-1')).exceptionOrNull();
      expect(failure, isA<GuestJourneyNotFoundFailure>());
      expect(failure, isNot(isA<GuestJourneyExpiredFailure>()));
    });

    for (final code in [
      'UNAUTHORIZED',
      'AUTH_SESSION_EXPIRED',
      'AUTH_REFRESH_TOKEN_INVALID',
    ]) {
      test('401 $code (user not authenticated) -> PlanningAuthRequiredFailure',
          () async {
        final repo = await _repoWith(_envelope(code, 'Unauthorized'));
        final failure = (await repo.claimJourney('j-1')).exceptionOrNull();
        expect(failure, isA<PlanningAuthRequiredFailure>());
        expect(failure, isNot(isA<GuestJourneyExpiredFailure>()));
        expect(failure!.message, isNot(contains('expirou')));
      });
    }

    test('401 without a parseable envelope -> PlanningAuthRequiredFailure',
        () async {
      for (final body in <Object?>[null, 'Unauthorized', <String, Object?>{}]) {
        final repo = await _repoWith(body);
        final failure = (await repo.claimJourney('j-1')).exceptionOrNull();
        expect(failure, isA<PlanningAuthRequiredFailure>(), reason: '$body');
      }
    });
  });

  group('PlanningClaimBloc on 401', () {
    late _MemoryGuestStorage guestStorage;
    late InMemoryPlanningDraftStorage draftStorage;
    late InMemoryPostAuthIntentStorage intentStorage;

    Future<PlanningClaimBloc> blocWith(Object? body) async {
      guestStorage = _MemoryGuestStorage();
      await guestStorage.saveGuestToken(
        journeyId: 'j-1',
        guestToken: 'guest-secret',
      );
      draftStorage = InMemoryPlanningDraftStorage();
      await draftStorage.saveDraft(
        const PlanningDraft(
          activeJourneyId: 'j-1',
          answersVersion: 1,
          currentStep: 6,
        ),
      );
      intentStorage = InMemoryPostAuthIntentStorage();
      final repo = PlanningRepositoryImpl(
        apiClient: _Claim401ApiClient(body),
        credentialStorage: guestStorage,
      );
      return PlanningClaimBloc(
        claimUseCase: ClaimPlanningJourneyUseCase(repo),
        credentialStorage: guestStorage,
        draftStorage: draftStorage,
        intentStorage: intentStorage,
      );
    }

    test(
        'unauthenticated 401 keeps guest token/draft, saves claim intent and '
        'requests auth', () async {
      final bloc = await blocWith(_envelope('UNAUTHORIZED', 'Unauthorized'));

      bloc.add(
        const ExecutePlanningClaimEvent(journeyId: 'j-1', productId: 'p-1'),
      );
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<PlanningClaimingState>(),
          isA<PlanningClaimAuthRequiredState>(),
        ]),
      );

      expect(await guestStorage.readGuestToken('j-1'), 'guest-secret');
      expect(await draftStorage.readDraft(), isNotNull);
      final intent = await intentStorage.readIntent();
      expect(intent?.type, PostAuthIntentType.claimGuestJourney);
      expect(intent?.journeyId, 'j-1');
      expect(intent?.productId, 'p-1');
      await bloc.close();
    });

    test('real PLANNING_JOURNEY_EXPIRED clears guest token, draft and intent',
        () async {
      final bloc = await blocWith(
        _envelope('PLANNING_JOURNEY_EXPIRED', 'Sessão expirada'),
      );
      await intentStorage.saveIntent(
        PostAuthIntent(
          type: PostAuthIntentType.claimGuestJourney,
          journeyId: 'j-1',
          createdAt: DateTime.now(),
        ),
      );

      bloc.add(const ExecutePlanningClaimEvent(journeyId: 'j-1'));
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<PlanningClaimingState>(),
          isA<PlanningClaimFailedState>(),
        ]),
      );

      final state = bloc.state as PlanningClaimFailedState;
      expect(state.failure, isA<GuestJourneyExpiredFailure>());
      expect(state.canRetry, isFalse);
      expect(await guestStorage.readGuestToken('j-1'), isNull);
      expect(await draftStorage.readDraft(), isNull);
      expect(await intentStorage.readIntent(), isNull);
      await bloc.close();
    });
  });
}
