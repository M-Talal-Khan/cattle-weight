import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';
import 'animal_detail_screen.dart';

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

  Future<void> _showAddAnimalDialog(BuildContext context) async {
    final tagCtrl = TextEditingController();
    final breedCtrl = TextEditingController();
    final state = context.read<AppState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Cattle Profile'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tagCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Ear Tag / Name *',
                  hintText: 'e.g. COW-104',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: breedCtrl,
                decoration: const InputDecoration(
                  labelText: 'Breed (Optional)',
                  hintText: 'e.g. Sahiwal, Brahman, Crossbred',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true && tagCtrl.text.trim().isNotEmpty) {
      final created = await state.createAnimal(
        tag: tagCtrl.text.trim(),
        breed: breedCtrl.text.trim(),
      );
      if (created == null && context.mounted && state.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.errorMessage!)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final unit = state.weightUnit;
    final avgKg = state.averageHerdWeightKg;
    final avgConverted = avgKg != null ? unit.fromKg(avgKg) : null;
    final chartSeries = state.recentMeasurements.reversed
        .map((m) => unit.fromKg(m.predictedKg))
        .toList();

    final filtered = state.animals.where((a) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return a.tag.toLowerCase().contains(q) ||
          (a.breed?.toLowerCase().contains(q) ?? false);
    }).toList();

    final viewportW = MediaQuery.sizeOf(context).width;
    final isMobile = viewportW < 600;
    final horizontalPad = isMobile
        ? 16.0
        : (viewportW * 0.035).clamp(18.0, 42.0);
    final gridGap = isMobile ? 12.0 : 16.0;
    final animalById = {for (final a in state.animals) a.id: a};

    return RefreshIndicator(
      onRefresh: state.refreshHerd,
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
                      eyebrow: 'Herd Dashboard',
                      title: 'My Herd',
                      subtitle: state.currentUser != null
                          ? 'Welcome, ${state.currentUser!.fullName} — view your cattle and recent weights in ${unit.fullName.toLowerCase()}.'
                          : 'View your cattle profiles and recent photo weighings.',
                      trailing: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                            HigButton(
                              label: 'Add Animal',
                              icon: CupertinoIcons.plus,
                              secondary: true,
                              expand: false,
                              height: isMobile ? 42 : 48,
                              onPressed: () => _showAddAnimalDialog(context),
                            ),
                            HigButton(
                              label: 'Weigh Cattle',
                              icon: CupertinoIcons.viewfinder,
                              expand: false,
                              height: isMobile ? 42 : 48,
                              onPressed: () => widget.onStartCapture(),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // 7-col Weight Trend + 5-col 2x2 Summary Cards
                  FadeSlideIn(
                    delayMs: 60,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth >= 860;
                        final chartTile = BentoTile(
                          eyebrow: 'Recent History',
                          title: 'Weight Trend (${unit.symbol})',
                          subtitle:
                              'Your latest cattle photo weighings over time.',
                          child: AnimatedWeightSplineChart(
                            values: chartSeries,
                            height: 195,
                          ),
                        );

                        final statGrid = Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.tag,
                                    tint: c.accent,
                                    label: 'Saved Cattle',
                                    value: '${state.animals.length}',
                                    numericValue: state.animals.length
                                        .toDouble(),
                                    unit: 'head',
                                    caption: 'Ear-tag profiles',
                                  ),
                                ),
                                SizedBox(width: gridGap),
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.chart_bar,
                                    tint: c.indigo,
                                    label: 'Total Weighings',
                                    value: '${state.totalWeighingsCount}',
                                    numericValue: state.totalWeighingsCount
                                        .toDouble(),
                                    caption: 'Saved records',
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: gridGap),
                            Row(
                              children: [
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
                                    caption: 'Across your herd',
                                  ),
                                ),
                                SizedBox(width: gridGap),
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.photo_on_rectangle,
                                    tint: c.cyan,
                                    label: 'Photo Queue',
                                    value:
                                        '${state.queueAwaitingApprovalCount + state.queueProcessingCount}',
                                    caption: 'Open Weigh Cattle',
                                    onTap: () => widget.onStartCapture(),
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
                              const SizedBox(height: 22),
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

                  if (state.animals.isNotEmpty) ...[
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search cattle by ear tag or breed...',
                        prefixIcon: Icon(CupertinoIcons.search, size: 18),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  FadeSlideIn(
                    delayMs: 120,
                    child: state.animals.isEmpty
                        ? BentoTile(
                            eyebrow: 'Welcome to KiloMoo',
                            title: 'No Cattle Profiles Saved Yet',
                            subtitle:
                                'Add an animal ear tag to track weight gain over time, or jump straight into Weigh Cattle to measure photos right away.',
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                HigButton(
                                  label: 'Weigh Cattle Now',
                                  icon: CupertinoIcons.viewfinder,
                                  expand: false,
                                  onPressed: () => widget.onStartCapture(),
                                ),
                                HigButton(
                                  label: 'Add Ear Tag',
                                  icon: CupertinoIcons.plus,
                                  secondary: true,
                                  expand: false,
                                  onPressed: () =>
                                      _showAddAnimalDialog(context),
                                ),
                              ],
                            ),
                          )
                        : (filtered.isEmpty
                              ? HigSection(
                                  padding: const EdgeInsets.all(26),
                                  children: [
                                    Text(
                                      'No cattle matched "$_query".',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: c.secondaryLabel),
                                    ),
                                  ],
                                )
                              : HigSection(
                                  header: 'Saved Cattle (${filtered.length})',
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

                  if (state.recentMeasurements.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      delayMs: 160,
                      child: HigSection(
                        header:
                            'Recent Weighings (${state.recentMeasurements.length})',
                        children: state.recentMeasurements.take(6).map((m) {
                          final linked = m.animalId != null
                              ? animalById[m.animalId]
                              : null;
                          final dateLabel =
                              '${m.createdAt.year}-${m.createdAt.month.toString().padLeft(2, '0')}-${m.createdAt.day.toString().padLeft(2, '0')}';
                          return HigRow(
                            icon: CupertinoIcons.gauge,
                            iconTint: c.indigo,
                            title: unit.formatKg(m.predictedKg),
                            subtitle: [
                              linked != null ? linked.tag : 'Quick Weigh',
                              dateLabel,
                              '${m.stickerCm.toStringAsFixed(1)} cm sticker',
                              if (m.actualKg != null)
                                'Scale ${unit.formatKg(m.actualKg!)}',
                            ].join('  •  '),
                            onTap: linked != null
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AnimalDetailScreen(
                                          animalId: linked.id,
                                          initialTag: linked.tag,
                                          onWeighAnimal: () {
                                            Navigator.of(context).pop();
                                            widget.onStartCapture(
                                              preselectedAnimalId: linked.id,
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                  }
                                : null,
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

  Widget _buildAnimalRow(
    BuildContext context,
    Animal animal,
    WeightUnit unit,
    HigColors c,
  ) {
    final weightBadge = animal.latestWeightKg != null
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: c.surfaceWell,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              unit.formatKg(animal.latestWeightKg!),
              style: TextStyle(
                color: c.label,
                fontSize: 13.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : Text(
            'Not weighed yet',
            style: TextStyle(color: c.tertiaryLabel, fontSize: 13.2),
          );

    return HigRow(
      icon: CupertinoIcons.tag,
      iconTint: c.accent,
      title: animal.tag,
      subtitle: [
        if (animal.breed != null && animal.breed!.isNotEmpty) animal.breed!,
        '${animal.measurementCount} weighing${animal.measurementCount == 1 ? '' : 's'}',
      ].join('  •  '),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          weightBadge,
          const SizedBox(width: 8),
          Icon(CupertinoIcons.chevron_right, size: 14, color: c.tertiaryLabel),
        ],
      ),
      onTap: () async {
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
      },
    );
  }
}
