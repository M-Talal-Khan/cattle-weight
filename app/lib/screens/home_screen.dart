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
        title: const Text('Register Cattle'),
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
                  labelText: 'Ear Tag / Identifier *',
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
    final avgKg = state.averageHerdWeightKg;
    final chartSeries = state.recentMeasurements.reversed
        .map((m) => m.predictedKg)
        .toList();

    final filtered = state.animals.where((a) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return a.tag.toLowerCase().contains(q) ||
          (a.breed?.toLowerCase().contains(q) ?? false);
    }).toList();

    return RefreshIndicator(
      onRefresh: state.refreshHerd,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(26, 26, 26, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: HigPageHeader(
                      eyebrow: 'LONGITUDINAL HERD TELEMETRY',
                      title: 'Herd Overview',
                      subtitle: state.currentUser != null
                          ? 'Signed in as ${state.currentUser!.fullName} — monitor cattle profiles and recent estimations.'
                          : 'Monitor cattle profiles and calibrated weight measurements.',
                      trailing: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          HigButton(
                            label: 'Register Cattle',
                            icon: CupertinoIcons.plus,
                            secondary: true,
                            expand: false,
                            onPressed: () => _showAddAnimalDialog(context),
                          ),
                          HigButton(
                            label: 'Weigh Cattle',
                            icon: CupertinoIcons.viewfinder,
                            expand: false,
                            onPressed: () => widget.onStartCapture(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Asymmetric Bento Grid: 7-col Spline Chart + 5-col 2x2 Summary Cards
                  FadeSlideIn(
                    delayMs: 60,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final wide = constraints.maxWidth >= 860;
                        final chartTile = BentoTile(
                          eyebrow: 'Telemetry',
                          title: 'Recent Weight Trajectory (kg)',
                          subtitle:
                              'Chronological curve across your latest calibrated cattle weighings.',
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
                                    label: 'Registered Herd',
                                    value: '${state.animals.length}',
                                    numericValue: state.animals.length
                                        .toDouble(),
                                    unit: 'head',
                                    caption: 'Active ear tags',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.chart_bar,
                                    tint: c.indigo,
                                    label: 'Total Scans',
                                    value: '${state.totalWeighingsCount}',
                                    numericValue: state.totalWeighingsCount
                                        .toDouble(),
                                    caption: 'Saved measurements',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.gauge,
                                    tint: c.amber,
                                    label: 'Mean Weight',
                                    value: avgKg != null
                                        ? avgKg.toStringAsFixed(1)
                                        : '—',
                                    numericValue: avgKg,
                                    decimals: 1,
                                    unit: avgKg != null ? 'kg' : null,
                                    caption: 'Herd average',
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: HigStatCard(
                                    icon: CupertinoIcons.tray_full,
                                    tint: c.cyan,
                                    label: 'Active Queue',
                                    value:
                                        '${state.queueAwaitingApprovalCount + state.queueProcessingCount}',
                                    caption: 'In Weighing Studio',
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
                              const SizedBox(height: 16),
                              chartTile,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: chartTile),
                            const SizedBox(width: 16),
                            Expanded(flex: 5, child: statGrid),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (state.animals.isNotEmpty) ...[
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search registered cattle by tag or breed...',
                        prefixIcon: Icon(CupertinoIcons.search, size: 18),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  FadeSlideIn(
                    delayMs: 120,
                    child: state.animals.isEmpty
                        ? BentoTile(
                            eyebrow: 'Get Started',
                            title: 'No Registered Cattle Profiles Yet',
                            subtitle:
                                'Register an animal ear tag to track growth longitudinally, or open Weighing Studio to queue and weigh multiple cattle photos immediately.',
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                HigButton(
                                  label: 'Open Weighing Studio',
                                  icon: CupertinoIcons.viewfinder,
                                  expand: false,
                                  onPressed: () => widget.onStartCapture(),
                                ),
                                HigButton(
                                  label: 'Register Cattle Tag',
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
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    Text(
                                      'No cattle matched "$_query".',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: c.secondaryLabel),
                                    ),
                                  ],
                                )
                              : HigSection(
                                  header:
                                      'Registered Herd Profiles (${filtered.length})',
                                  children: filtered
                                      .map(
                                        (animal) =>
                                            _buildAnimalRow(context, animal, c),
                                      )
                                      .toList(),
                                )),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalRow(BuildContext context, Animal animal, HigColors c) {
    final weightBadge = animal.latestWeightKg != null
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 4.5,
            ),
            decoration: BoxDecoration(
              color: c.tertiaryFill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: c.separator),
            ),
            child: Text(
              '${animal.latestWeightKg!.toStringAsFixed(1)} kg',
              style: TextStyle(
                color: c.label,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        : Text(
            'Unweighed',
            style: TextStyle(color: c.tertiaryLabel, fontSize: 12.5),
          );

    return HigRow(
      icon: CupertinoIcons.tag,
      iconTint: c.accent,
      title: animal.tag,
      subtitle: [
        if (animal.breed != null && animal.breed!.isNotEmpty) animal.breed!,
        '${animal.measurementCount} scan${animal.measurementCount == 1 ? '' : 's'}',
      ].join(' • '),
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
