import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/hig_widgets.dart';

/// Clean, uncluttered Antigravity / Samsung-inspired Login & Registration screen.
/// Centered smoked-glass card floating above the live Mouse-Repulsion Particle Field.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _showServerConfig = false;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  late final TextEditingController _serverCtrl;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _isRegister = state.authStartRegister;
    _serverCtrl = TextEditingController(text: state.serverUrl);
    _passwordCtrl.addListener(() {
      if (_isRegister) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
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
    if (_isRegister) {
      if (name.isEmpty) {
        setState(() => _localError = 'Enter your full name.');
        return;
      }
      if (_confirmCtrl.text != password) {
        setState(() => _localError = 'Passwords do not match.');
        return;
      }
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
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: FadeSlideIn(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: state.openLanding,
                          icon: Icon(
                            CupertinoIcons.arrow_left,
                            size: 14,
                            color: c.secondaryLabel,
                          ),
                          label: Text(
                            'Back to Overview',
                            style: TextStyle(
                              color: c.secondaryLabel,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const AppLogo(size: 58),
                      const SizedBox(height: 16),
                      Text(
                        'KiloMoo',
                        style: TextStyle(
                          color: c.label,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegister
                            ? 'Create an account to continue'
                            : 'Sign in to your workspace',
                        style: TextStyle(
                          color: c.secondaryLabel,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 26),
                      HigSection(
                        padding: const EdgeInsets.all(24),
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CupertinoSlidingSegmentedControl<bool>(
                                groupValue: _isRegister,
                                thumbColor: c.accent,
                                backgroundColor: c.surfaceWell,
                                children: {
                                  false: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Text(
                                      'Sign In',
                                      style: TextStyle(
                                        color: !_isRegister
                                            ? Colors.white
                                            : c.label,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  true: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Text(
                                      'Create Account',
                                      style: TextStyle(
                                        color: _isRegister
                                            ? Colors.white
                                            : c.label,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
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
                              const SizedBox(height: 20),
                              if (_isRegister) ...[
                                TextField(
                                  controller: _nameCtrl,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Full Name',
                                    hintText: 'Talal Khan',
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
                                  hintText: 'name@example.com',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePass,
                                textInputAction: _isRegister
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onSubmitted: _isRegister
                                    ? null
                                    : (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePass
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      _obscurePass
                                          ? CupertinoIcons.eye
                                          : CupertinoIcons.eye_slash,
                                      size: 18,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePass = !_obscurePass,
                                    ),
                                  ),
                                ),
                              ),
                              if (_isRegister) ...[
                                const SizedBox(height: 11),
                                PasswordStrengthMeter(
                                  password: _passwordCtrl.text,
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _confirmCtrl,
                                  obscureText: _obscureConfirm,
                                  onSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: 'Confirm Password',
                                    suffixIcon: IconButton(
                                      tooltip: _obscureConfirm
                                          ? 'Show password'
                                          : 'Hide password',
                                      icon: Icon(
                                        _obscureConfirm
                                            ? CupertinoIcons.eye
                                            : CupertinoIcons.eye_slash,
                                        size: 18,
                                      ),
                                      onPressed: () => setState(
                                        () =>
                                            _obscureConfirm = !_obscureConfirm,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (err != null) ...[
                                const SizedBox(height: 14),
                                HigBanner(message: err),
                              ],
                              const SizedBox(height: 20),
                              HigButton(
                                label: state.isLoading
                                    ? 'Please wait...'
                                    : (_isRegister
                                          ? 'Create Account'
                                          : 'Continue'),
                                onPressed: state.isLoading ? null : _submit,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () => setState(
                          () => _showServerConfig = !_showServerConfig,
                        ),
                        child: Text(
                          _showServerConfig
                              ? 'Hide Server Settings'
                              : 'Server: ${state.serverUrl}',
                          style: TextStyle(
                            color: c.tertiaryLabel,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (_showServerConfig) ...[
                        const SizedBox(height: 6),
                        HigSection(
                          padding: const EdgeInsets.all(14),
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
                          const SizedBox(height: 8),
                          HigBanner(
                            message: state.healthSummary!,
                            isError: false,
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
