import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_mobile_app/src/di/app_dependencies.dart';
import 'package:twogo_mobile_app/src/router/app_router.dart';
import 'package:twogo_planning/twogo_planning.dart';
import 'package:twogo_session/twogo_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDependencies dependencies;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dependencies = await AppDependencies.create(environment: 'development');
    await dependencies.sessionCubit.logout();
  });

  tearDown(() async {
    if (!dependencies.homeCubit.isClosed) {
      await dependencies.homeCubit.close();
    }
    if (!dependencies.sessionCubit.isClosed) {
      await dependencies.sessionCubit.close();
    }
  });

  Future<void> stopHomeTimers() async {
    if (!dependencies.homeCubit.isClosed) {
      await dependencies.homeCubit.close();
    }
  }

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final router = AppRouter.createRouter(dependencies: dependencies);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: BlocProvider<SessionCubit>.value(
          value: dependencies.sessionCubit,
          child: MaterialApp.router(
            theme: TwoGoTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await _pumpUntil(tester, find.text('Criar novo roteiro'));
    return router;
  }

  Future<void> openWizard(WidgetTester tester) async {
    await tester.tap(find.text('Criar novo roteiro'));
    await tester.pump();
    await _pumpUntil(tester, find.text('Para onde você quer viajar?'));
  }

  testWidgets('wizard back from step 1 returns home and does not reopen', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    expect(find.text('Criar novo roteiro'), findsOneWidget);

    await openWizard(tester);
    expect(find.text('Para onde você quer viajar?'), findsOneWidget);
    expect(router.canPop(), isTrue);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Para onde você quer viajar?'), findsNothing);
    expect(find.text('Criar novo roteiro'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/app/home');
    expect(router.canPop(), isFalse);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Para onde você quer viajar?'), findsNothing);
    expect(find.text('Criar novo roteiro'), findsOneWidget);
    await stopHomeTimers();
  });

  testWidgets('wizard back from step 2 returns to step 1', (tester) async {
    await dependencies.draftStorage.saveDraft(
      const PlanningDraft(
        currentStep: 2,
        destinations: [
          {
            'providerPlaceId': 'place_paris_001',
            'name': 'Paris',
            'country': 'França',
            'arrivalDate': '2026-09-01',
            'arrivalTime': '09:00',
            'departureDate': '2026-09-05',
            'departureTime': '18:00',
            'order': 0,
          },
        ],
        isDirty: true,
      ),
    );

    // The create CTA clears the draft. Open the restored step directly.
    final router = await pumpApp(tester);
    router.push('/planning/wizard');
    await tester.pump();
    await _pumpUntil(tester, find.text('Quem vai?'));

    expect(find.text('2 de 6'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    await _pumpUntil(tester, find.text('Para onde você quer viajar?'));

    expect(find.text('Quem vai?'), findsNothing);
    expect(find.text('1 de 6'), findsOneWidget);
    final draft = await dependencies.draftStorage.readDraft();
    expect(draft?.currentStep, 1);
    await stopHomeTimers();
  });

  testWidgets('home and questionnaire share destination order and photos', (
    tester,
  ) async {
    await pumpApp(tester);
    await _pumpUntilHomeDestinations(tester, dependencies);
    final catalog = List.of(dependencies.homeCubit.state.destinations);
    expect(catalog, isNotEmpty);

    await openWizard(tester);
    await _pumpUntil(tester, find.text('Destinos em alta ✈️'));

    expect(
      dependencies.homeCubit.state.destinations.map((d) => d.name).toList(),
      catalog.map((d) => d.name).toList(),
    );
    expect(
      dependencies.homeCubit.state.destinations
          .map((d) => d.stripImageUrl)
          .toList(),
      catalog.map((d) => d.stripImageUrl).toList(),
    );
    for (final destination in catalog.take(3)) {
      expect(find.text(destination.name), findsWidgets);
    }
    await stopHomeTimers();
  });
}

Future<void> _pumpUntilHomeDestinations(
  WidgetTester tester,
  AppDependencies dependencies,
) async {
  for (var i = 0; i < 40; i++) {
    if (dependencies.homeCubit.state.destinations.isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 40; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
}
