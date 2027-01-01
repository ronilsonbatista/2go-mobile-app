import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twogo_core/twogo_core.dart';
import 'package:twogo_planning/twogo_planning.dart';

void main() {
  testWidgets('preview shows hero, countdown, day chips, meals and map fab', (
    tester,
  ) async {
    final opened = <Uri>[];
    final repository = _PreviewRepository();
    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(repository),
    );
    addTearDown(bloc.close);

    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningPreviewPage(
          journeyId: 'journey-1',
          bloc: bloc,
          onOpenUrl: opened.add,
          now: () => DateTime(2026, 7, 1, 12, 0),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Roma'), findsOneWidget);
    expect(find.text('Faltam apenas'), findsOneWidget);
    expect(find.textContaining('R\$ 99,90'), findsWidgets);
    expect(find.text('Sáb 25/07'), findsOneWidget);
    expect(find.text('Adicionar hospedagem'), findsOneWidget);
    expect(
      find.text(
        'Na prévia sem conta, hotel e restaurante escolhidos ficam só nesta tela. Eles entram no roteiro quando ele estiver na sua conta.',
      ),
      findsOneWidget,
    );
    expect(find.text('Café da manhã'), findsOneWidget);
    expect(find.text('Ver recomendações'), findsWidgets);
    expect(find.text('Piazza Venezia'), findsOneWidget);
    expect(find.text('08:30 - 10:00'), findsOneWidget);
    expect(find.text('Grátis'), findsOneWidget);
    expect(find.text('Mapa'), findsWidgets);
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);

    await tester.tap(find.text('Dom 26/07'));
    await tester.pump();
    expect(
      find.text(
        'Desbloqueie o acesso completo para visualizar as atividades deste dia.',
      ),
      findsOneWidget,
    );
    expect(find.text('Aproveitar'), findsOneWidget);
    expect(
      find.text('Tenha acesso a todos os dias de roteiro por apenas'),
      findsNothing,
    );

    // Infinite countdown timer — tear down without pumpAndSettle.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'preview swipe reveals trash, deletes, and opens the empty slot',
    (tester) async {
      final repository = _PreviewRepository();
      final bloc = PlanningPreviewBloc(
        getPreviewUseCase: GetPlanningPreviewUseCase(repository),
      );
      addTearDown(bloc.close);

      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: PlanningPreviewPage(
            journeyId: 'journey-1',
            bloc: bloc,
            now: () => DateTime(2026, 7, 1, 12, 0),
            onInsertActivity: (day, order) async {
              return PlanningVisibleActivity(
                title: 'Fontana di Trevi',
                category: 'TOURIST_ATTRACTION',
                cost: 0,
                order: order,
                sourceType: 'MANUAL',
              );
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final swipe = find.byKey(
        const ValueKey('preview-swipe-delete-1:2:Piazza Venezia'),
      );
      expect(swipe, findsOneWidget);
      await tester.ensureVisible(swipe);
      await tester.timedDrag(
        swipe,
        const Offset(-80, 0),
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      expect(
        find.byKey(const Key('preview-swipe-trash-1:2:Piazza Venezia')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('preview-swipe-trash-1:2:Piazza Venezia')),
      );
      await tester.pump();
      expect(find.text('Excluído'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.text('Piazza Venezia'), findsNothing);
      expect(find.text('Reorganizar roteiro'), findsOneWidget);
      expect(find.text('Inserir nova atividade'), findsOneWidget);

      await tester.tap(find.text('Inserir nova atividade'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Fontana di Trevi'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    },
  );

  test('resolvedCoverImageUrl prefers summary then destination coverImage', () {
    const withSummary = PlanningPreviewSummary(
      destinations: [
        {'name': 'Lisboa', 'coverImage': 'https://cdn.example/dest.jpg'},
      ],
      totalDays: 3,
      coverImageUrl: 'https://cdn.example/summary.jpg',
    );
    expect(
      withSummary.resolvedCoverImageUrl,
      'https://cdn.example/summary.jpg',
    );

    const destOnly = PlanningPreviewSummary(
      destinations: [
        {'name': 'Lisboa', 'coverImage': 'https://cdn.example/lisboa.jpg'},
      ],
      totalDays: 3,
    );
    expect(destOnly.resolvedCoverImageUrl, 'https://cdn.example/lisboa.jpg');

    const missing = PlanningPreviewSummary(
      destinations: [
        {'name': 'Lisboa'},
      ],
      totalDays: 3,
    );
    expect(missing.resolvedCoverImageUrl, isNull);
  });

  test('resolvePreviewCover falls back to home catalog then thumb assets', () {
    const empty = PlanningPreviewSummary(
      destinations: [
        {'name': 'Roma', 'providerPlaceId': 'places/roma'},
      ],
      totalDays: 3,
    );

    final fromCatalog = resolvePreviewCover(
      summary: empty,
      catalog: const [
        PreviewCoverCatalogEntry(
          name: 'Roma',
          providerPlaceId: 'places/roma',
          imageUrl: 'https://cdn.example/home-roma.jpg',
        ),
      ],
    );
    expect(fromCatalog?.networkUrl, 'https://cdn.example/home-roma.jpg');
    expect(fromCatalog?.assetPath, contains('roma'));

    final fromName = resolvePreviewCover(
      summary: empty,
      catalog: const [
        PreviewCoverCatalogEntry(
          name: 'Roma',
          imageUrl: 'https://cdn.example/roma-by-name.jpg',
        ),
      ],
    );
    expect(fromName?.networkUrl, 'https://cdn.example/roma-by-name.jpg');

    final fromThumb = resolvePreviewCover(summary: empty);
    final parisDay = resolvePreviewCover(
      summary: const PlanningPreviewSummary(
        destinations: [
          {'name': 'Roma', 'coverImage': 'https://cdn.example/roma.jpg'},
          {'name': 'Paris'},
        ],
        totalDays: 4,
        coverImageUrl: 'https://cdn.example/roma.jpg',
      ),
      destinationName: 'Paris',
    );
    expect(parisDay?.networkUrl, isNot('https://cdn.example/roma.jpg'));
    expect(parisDay?.assetPath, contains('paris'));
    expect(fromThumb?.assetPath, contains('roma'));
    expect(fromThumb?.assetPackage, DestinationThumbCatalog.package);
  });

  test(
    'resolvePreviewCover keeps Lisboa thumb when Core cover URL is present',
    () {
      const withBrokenCore = PlanningPreviewSummary(
        destinations: [
          {'name': 'Lisboa'},
        ],
        totalDays: 4,
        coverImageUrl: 'https://cdn.example/broken-lisboa.jpg',
      );

      final resolution = resolvePreviewCover(summary: withBrokenCore);
      expect(resolution?.networkUrl, 'https://cdn.example/broken-lisboa.jpg');
      expect(resolution?.assetPath, contains('lisboa'));
      expect(resolution?.assetPackage, DestinationThumbCatalog.package);

      final withoutPayload = resolvePreviewCover(
        summary: withBrokenCore,
        includePayloadUrl: false,
      );
      expect(withoutPayload?.networkUrl, isNull);
      expect(withoutPayload?.assetPath, contains('lisboa'));
    },
  );

  testWidgets('Adicionar hospedagem and activity taps call callbacks', (
    tester,
  ) async {
    var lodgingTaps = 0;
    PlanningVisibleActivity? opened;
    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(_PreviewRepository()),
    );
    addTearDown(bloc.close);

    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningPreviewPage(
          journeyId: 'journey-1',
          bloc: bloc,
          now: () => DateTime(2026, 7, 1, 12, 0),
          onAddLodging: () => lodgingTaps++,
          onActivityTap: (activity) => opened = activity,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Adicionar hospedagem'));
    await tester.pump();
    expect(lodgingTaps, 1);

    await tester.tap(find.text('Piazza Venezia'));
    await tester.pump();
    expect(opened?.title, 'Piazza Venezia');

    opened = null;
    await tester.tap(find.text('Café da manhã'));
    await tester.pump();
    expect(opened?.title, 'Café da manhã');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Ver recomendações and item menu unlock Day-1 without paywall', (
    tester,
  ) async {
    final mealRecs = <String>[];
    final menus = <String>[];
    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(_PreviewRepository()),
    );
    addTearDown(bloc.close);

    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningPreviewPage(
          journeyId: 'journey-1',
          bloc: bloc,
          now: () => DateTime(2026, 7, 1, 12, 0),
          onMealRecommendationsTap: (a) => mealRecs.add(a.title),
          onItemMenuTap: (a) => menus.add(a.title),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Ver recomendações').first);
    await tester.pump();
    expect(mealRecs, isNotEmpty);
    expect(find.text('Aproveitar'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pump();
    expect(menus, isNotEmpty);
    expect(find.text('Aproveitar'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'header edit/pdf stay non-interactive; share blocked without onShare',
    (tester) async {
      final bloc = PlanningPreviewBloc(
        getPreviewUseCase: GetPlanningPreviewUseCase(_PreviewRepository()),
      );
      addTearDown(bloc.close);

      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: PlanningPreviewPage(
            journeyId: 'journey-1',
            bloc: bloc,
            now: () => DateTime(2026, 7, 1, 12, 0),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.picture_as_pdf_outlined));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.ios_share_rounded));
      await tester.pump();

      expect(find.text('Aproveitar'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('header share calls onShare when unlocked', (tester) async {
    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(_PreviewRepository()),
    );
    addTearDown(bloc.close);

    var shareTaps = 0;
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningPreviewPage(
          journeyId: 'journey-1',
          bloc: bloc,
          now: () => DateTime(2026, 7, 1, 12, 0),
          onShare: () => shareTaps++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byIcon(Icons.ios_share_rounded));
    await tester.pump();
    expect(shareTaps, 1);

    await tester.pumpWidget(const SizedBox());
  });

  test(
    'resolvePreviewCover uses the Cappadocia landscape asset, not the Core URL',
    () {
      const summary = PlanningPreviewSummary(
        destinations: [
          {'name': 'Capadócia'},
        ],
        totalDays: 4,
        coverImageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/8/89/Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG/960px-Cappadocia_Balloon_Inflating_Wikimedia_Commons.JPG',
      );

      final resolution = resolvePreviewCover(summary: summary);
      expect(resolution?.networkUrl, isNull);
      expect(resolution?.assetPath, contains('capadocia'));
      expect(resolution?.assetPackage, DestinationThumbCatalog.package);
    },
  );

  testWidgets('countdown label stays whole on an iPhone 16 width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: PlanningPreviewCountdown(
              startDate: '2027-01-05',
              now: () => DateTime(2026, 12, 29, 20, 36),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Faltam apenas'), findsOneWidget);
    expect(find.textContaining('Faltam ape'), findsOneWidget);
    final label = tester.renderObject<RenderParagraph>(
      find.text('Faltam apenas'),
    );
    expect(label.didExceedMaxLines, isFalse);
    expect(label.size.width, greaterThan(90));
  });

  testWidgets('countdown digit tiles match Roma PDF at 24x32', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanningPreviewCountdown(
            startDate: '2026-07-25',
            now: () => DateTime(2026, 7, 1, 12, 0),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Faltam apenas'), findsOneWidget);
    final label = tester.renderObject<RenderParagraph>(
      find.text('Faltam apenas'),
    );
    expect(label.didExceedMaxLines, isFalse);
    expect(find.text('dias'), findsOneWidget);
    expect(find.text('minutos'), findsOneWidget);
    expect(find.text('minutes'), findsNothing);

    final countdown = find.byType(PlanningPreviewCountdown);
    expect(countdown, findsOneWidget);

    var foundDigit = false;
    for (final element
        in find
            .descendant(of: countdown, matching: find.byType(Container))
            .evaluate()) {
      final size = element.size;
      if (size != null &&
          (size.width - 24).abs() < 0.5 &&
          (size.height - 32).abs() < 0.5) {
        foundDigit = true;
        break;
      }
    }
    expect(foundDigit, isTrue, reason: 'expected 24×32 digit tiles');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('upsell banner opens Aproveitar modal', (tester) async {
    final bloc = PlanningPreviewBloc(
      getPreviewUseCase: GetPlanningPreviewUseCase(_PreviewRepository()),
    );
    addTearDown(bloc.close);

    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: PlanningPreviewPage(
          journeyId: 'journey-1',
          bloc: bloc,
          now: () => DateTime(2026, 7, 1, 12, 0),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.textContaining('todos os dias de roteiro').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Aproveitar'), findsOneWidget);
    expect(find.text('Dicas exclusivas'), findsOneWidget);
    expect(find.text('Roteiro personalizado'), findsOneWidget);
    expect(find.text('Acesso offline ao seu roteiro'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('activity image uses the parsed imageUrl', (tester) async {
    const pngBytes = <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0A,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0x00,
      0x01,
      0x00,
      0x00,
      0x05,
      0x00,
      0x01,
      0x0D,
      0x0A,
      0x2D,
      0xB4,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 390,
            child: PlanningTimelineItem(
              activity: const PlanningVisibleActivity(
                title: 'Foto',
                category: 'TOURIST_ATTRACTION',
                cost: 0,
                order: 1,
                imageUrl: 'https://cdn.example/cafe.jpg',
                sourceType: 'MANUAL',
              ),
              imageProviderBuilder: (_) =>
                  MemoryImage(Uint8List.fromList(pngBytes)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Foto'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Image) return false;
        final image = widget.image;
        if (image is MemoryImage) return true;
        return image is ResizeImage && image.imageProvider is MemoryImage;
      }),
      findsOneWidget,
    );
  });
}

class _PreviewRepository implements PlanningRepository {
  @override
  Future<Result<PlanningPreview>> getPreview(String journeyId) async {
    return Result.success(
      const PlanningPreview(
        id: 'journey-1',
        status: GuestJourneyStatus.previewReady,
        summary: PlanningPreviewSummary(
          destinations: [
            {'name': 'Roma'},
          ],
          startDate: '2026-07-25',
          endDate: '2026-07-28',
          totalDays: 4,
        ),
        policy: PlanningPreviewPolicy(
          visibleDayCount: 1,
          autoPaywallDelaySeconds: 0,
        ),
        visibleDays: [
          PlanningVisibleDay(
            dayNumber: 1,
            date: '2026-07-25',
            destination: 'Roma',
            title: 'Dia 1',
            activities: [
              PlanningVisibleActivity(
                title: 'Café da manhã',
                category: 'CAFE',
                cost: 0,
                order: 1,
                sourceType: 'MANUAL',
              ),
              PlanningVisibleActivity(
                title: 'Piazza Venezia',
                category: 'TOURIST_ATTRACTION',
                timeLabel: '08:30 - 10:00',
                cost: 0,
                order: 2,
                latitude: 41.9,
                longitude: 12.5,
                sourceType: 'BASE_ATTRACTION',
              ),
              PlanningVisibleActivity(
                title: 'Bar da noite',
                category: 'BAR',
                cost: 0,
                order: 3,
                sourceType: 'MANUAL',
              ),
            ],
          ),
        ],
        lockedDays: [
          PlanningLockedDay(
            dayNumber: 2,
            date: '2026-07-26',
            destination: 'Roma',
            title: 'Dia 2',
          ),
        ],
        unlockOffer: PlanningUnlockOffer(
          productId: 'prod',
          code: 'ITINERARY_FULL_ACCESS',
          name: 'Acesso',
          price: 99.90,
          amount: 99.90,
          days: 7,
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
