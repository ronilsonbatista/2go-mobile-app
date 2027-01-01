import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:twogo_design_system/design_system.dart';

import '../../domain/models/planning_preview.dart';
import '../../domain/models/preview_cover_resolution.dart';
import 'bloc/planning_preview_bloc.dart';
import 'bloc/planning_preview_event.dart';
import 'bloc/planning_preview_state.dart';
import 'widgets/planning_preview_countdown.dart';
import '../../domain/day_split.dart';
import '../map/day_map_page.dart';
import '../map/navigate_place_sheet.dart';
import 'widgets/planning_preview_day_chips.dart';
import 'widgets/planning_preview_upsell_banner.dart';
import 'widgets/planning_timeline_item.dart';
import 'widgets/planning_unlock_sheet.dart';

class PlanningPreviewPage extends StatefulWidget {
  final String journeyId;
  final PlanningPreviewBloc? bloc;
  final void Function(String journeyId, String? productId)? onUnlockRequested;
  final ValueChanged<Uri>? onOpenUrl;
  final VoidCallback? onBack;
  final DateTime Function()? now;

  /// Optional override for hero [Image] (widget tests / offline screenshots).
  final ImageProvider Function(String url)? coverImageProviderBuilder;

  /// When Core summary/dest cover is empty, look up Home/catalog photos.
  final Future<List<PreviewCoverCatalogEntry>> Function()? loadCoverCatalog;

  /// Guest Day-1: open existing Adicionar hospedagem flow (preview-only save).
  final VoidCallback? onAddLodging;

  /// Hospedagem já escolhida nesta prévia. A timeline mostra o nome.
  final String? lodgingTitle;
  final String? lodgingAddress;

  /// Refeição escolhida nesta prévia, chave `$dayNumber:$order`.
  final Map<String, PlanningVisibleActivity> mealOverrides;

  /// Completa coordenadas que a prévia ainda não tem, antes de abrir o mapa.
  final Future<PlanningPreview> Function(PlanningPreview preview)?
  resolveMapPreview;

  /// Guest Day-1: open existing Detalhes for an activity / check-in point.
  final ValueChanged<PlanningVisibleActivity>? onActivityTap;

  /// Guest Day-1: Ver recomendações on meal cards (no paywall).
  final ValueChanged<PlanningVisibleActivity>? onMealRecommendationsTap;

  /// Guest Day-1: ⋯ menu on timeline cards (details / lodging flow).
  final ValueChanged<PlanningVisibleActivity>? onItemMenuTap;

  /// Unlocks Share in the hero header (Edit/PDF stay blocked).
  final VoidCallback? onShare;

  /// Logged-in preview already belongs to the account; hide the guest note.
  final bool accountLinked;

  /// Preview-only insert after a deletion. Returns the activity to place
  /// in the empty slot. Null cancels.
  final Future<PlanningVisibleActivity?> Function(
    PlanningVisibleDay day,
    int order,
  )?
  onInsertActivity;

  const PlanningPreviewPage({
    super.key,
    required this.journeyId,
    this.bloc,
    this.onUnlockRequested,
    this.onOpenUrl,
    this.onBack,
    this.now,
    this.coverImageProviderBuilder,
    this.loadCoverCatalog,
    this.onAddLodging,
    this.lodgingTitle,
    this.lodgingAddress,
    this.mealOverrides = const {},
    this.resolveMapPreview,
    this.onActivityTap,
    this.onMealRecommendationsTap,
    this.onItemMenuTap,
    this.onShare,
    this.onInsertActivity,
    this.accountLinked = false,
  });

  @override
  State<PlanningPreviewPage> createState() => _PlanningPreviewPageState();
}

class _PlanningPreviewPageState extends State<PlanningPreviewPage> {
  late final PlanningPreviewBloc _bloc;
  bool _dialogVisible = false;
  ImageProvider? _resolvedHeroImage;
  ImageProvider? _resolvedHeroFallback;
  String? _heroResolutionKey;
  String? _selectedHalf;
  final Set<String> _removedKeys = <String>{};
  final Map<int, List<PlanningVisibleActivity>> _insertedByDay =
      <int, List<PlanningVisibleActivity>>{};
  int? _deletedSlotDay;
  int? _deletedSlotIndex;

