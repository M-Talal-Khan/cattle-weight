import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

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
      text: state.stickerDiameterCm.toString(),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _stickerCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({bool testAfter = false}) async {
    final cm = double.tryParse(_stickerCtrl.text.trim());
    if (cm == null || cm < 2.0 || cm > 20.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sticker diameter must be 2–20 cm.')),
      );
      return;
    }

    final state = context.read<AppState>();
    await state.saveSettings(serverUrl: _urlCtrl.text, stickerDiameterCm: cm);
    if (testAfter) {
      final ok = await state.testConnection();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (state.healthSummary ?? 'Connected!')
                : (state.errorMessage ?? 'Connection failed'),
          ),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'FastAPI Server URL',
              hintText: 'http://10.0.2.2:8000',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('Android Emulator'),
                onPressed: () => _urlCtrl.text = 'http://10.0.2.2:8000',
              ),
              ActionChip(
                label: const Text('Localhost'),
                onPressed: () => _urlCtrl.text = 'http://localhost:8000',
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _stickerCtrl,
            decoration: const InputDecoration(
              labelText: 'Reference Sticker Diameter (cm)',
              helperText: 'B3 training reference ≈ 4.4 cm; B4 ≈ 10.0 cm',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: state.isLoading ? null : () => _save(),
            child: const Text('Save Settings'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: state.isLoading ? null : () => _save(testAfter: true),
            icon: const Icon(Icons.wifi_tethering),
            label: const Text('Test Connection (/api/v1/health)'),
          ),
          if (state.healthSummary != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Backend Connected'),
                subtitle: Text(state.healthSummary!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
