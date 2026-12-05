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

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 44),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HigPageHeader(
                  title: 'Settings',
                  subtitle:
                      'Appearance, default calibration sticker size, server endpoint, and account.',
                ),
                if (user != null) ...[
                  HigSection(
                    header: 'Account',
                    children: [
                      HigRow(
                        icon: CupertinoIcons.person_crop_circle_fill,
                        iconTint: c.accent,
                        title: user.fullName,
                        subtitle: user.email,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                ],
                HigSection(
                  header: 'Appearance',
                  padding: const EdgeInsets.all(14),
                  children: [
                    CupertinoSlidingSegmentedControl<ThemeMode>(
                      groupValue: state.themeMode,
                      thumbColor: c.card,
                      backgroundColor: c.tertiaryFill,
                      children: const {
                        ThemeMode.light: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Light',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        ThemeMode.dark: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Dark',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        ThemeMode.system: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'System',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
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
                const SizedBox(height: 22),
                HigSection(
                  header: 'Backend & Calibration Defaults',
                  padding: const EdgeInsets.all(16),
                  footer:
                      'Laptop Web: http://localhost:8000 • Android on Wi-Fi: http://<laptop-LAN-IP>:8000 • Remote testing: Cloudflare Tunnel or Hugging Face Spaces URL.',
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _urlCtrl,
                          decoration: const InputDecoration(
                            labelText: 'FastAPI Server URL',
                            prefixIcon: Icon(CupertinoIcons.globe, size: 18),
                          ),
                        ),
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 16),
                        HigButton(
                          label: state.isLoading
                              ? 'Checking...'
                              : 'Save & Test Connection',
                          icon: CupertinoIcons.antenna_radiowaves_left_right,
                          onPressed: state.isLoading ? null : _saveAndTest,
                        ),
                      ],
                    ),
                  ],
                ),
                if (state.healthSummary != null) ...[
                  const SizedBox(height: 14),
                  HigBanner(message: state.healthSummary!, isError: false),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  HigBanner(message: state.errorMessage!),
                ],
                const SizedBox(height: 26),
                HigSection(
                  children: [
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