  @override
  void initState() {
    super.initState();
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
    } else {
      throw UnimplementedError(
        'PlanningPreviewBloc deve ser injetado via construtor ou BlocProvider',
      );
    }

    _bloc.add(FetchPlanningPreviewEvent(journeyId: widget.journeyId));
  }

  Future<void> _showPaywallDialog(
    BuildContext context,
    PlanningPreviewLoadedState state,
  ) async {
    if (_dialogVisible) return;
    _dialogVisible = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        builder: (dialogContext) => PlanningUnlockSheet(
          offer: state.preview.unlockOffer,
          onUnlockRequested: () {
            Navigator.of(dialogContext).pop();
            _bloc.add(const RequestUnlockEvent());
          },
          onDismiss: () {
            Navigator.of(dialogContext).pop();
            _bloc.add(const DismissPaywallEvent());
          },
        ),
      );
    } finally {
      _dialogVisible = false;
      if (mounted) {
        _bloc.add(const DismissPaywallEvent());
      }
    }
  }

  Future<void> _openMapForDay(PlanningVisibleDay? day) async {
    if (day == null) return;
    final preview = _bloc.state;
    if (preview is! PlanningPreviewLoadedState) return;
    var mapped = _previewWithMealOverrides(preview.preview);
    final resolve = widget.resolveMapPreview;
    if (resolve != null) {
      mapped = await resolve(mapped);
      if (!mounted) return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DayMapPage(
          destinationName: _selectedDestinationName(
            mapped.summary,
            dayNumber: day.dayNumber,
          ),
          preview: mapped,
          initialDayNumber: day.dayNumber,
          splitDates: transferSplitDates(preview.preview.summary.destinations),
          initialHalf: _selectedHalf,
          onStopTap: (stop) {
            NavigatePlaceSheet.show(
              context,
              address: stop.address ?? stop.title,
              latitude: stop.latitude,
              longitude: stop.longitude,
              onOpenUrl: widget.onOpenUrl,
            );
          },
        ),
      ),
    );
  }

  PlanningPreview _previewWithMealOverrides(PlanningPreview preview) {
    if (widget.mealOverrides.isEmpty) return preview;
    return PlanningPreview(
      id: preview.id,
      status: preview.status,
      summary: preview.summary,
      policy: preview.policy,
      visibleDays: [
        for (final day in preview.visibleDays)
          PlanningVisibleDay(
            dayNumber: day.dayNumber,
            date: day.date,
            destination: day.destination,
            title: day.title,
            description: day.description,
            activities: [
              for (final activity in day.activities)
                widget.mealOverrides['${day.dayNumber}:${activity.order}'] ??
                    activity,
            ],
          ),
      ],
      lockedDays: preview.lockedDays,
      unlockOffer: preview.unlockOffer,
    );
  }

  String _selectedDestinationName(
    PlanningPreviewSummary summary, {
    int? dayNumber,
  }) {
    final state = _bloc.state;
    final preview = state is PlanningPreviewLoadedState ? state.preview : null;
    final selected =
        dayNumber ??
        (state is PlanningPreviewLoadedState ? state.selectedDayNumber : null);
    PlanningVisibleDay? day;
    PlanningLockedDay? locked;
    if (preview != null && selected != null) {
      for (final item in preview.visibleDays) {
        if (item.dayNumber == selected) day = item;
      }
      for (final item in preview.lockedDays) {
        if (item.dayNumber == selected) locked = item;
      }
    }
    return _destinationName(summary, day: day, locked: locked);
  }

  String _destinationName(
    PlanningPreviewSummary summary, {
    PlanningVisibleDay? day,
    PlanningLockedDay? locked,
  }) {
    final fromDay = day?.destination.trim() ?? '';
    if (fromDay.isNotEmpty) return fromDay;
    final fromLocked = locked?.destination.trim() ?? '';
    if (fromLocked.isNotEmpty) return fromLocked;
    if (summary.destinations.isNotEmpty && summary.destinations[0] is Map) {
      return (summary.destinations[0] as Map)['name']?.toString() ??
          'Sua Viagem';
    }
    return 'Sua Viagem';
  }

  Future<void> _resolveHeroCover(PlanningPreviewSummary summary) async {
    final dayName = _selectedDestinationName(summary);
    final key =
        '${summary.coverImageUrl}|${summary.destinations}|${summary.totalDays}|$dayName';
    if (_heroResolutionKey == key &&
        (_resolvedHeroImage != null || _resolvedHeroFallback != null)) {
      return;
    }
    _heroResolutionKey = key;

    List<PreviewCoverCatalogEntry> catalog = const [];
    final loader = widget.loadCoverCatalog;
    if (loader != null) {
      try {
        catalog = await loader();
      } catch (_) {
        catalog = const [];
      }
    }

    final resolution = resolvePreviewCover(
      summary: summary,
      catalog: catalog,
      destinationName: dayName,
    );
    if (!mounted) return;

    ImageProvider? primary;
    ImageProvider? fallback;
    final url = resolution?.networkUrl?.trim();
    final asset = resolution?.toAssetImageProvider();
    if (url != null && url.isNotEmpty) {
      primary =
          widget.coverImageProviderBuilder?.call(url) ?? NetworkImage(url);
      fallback = asset;
    } else {
      primary = asset ?? resolution?.toImageProvider();
      fallback = null;
    }

    if (!mounted) return;
    setState(() {
      _resolvedHeroImage = primary;
      _resolvedHeroFallback = fallback;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<PlanningPreviewBloc, PlanningPreviewState>(
        listener: (context, state) {
          if (state is PlanningPreviewLoadedState) {
            _resolveHeroCover(state.preview.summary);
            if (state.isPaywallOpen) {
              _showPaywallDialog(context, state);
            }
          } else if (state is PlanningPreviewUnlockRequestedState) {
            widget.onUnlockRequested?.call(state.journeyId, state.productId);
          }
        },
        builder: (context, state) {
          if (state is PlanningPreviewLoadingState ||
              state is PlanningPreviewInitialState) {
            return const Scaffold(
              backgroundColor: TwoGoColors.backgroundPrimary,
              body: Center(child: TwoGoLoadingIndicator()),
            );
          }

          if (state is PlanningPreviewErrorState) {
            return Scaffold(
              backgroundColor: TwoGoColors.backgroundPrimary,
              body: TwoGoCenteredContent(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: TwoGoColors.error,
                    ),
                    const SizedBox(height: TwoGoSpacing.md),
                    TwoGoStatusMessage(
                      title: 'Erro ao carregar preview',
                      description:
                          'Não foi possível carregar as informações do seu roteiro.',
                    ),
                    const SizedBox(height: TwoGoSpacing.lg),
                    TwoGoButton(
                      text: 'Tentar Novamente',
                      onPressed: () {
                        _bloc.add(
                          FetchPlanningPreviewEvent(
                            journeyId: widget.journeyId,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is PlanningPreviewLoadedState) {
            return _buildLoaded(context, state);
          }

          return const Scaffold(
            backgroundColor: TwoGoColors.backgroundPrimary,
            body: SizedBox.shrink(),
          );
        },
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, PlanningPreviewLoadedState state) {
    final preview = state.preview;
    final summary = preview.summary;
    final selectedDay = state.selectedDayNumber;
    final visibleDayMatch = preview.visibleDays
        .cast<PlanningVisibleDay?>()
        .firstWhere((d) => d?.dayNumber == selectedDay, orElse: () => null);
    final lockedDayMatch = preview.lockedDays
        .cast<PlanningLockedDay?>()
        .firstWhere((d) => d?.dayNumber == selectedDay, orElse: () => null);
    final destinationName = _destinationName(
      summary,
      day: visibleDayMatch,
      locked: lockedDayMatch,
    );

    final syncCover = resolvePreviewCover(
      summary: summary,
      destinationName: destinationName,
    );
    final heroImage = _resolvedHeroImage ?? syncCover?.toImageProvider();
    final heroFallback =
        _resolvedHeroFallback ?? syncCover?.toAssetImageProvider();
    final heroUrl = syncCover?.networkUrl;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F2EF),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _HeroHeader(
                  coverImage: heroImage,
                  coverImageFallback: heroFallback,
                  coverImageUrl: heroUrl,
                  destinationName: destinationName,
                  onBack:
                      widget.onBack ?? () => Navigator.of(context).maybePop(),
                  coverImageProviderBuilder: widget.coverImageProviderBuilder,
                  onShare: widget.onShare,
                ),
              ),
              // Roma - convidado.pdf: gutter 24; hero→countdown 24;
              // countdown card 80; chips 40; chips→timeline 24.
              // The upsell banner is app content between countdown and chips.
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PlanningPreviewCountdown(
                            startDate: summary.startDate,
                            now: widget.now,
                          ),
                          const SizedBox(height: 16),
                          PlanningPreviewUpsellBanner(
                            offer: preview.unlockOffer,
                            onTap: () {
                              _bloc.add(
                                const OpenPaywallEvent(source: 'BANNER'),
                              );
                            },
                          ),
                          if (!widget.accountLinked) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Na prévia sem conta, hotel e restaurante escolhidos ficam só nesta tela. Eles entram no roteiro quando ele estiver na sua conta.',
                              style: TwoGoTypography.bodySmall.copyWith(
                                color: TwoGoColors.contentSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // First chip at x=24, as in Roma - convidado.pdf. The
                    // strip runs to the screen edge so the third chip is not
                    // clipped by a right gutter.
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: PlanningPreviewDayChips(
                        preview: preview,
                        selectedDayNumber: selectedDay,
                        splitDates: transferSplitDates(summary.destinations),
                        selectedHalf: _selectedHalf,
                        onSelectDay: (day) {
                          setState(() => _selectedHalf = null);
                          _bloc.add(SelectPreviewDayEvent(dayNumber: day));
                        },
                        onSelectHalf: (day, half) {
                          setState(() => _selectedHalf = half);
                        },
                      ),
                    ),
                    // Chip strip already adds 4 pt under the 40 pt chips.
                    // Roma - convidado.pdf: chips bottom to first card is 24.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (visibleDayMatch != null)
                            _buildTimelineList(
                              visibleDayMatch,
                              summary.destinations,
                            )
                          else
                            _buildLockedDayCard(lockedDayMatch),
                          const SizedBox(height: 148),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 28,
            child: Center(
              child: _MapFab(
                onPressed: () {
                  if (visibleDayMatch != null) {
                    _openMapForDay(visibleDayMatch);
                  } else {
                    _bloc.add(const OpenPaywallEvent(source: 'MAP'));
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineList(
    PlanningVisibleDay day,
    List<dynamic> destinations,
  ) {
    final half =
        transferSplitDates(destinations).contains(dayDateKey(day.date) ?? '')
        ? _selectedHalf
        : null;
    final activities = [
      for (final activity in day.activities)
        if (activityMatchesHalf(activity, half) &&
            !_removedKeys.contains(_activityKey(day.dayNumber, activity)))
          activity,
      ...?_insertedByDay[day.dayNumber],
    ]..sort((a, b) => a.order.compareTo(b.order));

    final children = <Widget>[
      PlanningLodgingTimelineItem(
        onTap: widget.onAddLodging,
        title: widget.lodgingTitle,
        subtitle: widget.lodgingAddress,
      ),
    ];

    for (var i = 0; i < activities.length; i++) {
      final raw = activities[i];
      final activity =
          widget.mealOverrides['${day.dayNumber}:${raw.order}'] ?? raw;
      final isLast = i == activities.length - 1;
      if (_deletedSlotDay == day.dayNumber && _deletedSlotIndex == i) {
        children.add(
          _PreviewDeletedSlot(
            onReorder: _closeDeletedSlot,
            onInsert: () => _insertAtDeletedSlot(day),
          ),
        );
      }
      Widget card = PlanningTimelineItem(
        activity: activity,
        isLast: isLast && activity.isTransport,
        nodeStyle: activity.isMeal
            ? PlanningTimelineNodeStyle.solid
            : PlanningTimelineNodeStyle.solid,
        onOpenUrl: widget.onOpenUrl,
        onTap: activity.isTransport
            ? null
            : () {
                final open = widget.onActivityTap;
                if (open != null) {
                  open(activity);
                } else {
                  // Day-1 stays interactive; paywall only on locked chips / banner.
                }
              },
        onRecommendationsTap: activity.isMeal
            ? () {
                final open =
                    widget.onMealRecommendationsTap ?? widget.onActivityTap;
                open?.call(activity);
              }
            : null,
        onMenuTap: () {
          final open = widget.onItemMenuTap ?? widget.onActivityTap;
          open?.call(activity);
        },
      );
      if (!activity.isTransport) {
        final slotIndex = i;
        card = TwoGoSwipeDelete(
          keyPrefix: 'preview',
          itemId: _activityKey(day.dayNumber, activity),
          onDelete: () async {
            if (!mounted) return;
            setState(() {
              _removedKeys.add(_activityKey(day.dayNumber, activity));
              _deletedSlotDay = day.dayNumber;
              _deletedSlotIndex = slotIndex;
            });
          },
          child: card,
        );
      }
      children.add(card);

      if (!activity.isTransport && i < activities.length - 1) {
        final next = activities[i + 1];
        if (!next.isTransport) {
          final transit = PlanningTimelineItem.transitBetween(activity, next);
          if (transit != null) {
            children.add(PlanningTransitLabel(label: transit));
          }
        }
      }
    }

    if (_deletedSlotDay == day.dayNumber &&
        _deletedSlotIndex != null &&
        _deletedSlotIndex! >= activities.length) {
      children.add(
        _PreviewDeletedSlot(
          onReorder: _closeDeletedSlot,
          onInsert: () => _insertAtDeletedSlot(day),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  String _activityKey(int dayNumber, PlanningVisibleActivity activity) {
    final source = activity.sourceId?.trim();
    if (source != null && source.isNotEmpty) return source;
    return '$dayNumber:${activity.order}:${activity.title}';
  }

  void _closeDeletedSlot() {
    setState(() {
      _deletedSlotDay = null;
      _deletedSlotIndex = null;
    });
  }

  Future<void> _insertAtDeletedSlot(PlanningVisibleDay day) async {
    final insert = widget.onInsertActivity;
    final order = (_deletedSlotIndex ?? 0) + 1;
    if (insert == null) {
      _closeDeletedSlot();
      return;
    }
    final added = await insert(day, order);
    if (!mounted || added == null) return;
    setState(() {
      final list = [...?_insertedByDay[day.dayNumber], added];
      _insertedByDay[day.dayNumber] = list;
      _deletedSlotDay = null;
      _deletedSlotIndex = null;
    });
  }

  Widget _buildLockedDayCard(PlanningLockedDay? lockedDay) {
    final title = lockedDay?.title ?? 'Dia Bloqueado';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TwoGoSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: TwoGoColors.neutral900,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_rounded,
              color: TwoGoColors.brandLime,
              size: 32,
            ),
          ),
          const SizedBox(height: TwoGoSpacing.md),
          Text(
            title,
            style: TwoGoTypography.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: TwoGoColors.neutral900,
            ),
          ),
          if (lockedDay?.date != null &&
              lockedDay!.date!.trim().isNotEmpty) ...[
            const SizedBox(height: TwoGoSpacing.xs),
            Text(
              PlanningPreviewDayChips.formatDayChipLabel(
                lockedDay.date,
                lockedDay.dayNumber,
              ),
              style: TwoGoTypography.bodySmall.copyWith(
                color: TwoGoColors.neutral600,
              ),
            ),
          ],
          const SizedBox(height: TwoGoSpacing.xs),
          Text(
            'Desbloqueie o acesso completo para visualizar as atividades deste dia.',
            textAlign: TextAlign.center,
            style: TwoGoTypography.bodyMedium.copyWith(
              color: TwoGoColors.neutral700,
            ),
          ),
          const SizedBox(height: TwoGoSpacing.lg),
          TwoGoButton(
            text: 'Aproveitar',
            onPressed: () {
              _bloc.add(const OpenPaywallEvent(source: 'LOCKED_DAY'));
            },
          ),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.destinationName,
    required this.onBack,
    this.coverImage,
    this.coverImageFallback,
    this.coverImageUrl,
    this.coverImageProviderBuilder,
    this.onShare,
  });

  final ImageProvider? coverImage;
  final ImageProvider? coverImageFallback;
  final String? coverImageUrl;
  final String destinationName;
  final VoidCallback onBack;
  final ImageProvider Function(String url)? coverImageProviderBuilder;
  final VoidCallback? onShare;

  ImageProvider? get _image {
    if (coverImage != null) return coverImage;
    final url = coverImageUrl?.trim();
    if (url == null || url.isEmpty) return null;
    return coverImageProviderBuilder?.call(url) ?? NetworkImage(url);
  }

  Widget _coverLayer(ImageProvider image, {ImageProvider? fallback}) {
    return Image(
      image: image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        if (fallback != null) {
          return Image(
            image: fallback,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallbackBg(),
          );
        }
        return _fallbackBg();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final image = _image;
    // Design hero content ~182–220pt below status.
    return SizedBox(
      height: 220 + topPad,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            _coverLayer(image, fallback: coverImageFallback)
          else if (coverImageFallback != null)
            _coverLayer(coverImageFallback!)
          else
            _fallbackBg(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x00000000),
                  Color(0x99000000),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          Positioned(
            top: topPad + TwoGoSpacing.xs,
            left: TwoGoSpacing.sm,
            right: TwoGoSpacing.sm,
            child: Row(
              children: [
                _RoundIconButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: onBack,
                ),
                const Spacer(),
                // Edit / PDF stay blocked; Share unlocks when [onShare] is set.
                const _RoundIconButton(
                  icon: Icons.edit_outlined,
                  iconColor: Color(0xFFF5C518),
                  enabled: false,
                ),
                const SizedBox(width: TwoGoSpacing.xs),
                const _RoundIconButton(
                  icon: Icons.picture_as_pdf_outlined,
                  iconColor: Color(0xFFE53935),
                  enabled: false,
                ),
                const SizedBox(width: TwoGoSpacing.xs),
                _RoundIconButton(
                  icon: Icons.ios_share_rounded,
                  enabled: onShare != null,
                  onPressed: onShare,
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            bottom: TwoGoSpacing.md,
            right: 24,
            child: Text(
              destinationName,
              style: TwoGoTypography.headlineLarge.copyWith(
                color: TwoGoColors.contentInverse,
                fontWeight: FontWeight.w800,
                // Design destination name reads ~28pt (headlineLarge is 24).
                fontSize: 28,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackBg() {
    return const ColoredBox(
      color: TwoGoColors.neutral800,
      child: Center(
        child: Icon(
          Icons.landscape_outlined,
          size: 64,
          color: TwoGoColors.neutral500,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    this.onPressed,
    this.iconColor,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = (iconColor ?? TwoGoColors.neutral900).withValues(
      alpha: enabled ? 1 : 0.38,
    );
    return Opacity(
      opacity: enabled ? 1 : 0.72,
      child: Material(
        color: TwoGoColors.neutral0.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}

class _MapFab extends StatelessWidget {
  const _MapFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TwoGoColors.neutral900,
      borderRadius: BorderRadius.circular(999),
      elevation: 6,
      shadowColor: Colors.black45,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.map_outlined,
                size: 18,
                color: TwoGoColors.contentInverse,
              ),
              const SizedBox(width: 8),
              Text(
                'Mapa',
                style: TwoGoTypography.labelLarge.copyWith(
                  color: TwoGoColors.contentInverse,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewDeletedSlot extends StatelessWidget {
  const _PreviewDeletedSlot({required this.onReorder, required this.onInsert});

  final VoidCallback onReorder;
  final VoidCallback onInsert;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 36, bottom: 12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEBE9E6),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFB7B3AE)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: onReorder,
                child: const Text('Reorganizar roteiro'),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: onInsert,
                child: const Text('Inserir nova atividade'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
