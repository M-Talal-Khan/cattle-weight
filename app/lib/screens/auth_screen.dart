import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/apple_hig.dart';
import '../widgets/app_logo.dart';
import '../widgets/hig_widgets.dart';

/// Remade Split Architectural Sign-In / Create Account Screen.
/// Desktop pairs a Logo Midnight brand column with a clean limestone form.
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
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final formColumn = Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isWide ? 48 : 22,
          vertical: 32,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: state.openLanding,
                  icon: Icon(
                    CupertinoIcons.arrow_left,
                    size: 15,
                    color: c.secondaryLabel,
                  ),
                  label: Text(
                    'Back to Home',
                    style: TextStyle(
                      color: c.secondaryLabel,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: isWide ? 24 : 18),
              if (!isWide) ...[
                const AppLogo(size: 44, showWordmark: true),
                const SizedBox(height: 22),
              ],
              Text(
                _isRegister ? 'Create your account' : 'Sign in to KiloMoo',
                style: HigTypography.heading(
                  color: c.label,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isRegister
                    ? 'Start tracking herd profiles, photo estimates, and real scale weights.'
                    : 'Access your herd profiles, weighing queue, and saved history.',
                style: TextStyle(
                  color: c.secondaryLabel,
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              CupertinoSlidingSegmentedControl<bool>(
                groupValue: _isRegister,
                thumbColor: c.accent,
                backgroundColor: c.surfaceWell,
                children: {
                  false: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Text(
                      'Sign In',
                      style: TextStyle(
                        color: !_isRegister ? Colors.white : c.label,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  true: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Text(
                      'Create Account',
                      style: TextStyle(
                        color: _isRegister ? Colors.white : c.label,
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
                onSubmitted: _isRegister ? null : (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _obscurePass ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscurePass
                          ? CupertinoIcons.eye
                          : CupertinoIcons.eye_slash,
                      size: 18,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),
              ),
              if (_isRegister) ...[
                const SizedBox(height: 10),
                PasswordStrengthMeter(password: _passwordCtrl.text),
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
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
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
                    : (_isRegister ? 'Create Account' : 'Continue'),
                height: 48,
                onPressed: state.isLoading ? null : _submit,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => setState(
                    () => _showServerConfig = !_showServerConfig,
                  ),
                  child: Text(
                    _showServerConfig
                        ? 'Hide server settings'
                        : 'Server: ${state.serverUrl}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.tertiaryLabel, fontSize: 12.2),
                  ),
                ),
              ),
              if (_showServerConfig) ...[
                const SizedBox(height: 8),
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
                    const SizedBox(width: 8),
                    HigButton(
                      label: 'Test',
                      expand: false,
                      secondary: true,
                      height: 46,
                      onPressed: state.isLoading
                          ? null
                          : () async {
                              await state.saveSettings(
                                serverUrl: _serverCtrl.text.trim(),
                                stickerDiameterCm: state.stickerDiameterCm,
                              );
                              await state.testConnection();
                            },
                    ),
                  ],
                ),
                if (state.healthSummary != null) ...[
                  const SizedBox(height: 8),
                  HigBanner(message: state.healthSummary!, isError: false),
                ],
              ],
            ],
          ),
        ),
      ),
    );

    if (!isWide) {
      return Scaffold(
        backgroundColor: c.canvas,
        body: SafeArea(child: formColumn),
      );
    }

    return Scaffold(
      backgroundColor: c.canvas,
      body: Row(
        children: [
          // Left: Bold Logo Midnight Brand Panel
          Expanded(
            flex: 5,
            child: Container(
              color: c.brandInk,
              padding: const EdgeInsets.all(48),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppLogo(size: 42, showWordmark: true, onDark: true),
                    const Spacer(),
                    Text(
                      'Field weighing.\nNo heavy scales.',
                      style: HigTypography.display(
                        color: Colors.white,
                        fontSize: 44,
                        letterSpacing: -1.1,
                        height: 1.06,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: const Text(
                        'Photograph cattle with a matte 20 cm yellow sticker, confirm the ring, and track herd weight gain over time.',
                        style: TextStyle(
                          color: Color(0xFFB4C3DC),
                          fontSize: 16,
                          height: 1.55,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Row(
                      children: [
                        Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          color: Color(0xFF38C870),
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Private accounts  ·  CSV export  ·  5 units',
                            style: TextStyle(
                              color: Color(0xFFD5E0F2),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'Built by Muhammad Talal Khan',
                      style: TextStyle(
                        color: Color(0xFF8193B2),
                        fontSize: 12.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(flex: 6, child: SafeArea(child: formColumn)),
        ],
      ),
    );
  }
}
