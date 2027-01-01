import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/prediction.dart';
import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../utils/apk_downloader.dart';
import '../widgets/hig_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _stickerCtrl;
  bool _showAdvanced = false;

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

  Future<void> _saveDefaultStickerOnly() async {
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
      serverUrl: state.serverUrl,
      stickerDiameterCm: parsedCm,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Default sticker size updated to ${parsedCm.toStringAsFixed(1)} cm.',
        ),
      ),
    );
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
    final unit = state.weightUnit;
    final themeLabel = switch (state.themeMode) {
      ThemeMode.light => 'Clean Light',
      ThemeMode.dark => 'Warm Dark',
      ThemeMode.system => 'System Auto',
    };

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 16.0 : 30.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontalPad, isMobile ? 20 : 34, horizontalPad, 64),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HigPageHeader(
                  title: 'Settings',
                  subtitle:
                      'Choose your preferred livestock weight unit, appearance theme, default sticker size, and server address.',
                ),

                // Top 4 Summary Cards
                FadeSlideIn(
                  delayMs: 50,
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final wide = constraints.maxWidth >= 740;
                      final cards = [
                        HigStatCard(
                          icon: CupertinoIcons.gauge,
                          tint: c.accent,
                          label: 'Weight Unit',
                          value: unit.symbol,
                          caption: unit.fullName,
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.paintbrush_fill,
                          tint: c.indigo,
                          label: 'Appearance',
                          value: themeLabel,
                          caption: 'Light or Warm Dark',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.circle,
                          tint: c.amber,
                          label: 'Default Sticker',
                          value: state.stickerDiameterCm.toStringAsFixed(1),
                          unit: 'cm',
                          caption: 'Round marker diameter',
                        ),
                        HigStatCard(
                          icon: CupertinoIcons.person_fill,
                          tint: c.cyan,
                          label: 'Account',
                          value: user?.fullName.split(' ').first ?? 'Guest',
                          caption: user?.email ?? state.serverUrl,
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i < cards.length - 1)
                                const SizedBox(width: 18),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: cards[0]),
                              const SizedBox(width: 14),
                              Expanded(child: cards[1]),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(child: cards[2]),
                              const SizedBox(width: 14),
                              Expanded(child: cards[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 28),

                // 1. Famous Livestock Weight Units
                FadeSlideIn(
                  delayMs: 90,
                  child: HigSection(
                    header: 'Preferred Weight Unit',
                    footer:
                        'All dataset weights are stored in kilograms (kg) and automatically converted into your chosen unit everywhere in KiloMoo.',
                    padding: const EdgeInsets.all(22),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: WeightUnit.values.map((u) {
                              final selected = u == unit;
                              return MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () => state.setWeightUnit(u),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? c.accent
                                          : c.surfaceWell,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          u.fullName,
                                          style: TextStyle(
                                            color: selected
                                                ? Colors.white
                                                : c.label,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '200 kg = ${u.formatKg(200.0)}',
                                          style: TextStyle(
                                            color: selected
                                                ? Colors.white70
                                                : c.secondaryLabel,
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: c.surfaceWell,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Active conversion: ${unit.conversionHint}  •  Example: 240.0 kg → ${unit.formatKg(240.0)}',
                              style: TextStyle(
                                color: c.secondaryLabel,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),

                // 2. Appearance Theme
                FadeSlideIn(
                  delayMs: 120,
                  child: HigSection(
                    header: 'Appearance',
                    padding: const EdgeInsets.all(18),
                    children: [
                      CupertinoSlidingSegmentedControl<ThemeMode>(
                        groupValue: state.themeMode,
                        thumbColor: c.accent,
                        backgroundColor: c.surfaceWell,
                        children: {
                          ThemeMode.light: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 6,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Clean Light',
                                maxLines: 1,
                                style: TextStyle(
                                  color: state.themeMode == ThemeMode.light
                                      ? Colors.white
                                      : c.label,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          ThemeMode.dark: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 6,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Warm Dark',
                                maxLines: 1,
                                style: TextStyle(
                                  color: state.themeMode == ThemeMode.dark
                                      ? Colors.white
                                      : c.label,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          ThemeMode.system: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 6,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'System Auto',
                                maxLines: 1,
                                style: TextStyle(
                                  color: state.themeMode == ThemeMode.system
                                      ? Colors.white
                                      : c.label,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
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
                const SizedBox(height: 26),

                // 3. Default Sticker Diameter (Everyday Farm Preference)
                FadeSlideIn(
                  delayMs: 130,
                  child: HigSection(
                    header: 'Default Sticker Diameter',
                    footer:
                        'Use 20.0 cm for the standard rigid yellow field disc, 4.4 cm for built-in sample cattle photos, or enter your own custom disc diameter (2.0–30.0 cm).',
                    padding: const EdgeInsets.all(22),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _stickerCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Default Sticker Diameter (cm)',
                                    prefixIcon: Icon(
                                      CupertinoIcons.circle,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              HigButton(
                                label: 'Save Default',
                                expand: false,
                                onPressed: _saveDefaultStickerOnly,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final presetCm in [
                                20.0,
                                4.4,
                                ...state.savedCustomStickerSizes,
                              ])
                                GestureDetector(
                                  onTap: () {
                                    setState(
                                      () => _stickerCtrl.text = presetCm
                                          .toStringAsFixed(1),
                                    );
                                    _saveDefaultStickerOnly();
                                  },
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            _stickerCtrl.text.trim() ==
                                                presetCm.toStringAsFixed(1)
                                            ? c.accent
                                            : c.surfaceWell,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            presetCm == 20.0
                                                ? '20.0 cm · Field'
                                                : (presetCm == 4.4
                                                      ? '4.4 cm · Sample'
                                                      : '${presetCm.toStringAsFixed(1)} cm'),
                                            style: TextStyle(
                                              color:
                                                  _stickerCtrl.text.trim() ==
                                                      presetCm.toStringAsFixed(
                                                        1,
                                                      )
                                                  ? Colors.white
                                                  : c.label,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if ((presetCm - 20.0).abs() >= 0.05 &&
                                              (presetCm - 4.4).abs() >=
                                                  0.05) ...[
                                            const SizedBox(width: 6),
                                            GestureDetector(
                                              onTap: () =>
                                                  state.removeCustomStickerSize(
                                                    presetCm,
                                                  ),
                                              child: Icon(
                                                CupertinoIcons
                                                    .xmark_circle_fill,
                                                size: 14,
                                                color:
                                                    _stickerCtrl.text.trim() ==
                                                        presetCm
                                                            .toStringAsFixed(1)
                                                    ? Colors.white70
                                                    : c.tertiaryLabel,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),

                // 4. Collapsible Advanced Server & AI Memory Section (Progressive Disclosure)
                FadeSlideIn(
                  delayMs: 145,
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: c.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () =>
                              setState(() => _showAdvanced = !_showAdvanced),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 18,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.gear_alt_fill,
                                  size: 19,
                                  color: c.indigo,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Advanced Server & AI Memory',
                                        style: TextStyle(
                                          color: c.label,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Custom server URL (self-hosted Modal / local Wi-Fi) and backend GPU/RAM lifecycle controls.',
                                        style: TextStyle(
                                          color: c.secondaryLabel,
                                          fontSize: 13.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  _showAdvanced
                                      ? CupertinoIcons.chevron_up
                                      : CupertinoIcons.chevron_down,
                                  size: 16,
                                  color: c.secondaryLabel,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showAdvanced) ...[
                          Divider(height: 1, color: c.separator),
                          Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'AI Model Memory Management',
                                  style: TextStyle(
                                    color: c.label,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: ModelMemoryMode.values.map((m) {
                                    final selected = state.modelMemoryMode == m;
                                    final desc = m == ModelMemoryMode.onDemand
                                        ? 'Active for queue, auto-offloads when idle (Recommended)'
                                        : 'Stay resident in RAM even between empty queues';
                                    return MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: state.memoryBusy
                                            ? null
                                            : () => state.setModelMemoryMode(m),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 150,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 13,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? c.accent
                                                : c.surfaceWell,
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                m.label,
                                                style: TextStyle(
                                                  color: selected
                                                      ? Colors.white
                                                      : c.label,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                desc,
                                                style: TextStyle(
                                                  color: selected
                                                      ? Colors.white70
                                                      : c.secondaryLabel,
                                                  fontSize: 12.2,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.surfaceWell,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 12,
                                    runSpacing: 10,
                                    children: [
                                      Text(
                                        state.memoryStatus != null
                                            ? 'Backend RAM: ${state.memoryStatus!.processRamMb.toStringAsFixed(1)} MB  •  Loaded: ${state.memoryStatus!.loadedModels.isEmpty ? 'None (Idle)' : state.memoryStatus!.loadedModels.join(', ')}'
                                            : 'Backend RAM status updates once connected.',
                                        style: TextStyle(
                                          color: c.secondaryLabel,
                                          fontSize: 13.3,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          TextButton.icon(
                                            onPressed: state.memoryBusy
                                                ? null
                                                : state.refreshMemoryStatus,
                                            icon: const Icon(
                                              CupertinoIcons.refresh,
                                              size: 14,
                                            ),
                                            label: const Text('Refresh'),
                                          ),
                                          if (state.isAuthenticated)
                                            TextButton.icon(
                                              onPressed: state.memoryBusy
                                                  ? null
                                                  : state.offloadModelsNow,
                                              icon: const Icon(
                                                CupertinoIcons.trash,
                                                size: 14,
                                              ),
                                              label: Text(
                                                state.memoryBusy
                                                    ? 'Freeing...'
                                                    : 'Free Model RAM',
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                TextField(
                                  controller: _urlCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Server URL',
                                    helperText:
                                        'Cloud Modal URL, http://localhost:8000, or http://<laptop-IP>:8000',
                                    prefixIcon: Icon(
                                      CupertinoIcons.globe,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                HigButton(
                                  label: state.isLoading
                                      ? 'Checking Connection...'
                                      : 'Save Server & Test Connection',
                                  icon: CupertinoIcons
                                      .antenna_radiowaves_left_right,
                                  onPressed: state.isLoading
                                      ? null
                                      : _saveAndTest,
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: c.surfaceWell,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Bring Your Own Free Modal Server',
                                        style: TextStyle(
                                          color: c.label,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Deploy your own private serverless T4 GPU backend using your free \$30/mo Modal quota (no extra database needed — defaults to SQLite on a Modal Volume).',
                                        style: TextStyle(
                                          color: c.secondaryLabel,
                                          fontSize: 12.6,
                                          height: 1.42,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          TextButton.icon(
                                            style: TextButton.styleFrom(
                                              backgroundColor: c.cardSolid,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: () async {
                                              await Clipboard.setData(
                                                ClipboardData(
                                                  text: state.webPairingUrl,
                                                ),
                                              );
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    '1-click Web pairing link copied!',
                                                  ),
                                                ),
                                              );
                                            },
                                            icon: Icon(
                                              CupertinoIcons.link,
                                              size: 14,
                                              color: c.accent,
                                            ),
                                            label: const Text(
                                              'Copy Pairing Link',
                                            ),
                                          ),
                                          TextButton.icon(
                                            style: TextButton.styleFrom(
                                              backgroundColor: c.cardSolid,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: () async {
                                              await Clipboard.setData(
                                                const ClipboardData(
                                                  text:
                                                      r'.\scripts\deploy_modal.ps1',
                                                ),
                                              );
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Copied PowerShell deploy command (see docs/DEPLOY_PROMPT.md).',
                                                  ),
                                                ),
                                              );
                                            },
                                            icon: Icon(
                                              CupertinoIcons.doc_on_doc,
                                              size: 14,
                                              color: c.accent,
                                            ),
                                            label: const Text(
                                              'Copy Deploy Command',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (state.healthSummary != null) ...[
                  const SizedBox(height: 16),
                  HigBanner(message: state.healthSummary!, isError: false),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  HigBanner(message: state.errorMessage!),
                ],
                const SizedBox(height: 26),

                HigSection(
                  header: 'Credits & Session',
                  footer:
                      'For fast startup when cloud databases sleep, sessions sign out automatically after 30 minutes of inactivity.',
                  children: [
                    if (isApkDownloadAvailable)
                      HigRow(
                        icon: CupertinoIcons.arrow_down_circle_fill,
                        iconTint: c.accent,
                        title: 'Download Android App (.apk)',
                        subtitle:
                            'Install KiloMoo natively on your Android phone for field weighing.',
                        onTap: () => downloadAndroidApk(context),
                      ),
                    HigRow(
                      icon: CupertinoIcons.doc_text,
                      iconTint: c.accent,
                      title: 'Credits & Dataset License',
                      subtitle:
                          'Developer info, Acme AI Ltd. dataset source (CC BY 4.0), and citation.',
                      onTap: () => CreditsModal.show(context),
                    ),
                    HigRow(
                      icon: CupertinoIcons.square_arrow_right,
                      title: 'Sign Out',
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
