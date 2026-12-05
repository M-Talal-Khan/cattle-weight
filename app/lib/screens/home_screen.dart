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
        title: const Text('Register Animal'),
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

    final filtered = state.animals.where((a) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return a.tag.toLowerCase().contains(q) ||
          (a.breed?.toLowerCase().contains(q) ?? false);
    }).toList();

    return RefreshIndicator(
      onRefresh: state.refreshHerd,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HigPageHeader(
                    title: 'Herd Overview',
                    subtitle: state.currentUser != null
                        ? 'Signed in as ${state.currentUser!.fullName}'
                        : 'Manage cattle profiles and weight records',
                    trailing: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        HigButton(
                          label: 'Add Cattle',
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
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 560;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.tag_fill,
                          tint: c.accent,
                          label: 'Registered Cattle',
                          value: '${state.animals.length}',
                          unit: 'head',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.chart_bar_alt_fill,
                          tint: c.indigo,
                          label: 'Weighings Logged',
                          value: '${state.totalWeighingsCount}',
                          unit: 'records',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.gauge,
                          tint: c.amber,
                          label: 'Average Weight',
                          value: avgKg != null ? avgKg.toStringAsFixed(1) : '—',
                          unit: avgKg != null ? 'kg' : null,
                        ),
                      ];
                      if (!wide) {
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
                            cards[2],
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[1]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[2]),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  if (state.animals.isNotEmpty) ...[
                    CupertinoSearchTextField(
                      placeholder: 'Search by ear tag or breed',
                      style: TextStyle(color: c.label, fontSize: 15),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (state.animals.isEmpty)
                    HigSection(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 34,
                      ),
                      children: [
                        Column(
                          children: [
                            Icon(
                              CupertinoIcons.square_stack_3d_up,
                              size: 42,
                              color: c.secondaryLabel,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No Cattle Registered Yet',
                              style: TextStyle(
                                color: c.label,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Register an ear tag to track weight gain over time, or start a quick single-photo weighing immediately.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.secondaryLabel,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                HigButton(
                                  label: 'Register Cattle',
                                  icon: CupertinoIcons.plus_circle_fill,
                                  expand: false,
                                  onPressed: () => _showAddAnimalDialog(context),
                                ),
                                HigButton(
                                  label: 'Quick Weigh',
                                  icon: CupertinoIcons.camera_viewfinder,
                                  secondary: true,
                                  expand: false,
                                  onPressed: () => widget.onStartCapture(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    )
                  else if (filtered.isEmpty)
                    HigSection(
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(
                          'No cattle matched "$_query".',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.secondaryLabel),
                        ),
                      ],
                    )
                  else
                    HigSection(
                      header: 'Registered Herd (${filtered.length})',
                      children: filtered
                          .map((animal) => _buildAnimalRow(context, animal, c))
                          .toList(),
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: c.accent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${animal.latestWeightKg!.toStringAsFixed(1)} kg',
              style: TextStyle(
                color: c.accent,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : Text(
            'No weighings',
            style: TextStyle(color: c.tertiaryLabel, fontSize: 13),
          );

    return HigRow(
      icon: CupertinoIcons.tag_fill,
      iconTint: c.accent,
      title: animal.tag,
      subtitle: [
        if (animal.breed != null && animal.breed!.isNotEmpty) animal.breed!,
        '${animal.measurementCount} record${animal.measurementCount == 1 ? '' : 's'}',
      ].join(' • '),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          weightBadge,
          const SizedBox(width: 8),
          Icon(CupertinoIcons.chevron_right, size: 16, color: c.tertiaryLabel),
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
