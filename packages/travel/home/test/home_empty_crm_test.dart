import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_home/twogo_home.dart';
import 'package:twogo_security/twogo_security.dart';
import 'package:twogo_session/twogo_session.dart';

class _MemoryTokenStorage implements TokenStorage {
  AuthTokens? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async => _tokens = tokens;
}

class _Repo implements HomeContentRepository {
  @override
  Future<List<HomeDestination>> fetchDestinations() async => const [
        HomeDestination(
          id: 'rio',
          name: 'Rio de Janeiro',
          country: 'Brasil',
        ),
      ];

  @override
  Future<HomeProfile> resolveProfile({
    required bool isAuthenticated,
    String? userId,
  }) async =>
      HomeProfile.authenticated(displayName: 'Gustavo Vieira');

  @override
  Future<HomeCrmSnapshot> fetchCrmSnapshot({
    required bool isAuthenticated,
    String? userId,
  }) async =>
      const HomeCrmSnapshot(
        expiredTrips: [
          HomeExpiredTrip(
            id: 'trip-exp',
            destination: 'Lisboa',
            dayCount: 7,
          ),
        ],
      );
}

void main() {
  testWidgets('authenticated Home without next trip shows the Rio hero', (
    tester,
  ) async {
    LocalHomeContentRepository.usePackageAssetPrefix = false;
    addTearDown(() {
      LocalHomeContentRepository.usePackageAssetPrefix = true;
    });

    final session = SessionCubit(tokenStorage: _MemoryTokenStorage());
    session.onAuthenticated(
      const AuthTokens(accessToken: 'a', refreshToken: 'r'),
      'gustavo@2go.com',
    );
    final homeCubit = HomeCubit(repository: _Repo(), autoAdvance: false);
    addTearDown(homeCubit.close);
    addTearDown(session.close);
    await homeCubit.load(isAuthenticated: true, userId: 'gustavo@2go.com');

    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<SessionCubit>.value(value: session),
            BlocProvider<HomeCubit>.value(value: homeCubit),
          ],
          child: HomeView(
            onCreateItinerary: () {},
            onAccessItineraries: () {},
            onProfileTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Criar novo roteiro'), findsOneWidget);
    expect(find.text('Rio de Janeiro - Brasil'), findsOneWidget);
    expect(find.textContaining('Procurando algo novo?'), findsOneWidget);
    expect(find.textContaining('Roteiros expirados'), findsOneWidget);
    expect(find.text('Lisboa'), findsOneWidget);
    expect(find.text('até 50% OFF'), findsOneWidget);
    expect(find.text('São Paulo'), findsNothing);
    expect(find.textContaining('Próxima viagem'), findsNothing);
    expect(find.text('Destinos em alta'), findsNothing);
  });
}
