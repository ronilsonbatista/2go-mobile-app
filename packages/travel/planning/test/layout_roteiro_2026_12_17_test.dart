import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_design_system/design_system.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Capadocia preview keeps the third day chip on screen', (
    tester,
  ) async {
    await _loadRoboto();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(_CappadociaRepo()),
    );
    addTearDown(bloc.close);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(393, 852),
            padding: EdgeInsets.only(top: 59),
          ),
          child: RepaintBoundary(
            key: key,
            child: PlanningPreviewPage(
              journeyId: 'capadocia',
              bloc: bloc,
              now: () => DateTime(2026, 12, 17, 12),
              onAddLodging: () {},
              onActivityTap: (_) {},
              onMealRecommendationsTap: (_) {},
              onItemMenuTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    if ((Platform.environment['LAYOUT_RENDER_DIR'] ?? '').isNotEmpty) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump();
    }

    expect(find.text('Capadócia'), findsOneWidget);
    expect(find.text('minutos'), findsOneWidget);
    expect(find.text('minutes'), findsNothing);
    expect(find.text('Qui 24/12'), findsOneWidget);
    expect(find.text('Sex 25/12'), findsOneWidget);
    expect(find.text('Sáb 26/12'), findsOneWidget);
    expect(find.text('Ver recomendações'), findsWidgets);
    expect(find.text('10:15 - 11:45'), findsOneWidget);
    expect(find.text('Vale dos Monges'), findsOneWidget);
    expect(find.textContaining('29,90'), findsWidgets);

    final third = tester.getRect(find.text('Sáb 26/12'));
    expect(
      third.right,
      lessThanOrEqualTo(393),
      reason: 'Sáb 26/12 must stay inside the 393 pt screen',
    );
    final firstChip = tester.getRect(
      find
          .ancestor(
            of: find.text('Qui 24/12'),
            matching: find.byType(Material),
          )
          .first,
    );
    final thirdChip = tester.getRect(
      find
          .ancestor(
            of: find.text('Sáb 26/12'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(firstChip.left, closeTo(24, 0.5));
    expect(firstChip.height, closeTo(40, 0.5));
    final secondChip = tester.getRect(
      find
          .ancestor(
            of: find.text('Sex 25/12'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(
      thirdChip.right,
      lessThanOrEqualTo(393),
      reason: 'locked chip Sáb 26/12 must not clip at the screen edge',
    );
    final countdown = tester.getRect(find.byType(PlanningPreviewCountdown));
    expect(countdown.left, closeTo(24, 0.5));
    expect(countdown.height, 80);
    expect(countdown.width, closeTo(345, 0.5));
    final lodging = tester.getRect(find.text('Adicionar hospedagem'));
    expect(lodging.left, greaterThan(countdown.left));

    final hero = tester.widgetList<Image>(find.byType(Image)).where((image) {
      final provider = image.image;
      return provider is AssetImage && provider.assetName.contains('capadocia');
    });
    expect(hero, isNotEmpty);

    await _maybeWrite(tester, key, 'roteiro-capadocia');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('generation screen render stays centered', (tester) async {
    await _loadRoboto();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bloc = PlanningGenerationBloc(
      startGenerationUseCase: _Start(),
      getStatusUseCase: _Status(),
      initialState: const PlanningGenerationState(
        journeyId: 'j',
        status: PlanningGenerationPageStatus.generating,
      ),
    );

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: PlanningGenerationPage(journeyId: 'j', bloc: bloc),
        ),
      ),
    );
    await tester.pump();
    if ((Platform.environment['LAYOUT_RENDER_DIR'] ?? '').isNotEmpty) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
    }
    await tester.pump();

    final hero = tester.getRect(find.byType(GerandoRoteiroHero));
    expect(hero.center.dx, closeTo(196.5, 0.5));
    await _maybeWrite(tester, key, 'gerando');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('calendar Proximo render', (tester) async {
    await _loadRoboto();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: TwoGoTheme.light,
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF4F2EF),
          body: RepaintBoundary(
            key: key,
            child: DestinationDateTimeSheet(
              embedded: true,
              title: 'Chegada',
              initialDate: DateTime(2026, 12, 23),
              firstDate: DateTime(2026, 12, 1),
              lastDate: DateTime(2026, 12, 31),
              initialTime: '09:00',
              primaryLabel: 'Próximo',
              secondaryLabel: 'Fechar',
              onConfirm: (_) {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final next = tester.getSize(find.widgetWithText(FilledButton, 'Próximo'));
    expect(next, const Size(88, 42));
    await _maybeWrite(tester, key, 'calendario-chegada');
  });
}

Future<void> _loadRoboto() async {
  final regular = File('/tmp/roboto/Roboto-Regular.ttf');
  final bold = File('/tmp/roboto/Roboto-Bold.ttf');
  if (!regular.existsSync()) return;
  final loader = FontLoader('Roboto')
    ..addFont(Future.value(ByteData.sublistView(regular.readAsBytesSync())))
    ..addFont(Future.value(ByteData.sublistView(bold.readAsBytesSync())));
  await loader.load();
  final icons = File(
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

Future<void> _maybeWrite(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  final dir = Platform.environment['LAYOUT_RENDER_DIR'];
  if (dir == null || dir.isEmpty) return;
  Directory(dir).createSync(recursive: true);
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(
    '$dir/$name-2026-12-17.png',
  ).writeAsBytesSync(bytes!.buffer.asUint8List());
}

class _Start implements StartPlanningGenerationUseCase {
  @override
  Future<Result<PlanningGenerationStatus>> call(String journeyId) async {
    return Result.success(
      PlanningGenerationStatus(
        journeyId: journeyId,
        status: GuestJourneyStatus.generating,
      ),
    );
  }
}

class _Status implements GetPlanningGenerationStatusUseCase {
  @override
  Future<Result<PlanningGenerationStatus>> call(String journeyId) async {
    return Result.success(
      PlanningGenerationStatus(
        journeyId: journeyId,
        status: GuestJourneyStatus.generating,
      ),
    );
  }
}

class _CappadociaRepo implements PlanningRepository {
  @override
  Future<Result<PlanningPreview>> getPreview(String journeyId) async {
    return Result.success(
      const PlanningPreview(
        id: 'capadocia',
        status: GuestJourneyStatus.previewReady,
        summary: PlanningPreviewSummary(
          destinations: [
            {'name': 'Capadócia'},
          ],
          startDate: '2026-12-24',
          endDate: '2026-12-27',
          totalDays: 4,
          coverImageUrl:
              'https://upload.wikimedia.org/wikipedia/commons/thumb/8/89/Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG/960px-Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG',
        ),
        policy: PlanningPreviewPolicy(
          visibleDayCount: 1,
          autoPaywallDelaySeconds: 0,
        ),
        visibleDays: [
          PlanningVisibleDay(
            dayNumber: 1,
            date: '2026-12-24',
            destination: 'Capadócia',
            title: 'Dia 1',
            activities: [
              PlanningVisibleActivity(
                title: 'Café da Manhã no Café Seki',
                category: 'CAFE',
                cost: 0,
                order: 1,
                sourceType: 'AI',
              ),
              PlanningVisibleActivity(
                title: 'Vale dos Monges',
                category: 'TOURIST_ATTRACTION',
                timeLabel: '10:15 - 11:45',
                cost: 0,
                order: 2,
                sourceType: 'BASE_ATTRACTION',
              ),
            ],
          ),
        ],
        lockedDays: [
          PlanningLockedDay(
            dayNumber: 2,
            date: '2026-12-25',
            destination: 'Capadócia',
            title: 'Dia 2',
          ),
          PlanningLockedDay(
            dayNumber: 3,
            date: '2026-12-26',
            destination: 'Capadócia',
            title: 'Dia 3',
          ),
          PlanningLockedDay(
            dayNumber: 4,
            date: '2026-12-27',
            destination: 'Capadócia',
            title: 'Dia 4',
          ),
        ],
        unlockOffer: PlanningUnlockOffer(
          productId: 'prod',
          code: 'ITINERARY_FULL_ACCESS',
          name: 'Roteiro Completo 2GO',
          price: 29.90,
          amount: 29.90,
          days: 4,
          tier: 'UP_TO_7',
          currency: 'BRL',
          available: true,
        ),
      ),
    );
  }

  @override
  Future<Result<ClaimJourneyResult>> claimJourney(String journeyId) =>
      throw UnimplementedError();

  @override
  Future<Result<CreatedGuestJourneyResult>> createJourney({
    int? answersVersion,
    int? initialStep,
  }) => throw UnimplementedError();

  @override
  Future<Result<GuestJourney>> finalizeJourney(String journeyId) =>
      throw UnimplementedError();

  @override
  Future<Result<PlanningGenerationStatus>> getGenerationStatus(
    String journeyId,
  ) => throw UnimplementedError();

  @override
  Future<Result<GuestJourney>> getJourney(String journeyId) =>
      throw UnimplementedError();

  @override
  Future<Result<PlanningGenerationStatus>> startGeneration(String journeyId) =>
      throw UnimplementedError();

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
  }) => throw UnimplementedError();
}
