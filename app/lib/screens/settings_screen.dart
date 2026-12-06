import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/hig_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _stickerCtrl;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _urlCtrl = TextEditingController(text: state.serverUrl);
    _stickerCtrl = TextEditingController(
      text: state.stickerDiameterCm.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _stickerCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    final state = context.read<AppState>();
    final parsedCm = double.tryParse(_stickerCtrl.text.trim());
    if (parsedCm == null || parsedCm < 2.0 || parsedCm > 30.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sticker diameter must be between 2.0 and 30.0 cm.'),
        ),
      );
      return;
    }
    await state.saveSettings(
      serverUrl: _urlCtrl.text.trim(),
      stickerDiameterCm: parsedCm,
    );
    await state.testConnection();
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final themeLabel = switch (state.themeMode) {
      ThemeMode.dark => 'Graphite Dark',
      ThemeMode.light => 'Slate Light',
      ThemeMode.system => 'System Auto',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 48),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FadeSlideIn(
                  child: HigPageHeader(
                    eyebrow: 'Workspace & Calibration Preferences',
                    title: 'Settings',
                    subtitle:
                        'Customize glassmorphic theme, default reference marker diameter, and backend server endpoint.',
                  ),
                ),
                // Summary Cards Row on Settings Page
                FadeSlideIn(
                  delayMs: 60,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 700;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.person_fill,
                          tint: c.accent,
                          label: 'Operator',
                          value: user?.fullName.split(' ').first ?? 'Guest',
                          caption: user?.email ?? 'Not signed in',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.paintbrush_fill,
                          tint: c.indigo,
                          label: 'Interface Theme',
                          value: themeLabel,
                          caption: 'Optical instrument UI',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.circle,
                          tint: c.amber,
                          label: 'Default Disc',
                          value: state.stickerDiameterCm.toStringAsFixed(1),
                          unit: 'cm',
                          caption: 'Field ruler diameter',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.sparkles,
                          tint: c.cyan,
                          label: 'AI Backend',
                          value: state.inferenceMode == 'real_models'
                              ? 'Live AI'
                              : 'Stub',
                          caption: state.serverUrl,
                        ),
                      ];
                      if (wide) {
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
                  delayMs: 110,
                  child: HigSection(
                    header: 'Interface Appearance',
                    padding: const EdgeInsets.all(16),
                    children: [
                      CupertinoSlidingSegmentedControl<ThemeMode>(
                        groupValue: state.themeMode,
                        thumbColor: c.accent,
                        backgroundColor: c.tertiaryFill,
                        children: {
                          ThemeMode.dark: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Text(
                              'Graphite Instrument (Dark)',
                              style: TextStyle(
                                color: state.themeMode == ThemeMode.dark
                                    ? const Color(0xFF07111A)
                                    : c.label,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ThemeMode.light: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Text(
                              'Editorial Slate (Light)',
                              style: TextStyle(
                                color: state.themeMode == ThemeMode.light
                                    ? Colors.white
                                    : c.label,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ThemeMode.system: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Text(
                              'System Auto',
                              style: TextStyle(
                                color: state.themeMode == ThemeMode.system
                                    ? (c.isDark
                                          ? const Color(0xFF07111A)
                                          : Colors.white)
                                    : c.label,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        },
                        onValueChanged: (mode) {
                          if (mode != null) state.setThemeMode(mode);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                FadeSlideIn(
                  delayMs: 150,
                  child: HigSection(
                    header: 'Server Endpoint & Marker Defaults',
                    padding: const EdgeInsets.all(18),
                    footer:
                        'Laptop Web: http://localhost:8000 • Android Wi-Fi: http://<laptop-IP>:8000 • Remote: Cloudflare Tunnel / HF Spaces URL.',
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _urlCtrl,
                            decoration: const InputDecoration(
                              labelText: 'FastAPI Backend URL',
                              prefixIcon: Icon(CupertinoIcons.globe, size: 18),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _stickerCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Default Sticker Diameter (cm)',
                              prefixIcon: Icon(CupertinoIcons.circle, size: 18),
                            ),
                          ),
                          const SizedBox(height: 18),
                          HigButton(
                            label: state.isLoading
                                ? 'Pinging Server...'
                                : 'Save & Test Live Connection',
                            icon: CupertinoIcons.antenna_radiowaves_left_right,
                            onPressed: state.isLoading ? null : _saveAndTest,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (state.healthSummary != null) ...[
                  const SizedBox(height: 14),
                  HigBanner(message: state.healthSummary!, isError: false),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  HigBanner(message: state.errorMessage!),
                ],
                const SizedBox(height: 24),
                HigSection(
                  header: 'Attribution & Session',
                  children: [
                    HigRow(
                      icon: CupertinoIcons.doc_text,
                      iconTint: c.accent,
                      title: 'Credits, Dataset & License (CC BY 4.0)',
                      subtitle:
                          'Developer authorship, Acme AI Ltd. dataset source, and academic citation.',
                      onTap: () => CreditsModal.show(context),
                    ),
                    HigRow(
                      icon: CupertinoIcons.square_arrow_right,
                      title: 'Sign Out of Session',
                      destructive: true,
                      onTap: () => state.signOut(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
