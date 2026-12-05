import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/hig_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _showServerConfig = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final TextEditingController _serverCtrl;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _serverCtrl = TextEditingController(
      text: context.read<AppState>().serverUrl,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _localError = null);
    final state = context.read<AppState>();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localError = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _localError = 'Password must be at least 6 characters.');
      return;
    }
    if (_isRegister && name.isEmpty) {
      setState(() => _localError = 'Enter your full name.');
      return;
    }

    if (_serverCtrl.text.trim().isNotEmpty &&
        _serverCtrl.text.trim() != state.serverUrl) {
      await state.saveSettings(
        serverUrl: _serverCtrl.text.trim(),
        stickerDiameterCm: state.stickerDiameterCm,
      );
    }

    if (_isRegister) {
      await state.registerAccount(
        email: email,
        fullName: name,
        password: password,
      );
    } else {
      await state.signIn(email: email, password: password);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HigColors.of(context);
    final state = context.watch<AppState>();
    final err = _localError ?? state.errorMessage;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 60),
                  const SizedBox(height: 18),
                  Text(
                    'CattleWeight',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Precision livestock weight estimation\nfrom a single calibrated side photograph.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 14.5,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<bool>(
                      groupValue: _isRegister,
                      thumbColor: c.card,
                      backgroundColor: c.tertiaryFill,
                      children: const {
                        false: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        true: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Create Account',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      },
                      onValueChanged: (val) {
                        if (val != null) {
                          state.clearError();
                          setState(() {
                            _isRegister = val;
                            _localError = null;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  HigSection(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isRegister) ...[
                            TextField(
                              controller: _nameCtrl,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                hintText: 'Talal Khan',
                                prefixIcon: Icon(CupertinoIcons.person, size: 19),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'name@university.edu',
                              prefixIcon: Icon(CupertinoIcons.mail, size: 19),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            onSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              hintText: 'Minimum 6 characters',
                              prefixIcon: Icon(CupertinoIcons.lock, size: 19),
                            ),
                          ),
                          if (err != null) ...[
                            const SizedBox(height: 14),
                            HigBanner(message: err),
                          ],
                          const SizedBox(height: 18),
                          HigButton(
                            label: state.isLoading
                                ? (state.loadingLabel ?? 'Please wait...')
                                : (_isRegister ? 'Create Account' : 'Sign In'),
                            icon: state.isLoading
                                ? null
                                : CupertinoIcons.arrow_right_circle_fill,
                            onPressed: state.isLoading ? null : _submit,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showServerConfig = !_showServerConfig),
                    icon: Icon(
                      CupertinoIcons.slider_horizontal_3,
                      size: 16,
                      color: c.secondaryLabel,
                    ),
                    label: Text(
                      _showServerConfig
                          ? 'Hide Server Endpoint'
                          : 'Server: ${state.serverUrl}',
                      style: TextStyle(color: c.secondaryLabel, fontSize: 13),
                    ),
                  ),
                  if (_showServerConfig) ...[
                    const SizedBox(height: 8),
                    HigSection(
                      padding: const EdgeInsets.all(14),
                      footer:
                          'Use http://localhost:8000 on Laptop Web, or http://<laptop-IP>:8000 from an Android phone on the same Wi-Fi.',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _serverCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Backend URL',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            HigButton(
                              label: 'Test',
                              expand: false,
                              secondary: true,
                              onPressed: state.isLoading
                                  ? null
                                  : () async {
                                      await state.saveSettings(
                                        serverUrl: _serverCtrl.text.trim(),
                                        stickerDiameterCm:
                                            state.stickerDiameterCm,
                                      );
                                      await state.testConnection();
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (state.healthSummary != null) ...[
                      const SizedBox(height: 10),
                      HigBanner(message: state.healthSummary!, isError: false),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
