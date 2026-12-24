import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import '../widgets/weight_dialogs.dart';
import 'animal_detail_screen.dart';

enum _HerdFilter { active, needsWeighIn, targetReached, soldArchived, all }

enum _HerdSort { recent, heaviest, highestGain, tagAsc }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onStartCapture,
  });

  final void Function({int? preselectedAnimalId}) onStartCapture;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';
  _HerdFilter _filter = _HerdFilter.active;
  _HerdSort _sort = _HerdSort.recent;

  int? _spotlightAnimalId;
  final Map<int, Animal> _spotlightDetails = {};
  int? _loadingSpotlightId;

  Future<void> _ensureSpotlightLoaded(int animalId, {bool force = false}) async {
    if (!force && _spotlightDetails.containsKey(animalId)) return;
    if (_loadingSpotlightId == animalId) return;
    _loadingSpotlightId = animalId;
    final detail = await context.read<AppState>().fetchAnimalDetail(animalId);
    if (!mounted) return;
    setState(() {
      if (detail != null) {
        _spotlightDetails[animalId] = detail;
      }
      if (_loadingSpotlightId == animalId) {
        _loadingSpotlightId = null;
      }
    });
  }

  Future<void> _handleRefresh() async {
    final state = context.read<AppState>();
    await state.refreshHerd();
    _spotlightDetails.clear();
    final picked = _resolveSpotlightCandidate(state.animals);
    if (picked != null) {
      await _ensureSpotlightLoaded(picked.id, force: true);
    }
  }

  Animal? _resolveSpotlightCandidate(List<Animal> animals) {
    if (animals.isEmpty) return null;
    if (_spotlightAnimalId != null) {
      for (final a in animals) {
        if (a.id == _spotlightAnimalId) return a;
      }
    }
    final weighed = animals.where((a) => a.measurementCount > 0).toList();
    if (weighed.isNotEmpty) {
      weighed.sort((a, b) {
        final cCmp = b.measurementCount.compareTo(a.measurementCount);
        if (cCmp != 0) return cCmp;
        final aAt = a.latestMeasuredAt ?? a.createdAt;
        final bAt = b.latestMeasuredAt ?? b.createdAt;
        return bAt.compareTo(aAt);
      });
      return weighed.first;
    }
    return animals.first;
  }

  Future<void> _openAddAnimalDialog(BuildContext context) async {
    final created = await showAnimalProfileFormDialog(context);
    if (created != null && mounted) {
      setState(() {
        _spotlightAnimalId = created.id;
      });
      await _ensureSpotlightLoaded(created.id, force: true);
    }
  }

  Future<void> _openLogRealWeightFromHerd({
    int? preselectedAnimalId,
    MeasurementRecord? existingRecord,
  }) async {
    final state = context.read<AppState>();
    final defaultId =
        preselectedAnimalId ??
        (state.activeHerdAnimals.isNotEmpty
            ? state.activeHerdAnimals.first.id
            : null);
    final saved = await showLogRealWeightDialog(
      context,
      preselectedAnimalId: defaultId,
      existingRecord: existingRecord,
      onCreateNewAnimal: (ctx) =>
          showAnimalProfileFormDialog(ctx, allowInitialWeight: false),
    );
    if (saved != null && mounted && saved.animalId != null) {
      _spotlightDetails.remove(saved.animalId);
      setState(() => _spotlightAnimalId = saved.animalId);
      await _ensureSpotlightLoaded(saved.animalId!, force: true);
    }
  }

  Future<void> _openAnimalDetail(Animal animal) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnimalDetailScreen(
          animalId: animal.id,
          initialTag: animal.tag,
          onWeighAnimal: () {
            Navigator.of(context).pop();
            widget.onStartCapture(preselectedAnimalId: animal.id);
          },
        ),
      ),
    );
    if (mounted) {
      _spotlightDetails.remove(animal.id);
      if (_spotlightAnimalId == animal.id) {
        await _ensureSpotlightLoaded(animal.id, force: true);
      }
    }
  }

  Future<void> _showExportCsvDialog(BuildContext context) async {
    final state = context.read<AppState>();
    final csv = state.buildHerdCsv();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = HigColors.of(ctx);
        return AlertDialog(
          backgroundColor: c.cardSolid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Herd Report Copied (CSV)'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 340),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Copied ${state.animals.length} cattle profile${state.animals.length == 1 ? '' : 's'} to your clipboard in ${state.weightUnit.fullName}. Paste directly into Excel, Google Sheets, Notes, or WhatsApp.',
                  style: TextStyle(
                    color: c.secondaryLabel,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.surfaceWell,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        csv,
                        style: TextStyle(
                          color: c.label,
                          fontSize: 12,
                          fontFamily: 'monospace',
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showLinkQuickWeighDialog(MeasurementRecord rec) async {
    final state = context.read<AppState>();
    final unit = state.weightUnit;
    int? chosenId = state.animals.isNotEmpty ? state.animals.first.id : null;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            final c = HigColors.of(ctx);
            return AlertDialog(
              backgroundColor: c.cardSolid,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Link Weighing to Ear Tag'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Assign this ${unit.formatKg(rec.predictedKg)} weighing to a saved cattle profile to track its growth over time.',
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 13.6,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (state.animals.isNotEmpty)
                      DropdownButtonFormField<int>(
                        initialValue: chosenId,
                        decoration: const InputDecoration(
                          labelText: 'Select Cattle Profile',
                        ),
                        items: [
                          for (final a in state.animals)
                            DropdownMenuItem<int>(
                              value: a.id,
                              child: Text(
                                a.breed != null && a.breed!.isNotEmpty
                                    ? '${a.tag} (${a.breed})'
                                    : a.tag,
                              ),
                            ),
                        ],
                        onChanged: (v) => setLocal(() => chosenId = v),
                      ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.pop(ctx, 'create_new'),
                        icon: const Icon(CupertinoIcons.plus_circle, size: 16),
                        label: const Text('Create New Ear Tag Profile'),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('Cancel'),
                ),
                if (state.animals.isNotEmpty)
                  FilledButton(
                    onPressed: chosenId == null
                        ? null
                        : () => Navigator.pop(ctx, 'link_existing'),
                    child: const Text('Link'),
                  ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || action == null) return;
    int? finalAnimalId = chosenId;
    if (action == 'create_new') {
      final created = await showAnimalProfileFormDialog(context);
      if (created == null || !mounted) return;
      finalAnimalId = created.id;
    }
    if (finalAnimalId != null) {
      await state.updateMeasurementRecord(
        measurementId: rec.id,
        payload: {'animal_id': finalAnimalId},
      );
      _spotlightDetails.remove(finalAnimalId);
      await _ensureSpotlightLoaded(finalAnimalId, force: true);
    }
  }

  List<Animal> _applyFilterAndSort(List<Animal> source) {
    final q = _query.trim().toLowerCase();
    final filtered = source.where((a) {
      final matchesFilter = switch (_filter) {
        _HerdFilter.active => a.status.isActiveInHerd,
        _HerdFilter.needsWeighIn => a.needsWeighIn,
        _HerdFilter.targetReached => a.targetReached,
        _HerdFilter.soldArchived => !a.status.isActiveInHerd,
        _HerdFilter.all => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return a.tag.toLowerCase().contains(q) ||
          (a.breed?.toLowerCase().contains(q) ?? false) ||
          (a.category?.toLowerCase().contains(q) ?? false) ||
          (a.notes?.toLowerCase().contains(q) ?? false);
    }).toList();

    switch (_sort) {
      case _HerdSort.recent:
        filtered.sort((a, b) {
          final aAt = a.latestMeasuredAt ?? a.createdAt;
          final bAt = b.latestMeasuredAt ?? b.createdAt;
          return bAt.compareTo(aAt);
        });
      case _HerdSort.heaviest:
        filtered.sort(
          (a, b) =>
              (b.latestWeightKg ?? -1).compareTo(a.latestWeightKg ?? -1),
        );
      case _HerdSort.highestGain:
        filtered.sort(
          (a, b) => (b.totalGainKg ?? -999999).compareTo(
            a.totalGainKg ?? -999999,
          ),
        );
      case _HerdSort.tagAsc:
        filtered.sort(
          (a, b) => a.tag.toLowerCase().compareTo(b.tag.toLowerCase()),
        );
    }
    return filtered;
  }

  String _fmtRecency(Animal a) {
    if (a.latestMeasuredAt == null || a.daysSinceWeighed == null) {
      return 'Not weighed yet';
    }
    final d = a.daysSinceWeighed!;
    if (d == 0) return 'Weighed today';
    if (d == 1) return 'Weighed yesterday';
    return a.needsWeighIn ? '${d}d ago · Checkup due' : '${d}d ago';
  }

  String _fmtShortDate(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final unit = state.weightUnit;

    final activeAnimals = state.activeHerdAnimals;
    final avgKg = state.averageHerdWeightKg;
    final avgConverted = avgKg != null ? unit.fromKg(avgKg) : null;
    final totalHerdKg = state.totalActiveHerdWeightKg;
    final herdGainKg = state.totalHerdGainKg;
    final herdGainConverted = herdGainKg != null
        ? unit.fromKg(herdGainKg)
        : null;
    final avgAdgKg = state.averageHerdDailyGainKg;
    final dueCount = state.needsWeighInCount;
    final targetMetCount = state.targetReachedCount;
    final soldArchivedCount = state.animals.length - activeAnimals.length;

    // Auto-switch from Active filter if user only has Sold/Archived cattle
    final effectiveFilter =
        (_filter == _HerdFilter.active &&
            activeAnimals.isEmpty &&
            state.animals.isNotEmpty)
        ? _HerdFilter.all
        : _filter;
    if (effectiveFilter != _filter) {
      _filter = effectiveFilter;
    }

    final filtered = _applyFilterAndSort(state.animals);
    final spotlightCandidate = _resolveSpotlightCandidate(state.animals);
    if (spotlightCandidate != null &&
        !_spotlightDetails.containsKey(spotlightCandidate.id) &&
        _loadingSpotlightId != spotlightCandidate.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _ensureSpotlightLoaded(spotlightCandidate.id);
        }
      });
    }

    final spotlightDetail = spotlightCandidate != null
        ? _spotlightDetails[spotlightCandidate.id]
        : null;

    final viewportW = MediaQuery.sizeOf(context).width;
    final isMobile = viewportW < 600;
    final horizontalPad = isMobile
        ? 16.0
        : (viewportW * 0.035).clamp(18.0, 42.0);
    final gridGap = isMobile ? 12.0 : 16.0;
    final animalById = {for (final a in state.animals) a.id: a};

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          horizontalPad,
          isMobile ? 18 : 34,
          horizontalPad,
          64,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1340),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: HigPageHeader(
                      eyebrow: 'Herd Management',
                      title: 'My Herd',
                      subtitle: state.currentUser != null
                          ? 'Welcome, ${state.currentUser!.fullName} — track cattle growth, daily weight gain, and market targets in ${unit.fullName.toLowerCase()}.'
                          : 'Track cattle profiles, growth trends, and photo weighings.',
                      trailing: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          HigButton(
                            label: '+ Log Real Weight',
                            icon: CupertinoIcons.plus_circle,
                            secondary: true,
                            expand: false,
                            height: isMobile ? 42 : 48,
                            onPressed: () => _openLogRealWeightFromHerd(),
                          ),
                          HigButton(
                            label: 'Weigh With Photo',
                            icon: CupertinoIcons.viewfinder,
                            expand: false,
                            height: isMobile ? 42 : 48,
                            onPressed: () => widget.onStartCapture(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 7-col Animal Growth Spotlight + 5-col 2x2 Herd Management Stats
                  FadeSlideIn(
                    delayMs: 60,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth >= 860;
                        final chartTile = _buildSpotlightChartTile(
                          context: context,
                          c: c,
                          state: state,
                          unit: unit,
                          spotlight: spotlightDetail ?? spotlightCandidate,
                          hasLoadedDetail: spotlightDetail != null,
                        );

                        final statGrid = Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.tag,
                                    tint: c.accent,
                                    label: 'Active Herd',
                                    value: '${activeAnimals.length}',
                                    numericValue: activeAnimals.length
                                        .toDouble(),
                                    unit: 'head',
                                    caption: totalHerdKg > 0
                                        ? 'Total ${unit.formatKg(totalHerdKg)}'
                                        : '${state.animals.length} saved profiles',
                                    onTap: state.animals.isNotEmpty
                                        ? () => setState(
                                            () => _filter = _HerdFilter.active,
                                          )
                                        : null,
                                  ),
                                ),
                                SizedBox(width: gridGap),
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.gauge,
                                    tint: c.amber,
                                    label: 'Average Weight',
                                    value: avgConverted != null
                                        ? avgConverted.toStringAsFixed(
                                            unit.decimals,
                                          )
                                        : '—',
                                    numericValue: avgConverted,
                                    decimals: unit.decimals,
                                    unit: avgConverted != null
                                        ? unit.symbol
                                        : null,
                                    caption: activeAnimals.isNotEmpty
                                        ? 'Active weighed cattle'
                                        : 'Recent weighings',
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: gridGap),
                            Row(
                              children: [
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.graph_circle_fill,
                                    tint: c.indigo,
                                    label: 'Tracked Herd Gain',
                                    value: herdGainConverted != null
                                        ? '${herdGainConverted >= 0 ? '+' : ''}${herdGainConverted.toStringAsFixed(unit.decimals)}'
                                        : '—',
                                    unit: herdGainConverted != null
                                        ? unit.symbol
                                        : null,
                                    caption: avgAdgKg != null
                                        ? 'Avg ${avgAdgKg >= 0 ? '+' : ''}${unit.fromKg(avgAdgKg).toStringAsFixed(unit.decimals + 1)} ${unit.symbol}/d'
                                        : 'Weigh 2+ times to track',
                                  ),
                                ),
                                SizedBox(width: gridGap),
                                Expanded(
                                  child: HigStatCard(
                                    icon: dueCount > 0
                                        ? CupertinoIcons.clock_fill
                                        : CupertinoIcons.checkmark_seal_fill,
                                    tint: dueCount > 0 ? c.amber : c.cyan,
                                    label: 'Needs Weigh-In',
                                    value: '$dueCount',
                                    numericValue: dueCount.toDouble(),
                                    unit: 'head',
                                    caption: dueCount > 0
                                        ? 'Unweighed or 14+ days'
                                        : 'All active cattle current',
                                    onTap: state.animals.isNotEmpty
                                        ? () => setState(
                                            () => _filter =
                                                _HerdFilter.needsWeighIn,
                                          )
                                        : () => widget.onStartCapture(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );

                        if (!wide) {
                          return Column(
                            children: [
                              statGrid,
                              const SizedBox(height: 20),
                              chartTile,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: chartTile),
                            const SizedBox(width: 24),
                            Expanded(flex: 5, child: statGrid),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Herd Toolbar: + Add Animal & Export CSV cleanly grouped with list controls
                  if (state.animals.isNotEmpty) ...[
                    Row(
                      children: [
                        Text(
                          'Cattle Profiles',
                          style: TextStyle(
                            color: c.label,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          onPressed: () => _showExportCsvDialog(context),
                          icon: Icon(
                            CupertinoIcons.square_arrow_up,
                            size: 15,
                            color: c.secondaryLabel,
                          ),
                          label: Text(
                            'Export CSV',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        HigButton(
                          label: '+ Add Animal',
                          secondary: true,
                          expand: false,
                          height: 38,
                          onPressed: () => _openAddAnimalDialog(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (ctx, cns) {
                        final compact = cns.maxWidth < 560;
                        final searchField = TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: const InputDecoration(
                            hintText:
                                'Search ear tag, breed, category, or notes...',
                            prefixIcon: Icon(CupertinoIcons.search, size: 18),
                          ),
                        );
                        final sortButton = _SortSelectorButton(
                          current: _sort,
                          onChanged: (s) => setState(() => _sort = s),
                        );
                        if (compact) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              searchField,
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: _buildFilterChipsRow(
                                        c: c,
                                        activeCount: activeAnimals.length,
                                        dueCount: dueCount,
                                        targetMetCount: targetMetCount,
                                        soldArchivedCount: soldArchivedCount,
                                        totalCount: state.animals.length,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  sortButton,
                                ],
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: searchField),
                                const SizedBox(width: 12),
                                sortButton,
                              ],
                            ),
                            const SizedBox(height: 12),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: _buildFilterChipsRow(
                                c: c,
                                activeCount: activeAnimals.length,
                                dueCount: dueCount,
                                targetMetCount: targetMetCount,
                                soldArchivedCount: soldArchivedCount,
                                totalCount: state.animals.length,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Herd Cattle List
                  FadeSlideIn(
                    delayMs: 120,
                    child: state.animals.isEmpty
                        ? BentoTile(
                            eyebrow: 'Welcome to KiloMoo',
                            title: 'Start Tracking Your Herd',
                            subtitle:
                                'Create ear-tag profiles to monitor weight gain, daily growth rate, and market targets — or jump straight into Weigh Cattle to measure photos right away.',
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                HigButton(
                                  label: 'Weigh With Photo',
                                  icon: CupertinoIcons.viewfinder,
                                  expand: false,
                                  onPressed: () => widget.onStartCapture(),
                                ),
                                HigButton(
                                  label: '+ Log Real Weight',
                                  icon: CupertinoIcons.plus_circle,
                                  secondary: true,
                                  expand: false,
                                  onPressed: () => _openLogRealWeightFromHerd(),
                                ),
                                HigButton(
                                  label: 'Add First Animal',
                                  icon: CupertinoIcons.plus,
                                  secondary: true,
                                  expand: false,
                                  onPressed: () =>
                                      _openAddAnimalDialog(context),
                                ),
                              ],
                            ),
                          )
                        : (filtered.isEmpty
                              ? HigSection(
                                  padding: const EdgeInsets.all(26),
                                  children: [
                                    Column(
                                      children: [
                                        Text(
                                          _query.trim().isNotEmpty
                                              ? 'No cattle matched "$_query" in this view.'
                                              : 'No cattle in this filter right now.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: c.secondaryLabel,
                                          ),
                                        ),
                                        if (_filter != _HerdFilter.all) ...[
                                          const SizedBox(height: 10),
                                          TextButton(
                                            onPressed: () => setState(
                                              () => _filter = _HerdFilter.all,
                                            ),
                                            child: const Text(
                                              'Show All Cattle',
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                )
                              : HigSection(
                                  header:
                                      '${_filterHeading(_filter)} (${filtered.length})',
                                  children: filtered
                                      .map(
                                        (animal) => _buildAnimalRow(
                                          context,
                                          animal,
                                          unit,
                                          c,
                                        ),
                                      )
                                      .toList(),
                                )),
                  ),

                  // Recent Weighings + 1-Tap Quick Weigh Linking
                  if (state.recentMeasurements.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      delayMs: 160,
                      child: HigSection(
                        header:
                            'Recent Weighings (${state.recentMeasurements.length})',
                        footer:
                            'Tap + Real Weight on any photo estimate to log or compare its physical weight, or Link Tag to assign an ear tag.',
                        children: state.recentMeasurements.take(8).map((m) {
                          final linked = m.animalId != null
                              ? animalById[m.animalId]
                              : null;
                          final dateLabel = _fmtShortDate(m.createdAt);
                          final needsReal = !m.isManual && m.actualKg == null;
                          return HigRow(
                            icon: m.isManual || m.actualKg != null
                                ? CupertinoIcons.checkmark_seal_fill
                                : CupertinoIcons.gauge,
                            iconTint: m.isManual || m.actualKg != null
                                ? c.amber
                                : c.indigo,
                            title: m.isManual
                                ? '${unit.formatKg(m.effectiveKg)} (Real)'
                                : (m.actualKg != null
                                      ? '${unit.formatKg(m.actualKg!)} (Real)'
                                      : '${unit.formatKg(m.predictedKg)} (Photo est.)'),
                            subtitle: [
                              linked != null ? linked.tag : 'Unlinked Quick Weigh',
                              dateLabel,
                              m.isManual
                                  ? 'Logged without photo'
                                  : '${m.stickerCm.toStringAsFixed(1)} cm sticker',
                              if (!m.isManual && m.actualKg != null)
                                'AI ${unit.formatKg(m.predictedKg)}',
                              if (m.notes != null && m.notes!.isNotEmpty)
                                m.notes!,
                            ].join('  •  '),
                            trailing: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (needsReal)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: c.accentSubtle,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 5,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                    onPressed: () =>
                                        _openLogRealWeightFromHerd(
                                          existingRecord: m,
                                        ),
                                    child: Text(
                                      '+ Real Weight',
                                      style: TextStyle(
                                        color: c.accent,
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (linked == null)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                    ),
                                    onPressed: () =>
                                        _showLinkQuickWeighDialog(m),
                                    child: Text(
                                      'Link Tag',
                                      style: TextStyle(
                                        color: c.secondaryLabel,
                                        fontSize: 12.4,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            onTap: linked != null
                                ? () => _openAnimalDetail(linked)
                                : () => _openLogRealWeightFromHerd(
                                    existingRecord: m,
                                  ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _filterHeading(_HerdFilter f) => switch (f) {
    _HerdFilter.active => 'Active Cattle',
    _HerdFilter.needsWeighIn => 'Cattle Needing Weigh-In',
    _HerdFilter.targetReached => 'Target Reached',
    _HerdFilter.soldArchived => 'Sold & Archived Cattle',
    _HerdFilter.all => 'All Saved Cattle',
  };

  Widget _buildFilterChipsRow({
    required HigColors c,
    required int activeCount,
    required int dueCount,
    required int targetMetCount,
    required int soldArchivedCount,
    required int totalCount,
  }) {
    final items = <(_HerdFilter, String)>[
      (_HerdFilter.active, 'Active ($activeCount)'),
      (_HerdFilter.needsWeighIn, 'Needs Weigh-In ($dueCount)'),
      if (targetMetCount > 0 || _filter == _HerdFilter.targetReached)
        (_HerdFilter.targetReached, 'Target Met ($targetMetCount)'),
      if (soldArchivedCount > 0 || _filter == _HerdFilter.soldArchived)
        (_HerdFilter.soldArchived, 'Sold / Archived ($soldArchivedCount)'),
      (_HerdFilter.all, 'All ($totalCount)'),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _FilterPill(
            label: items[i].$2,
            selected: _filter == items[i].$1,
            onTap: () => setState(() => _filter = items[i].$1),
          ),
          if (i < items.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }

  Widget _buildSpotlightChartTile({
    required BuildContext context,
    required HigColors c,
    required AppState state,
    required WeightUnit unit,
    required Animal? spotlight,
    required bool hasLoadedDetail,
  }) {
    // Fallback if user has not created any animal profiles yet
    if (spotlight == null) {
      final quickSeries = state.recentMeasurements.reversed
          .map((m) => unit.fromKg(m.effectiveKg))
          .toList();
      return BentoTile(
        eyebrow: 'Recent Weighings',
        title: 'Quick Weigh Snapshot (${unit.symbol})',
        subtitle:
            'Add an animal ear tag to track individual cattle weight gain curves.',
        child: AnimatedWeightSplineChart(
          values: quickSeries,
          emptyMessage:
              'Weigh a photo or add an animal profile to see weight trends here.',
          height: 195,
        ),
      );
    }

    final switchableAnimals = state.animals
        .where((a) => a.measurementCount > 0 || a.id == spotlight.id)
        .take(8)
        .toList();

    final records = spotlight.measurements;
    final chronologicalRecords = records.reversed.toList();
    final series = hasLoadedDetail
        ? chronologicalRecords.map((m) => unit.fromKg(m.effectiveKg)).toList()
        : (spotlight.latestWeightKg != null
              ? [unit.fromKg(spotlight.latestWeightKg!)]
              : <double>[]);
    final scalePts = hasLoadedDetail
        ? chronologicalRecords
              .map(
                (m) => (!m.isManual && m.actualKg != null)
                    ? unit.fromKg(m.predictedKg)
                    : null,
              )
              .toList()
        : const <double?>[];
    final targetVal = spotlight.targetWeightKg != null
        ? unit.fromKg(spotlight.targetWeightKg!)
        : null;

    final gainSummary = spotlight.totalGainKg != null
        ? '${spotlight.totalGainKg! >= 0 ? '+' : ''}${unit.formatKg(spotlight.totalGainKg!)} net change'
        : '${spotlight.measurementCount} weighing${spotlight.measurementCount == 1 ? '' : 's'}';

    return BentoTile(
      eyebrow: 'Animal Growth Spotlight',
      title: '${spotlight.tag} Growth (${unit.symbol})',
      subtitle: [
        if (spotlight.category != null && spotlight.category!.isNotEmpty)
          spotlight.category!,
        if (spotlight.breed != null && spotlight.breed!.isNotEmpty)
          spotlight.breed!,
        gainSummary,
      ].join('  •  '),
      trailing: TextButton.icon(
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        onPressed: () => _openAnimalDetail(spotlight),
        icon: Icon(
          CupertinoIcons.arrow_up_right_square,
          size: 15,
          color: c.accent,
        ),
        label: Text(
          'Open Profile',
          style: TextStyle(
            color: c.accent,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (switchableAnimals.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < switchableAnimals.length; i++) ...[
                    _FilterPill(
                      label: switchableAnimals[i].tag,
                      selected: switchableAnimals[i].id == spotlight.id,
                      onTap: () {
                        final chosen = switchableAnimals[i];
                        setState(() => _spotlightAnimalId = chosen.id);
                        _ensureSpotlightLoaded(chosen.id);
                      },
                    ),
                    if (i < switchableAnimals.length - 1)
                      const SizedBox(width: 7),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          AnimatedWeightSplineChart(
            values: series,
            secondaryValues: scalePts,
            targetValue: targetVal,
            startLabel: chronologicalRecords.isNotEmpty
                ? _fmtShortDate(chronologicalRecords.first.createdAt)
                : null,
            endLabel: chronologicalRecords.length >= 2
                ? _fmtShortDate(chronologicalRecords.last.createdAt)
                : null,
            emptyMessage:
                '${spotlight.tag} has not been weighed yet. Tap Weigh Cattle to record its first weight.',
            height: 180,
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalRow(
    BuildContext context,
    Animal animal,
    WeightUnit unit,
    HigColors c,
  ) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final gainKg = animal.totalGainKg;
    final gainConv = gainKg != null ? unit.fromKg(gainKg) : null;
    final targetPct = animal.targetProgress;

    final metaParts = <String>[
      if (animal.category != null && animal.category!.isNotEmpty)
        animal.category!,
      if (animal.breed != null && animal.breed!.isNotEmpty) animal.breed!,
      '${animal.measurementCount} weighing${animal.measurementCount == 1 ? '' : 's'}',
      _fmtRecency(animal),
    ];

    final statusBadge = animal.status != AnimalStatus.active
        ? Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: animal.status == AnimalStatus.readyForSale
                  ? c.amber.withValues(alpha: 0.15)
                  : c.surfaceWell,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              animal.status.label,
              style: TextStyle(
                color: animal.status == AnimalStatus.readyForSale
                    ? c.amber
                    : c.secondaryLabel,
                fontSize: 11.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openAnimalDetail(animal),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 22,
            vertical: isMobile ? 14 : 16,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                animal.needsWeighIn
                    ? CupertinoIcons.clock
                    : CupertinoIcons.tag,
                size: 20,
                color: animal.needsWeighIn ? c.amber : c.accent,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            animal.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.label,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        ?statusBadge,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join('  •  '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.secondaryLabel,
                        fontSize: 13.4,
                        height: 1.38,
                      ),
                    ),
                    if (animal.notes != null && animal.notes!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        animal.notes!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.tertiaryLabel,
                          fontSize: 12.4,
                        ),
                      ),
                    ],
                    if (targetPct != null &&
                        animal.targetWeightKg != null) ...[
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: targetPct,
                                minHeight: 5,
                                backgroundColor: c.surfaceWell,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  animal.targetReached ? c.amber : c.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(targetPct * 100).round()}% of ${unit.formatKg(animal.targetWeightKg!)}',
                            style: TextStyle(
                              color: animal.targetReached
                                  ? c.amber
                                  : c.tertiaryLabel,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (animal.latestWeightKg != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceWell,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        unit.formatKg(animal.latestWeightKg!),
                        style: TextStyle(
                          color: c.label,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    Text(
                      'Unweighed',
                      style: TextStyle(
                        color: c.tertiaryLabel,
                        fontSize: 12.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (gainConv != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${gainConv >= 0 ? '+' : ''}${gainConv.toStringAsFixed(unit.decimals)} ${unit.symbol}',
                      style: TextStyle(
                        color: gainConv >= 0 ? c.accent : c.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Weigh ${animal.tag}',
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    widget.onStartCapture(preselectedAnimalId: animal.id),
                icon: Icon(
                  CupertinoIcons.viewfinder,
                  size: 18,
                  color: c.accent,
                ),
              ),
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: c.tertiaryLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7.5),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.card,
          borderRadius: BorderRadius.circular(99),
          boxShadow: selected ? null : c.cardShadow,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : c.secondaryLabel,
            fontSize: 12.8,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SortSelectorButton extends StatelessWidget {
  const _SortSelectorButton({
    required this.current,
    required this.onChanged,
  });

  final _HerdSort current;
  final ValueChanged<_HerdSort> onChanged;

  String _label(_HerdSort s) => switch (s) {
    _HerdSort.recent => 'Recent Activity',
    _HerdSort.heaviest => 'Heaviest First',
    _HerdSort.highestGain => 'Highest Gain',
    _HerdSort.tagAsc => 'Ear Tag (A–Z)',
  };

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    return PopupMenuButton<_HerdSort>(
      initialValue: current,
      onSelected: onChanged,
      color: c.cardSolid,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (ctx) => [
        for (final s in _HerdSort.values)
          PopupMenuItem<_HerdSort>(
            value: s,
            child: Row(
              children: [
                Icon(
                  current == s
                      ? CupertinoIcons.checkmark_alt
                      : CupertinoIcons.arrow_up_arrow_down,
                  size: 15,
                  color: current == s ? c.accent : c.tertiaryLabel,
                ),
                const SizedBox(width: 8),
                Text(
                  _label(s),
                  style: TextStyle(
                    color: c.label,
                    fontWeight: current == s
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(13),
          boxShadow: c.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.arrow_up_arrow_down,
              size: 15,
              color: c.accent,
            ),
            const SizedBox(width: 7),
            Text(
              _label(current),
              style: TextStyle(
                color: c.label,
                fontSize: 13.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
