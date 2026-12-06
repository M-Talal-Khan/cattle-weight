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
        padding: const EdgeInsets.fromLTRB(26, 28, 26, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: HigPageHeader(
                      eyebrow: 'Livestock Analytics Command Center',
                      title: 'Herd Overview',
                      subtitle: state.currentUser != null
                          ? 'Welcome back, ${state.currentUser!.fullName} — monitor cattle growth and run AI weighings.'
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
                            icon: CupertinoIcons.viewfinder_circle_fill,
                            expand: false,
                            onPressed: () => widget.onStartCapture(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  FadeSlideIn(
                    delayMs: 70,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final cols = constraints.maxWidth >= 780 ? 4 : 2;
                        final cards = [
                          HigStatCard(
                            icon: CupertinoIcons.tag_fill,
                            tint: c.accent,
                            label: 'Registered Herd',
                            value: '${state.animals.length}',
                            numericValue: state.animals.length.toDouble(),
                            unit: 'head',
                            caption: 'Active ear tags',
                          ),
                          HigStatCard(
                            icon: CupertinoIcons.chart_bar_alt_fill,
                            tint: c.indigo,
                            label: 'Weighings Logged',
                            value: '${state.totalWeighingsCount}',
                            numericValue: state.totalWeighingsCount.toDouble(),
                            unit: 'scans',
                            caption: 'Calibrated records',
                          ),
                          HigStatCard(
                            icon: CupertinoIcons.gauge,
                            tint: c.amber,
                            label: 'Mean Herd Weight',
                            value: avgKg != null
                                ? avgKg.toStringAsFixed(1)
                                : '—',
                            numericValue: avgKg,
                            decimals: 1,
                            unit: avgKg != null ? 'kg' : null,
                            caption: 'Across latest scans',
                          ),
                          HigStatCard(
                            icon: CupertinoIcons.sparkles,
                            tint: c.cyan,
                            label: 'Inference Mode',
                            value: state.inferenceMode == 'real_models'
                                ? 'Live AI'
                                : 'Ready',
                            caption: state.inferenceMode == 'real_models'
                                ? 'YOLOv8 + DepthPro + LASSO'
                                : '${state.stickerDiameterCm.toStringAsFixed(1)} cm marker default',
                          ),
                        ];

                        if (cols == 4) {
                          return Row(
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                Expanded(child: cards[i]),
                                if (i < cards.length - 1)
                                  const SizedBox(width: 14),
                              ],
                            ],
                          );
                        }
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: cards[0]),
                                const SizedBox(width: 12),
                                Expanded(child: cards[1]),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: cards[2]),
                                const SizedBox(width: 12),
                                Expanded(child: cards[3]),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeSlideIn(
                    delayMs: 130,
                    child: HigSection(
                      header: 'Recent Herd Weight Trajectory (kg)',
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                      children: [
                        AnimatedWeightSplineChart(
                          values: chartSeries,
                          height: 170,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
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
                    delayMs: 180,
                    child: state.animals.isEmpty
                        ? HigSection(
                            glowColor: c.indigo,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 26,
                              vertical: 38,
                            ),
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: c.tertiaryFill,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: c.separator),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.viewfinder,
                                      color: c.label,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Start Your First AI Cattle Weighing',
                                    style: TextStyle(
                                      color: c.label,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Register an animal ear tag to track weight gain over time, or jump straight into Weigh Cattle using our built-in demo cattle photos!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: c.secondaryLabel,
                                      fontSize: 14,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 10,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      HigButton(
                                        label: 'Try AI Weighing Now',
                                        icon: CupertinoIcons.sparkles,
                                        expand: false,
                                        onPressed: () =>
                                            widget.onStartCapture(),
                                      ),
                                      HigButton(
                                        label: 'Register Cattle Tag',
                                        icon: CupertinoIcons.plus_circle,
                                        secondary: true,
                                        expand: false,
                                        onPressed: () =>
                                            _showAddAnimalDialog(context),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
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
      icon: CupertinoIcons.tag_fill,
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
          Icon(CupertinoIcons.chevron_right, size: 15, color: c.tertiaryLabel),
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
