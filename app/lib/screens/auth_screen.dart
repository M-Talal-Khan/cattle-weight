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
    _serverCtrl = TextEditingController(
      text: context.read<AppState>().serverUrl,
    );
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
    final wide = MediaQuery.sizeOf(context).width >= 940;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1060 : 460),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 11, child: _buildShowcase(c, state)),
                          const SizedBox(width: 48),
                          Expanded(
                            flex: 10,
                            child: _buildGlassAuthCard(c, state, err),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppLogo(size: 56, showWordmark: true),
                          const SizedBox(height: 22),
                          _buildGlassAuthCard(c, state, err),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShowcase(HigColors c, AppState state) {
    final isReal = state.inferenceMode == 'real_models';
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppLogo(size: 54, showWordmark: true),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: c.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: c.accent.withValues(alpha: 0.40)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.sparkles, size: 14, color: c.cyan),
                const SizedBox(width: 6),
                Text(
                  isReal
                      ? 'LIVE YOLOV8 + 3D DEPTH PRO ENGINE READY'
                      : 'COMPUTER VISION LIVESTOCK ANALYTICS',
                  style: TextStyle(
                    color: c.cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [c.label, c.isDark ? c.cyan : c.indigo],
            ).createShader(bounds),
            child: const Text(
              'Weigh Cattle With\nSingle-Photo Precision.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.3,
                height: 1.12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Combines classical Digital Image Processing reference-sticker calibration, fine-tuned 9-keypoint anatomical pose, and 3D monocular depth clouds — with human-in-the-loop verification.',
            style: TextStyle(
              color: c.secondaryLabel,
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: HigStatCard(
                  icon: CupertinoIcons.scope,
                  tint: c.amber,
                  label: 'Sticker Lock',
                  value: '98%',
                  caption: 'Multi-cue DIP + crosshair',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HigStatCard(
                  icon: CupertinoIcons.cube_box_fill,
                  tint: c.indigo,
                  label: 'Features',
                  value: '102',
                  caption: '2D + Pose + 3D Cloud',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HigStatCard(
                  icon: CupertinoIcons.gauge,
                  tint: c.cyan,
                  label: 'Median Error',
                  value: '24.2',
                  unit: 'kg',
                  caption: 'Unseen B3 benchmark',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGlassAuthCard(HigColors c, AppState state, String? err) {
    return FadeSlideIn(
      delayMs: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HigSection(
            glowColor: c.accent,
            padding: const EdgeInsets.all(26),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isRegister ? 'Create Your Account' : 'Welcome Back',
                    style: TextStyle(
                      color: c.label,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRegister
                        ? 'Register to manage your herd and run calibrated AI weighings.'
                        : 'Sign in to access your herd dashboard and AI weighing studio.',
                    style: TextStyle(color: c.secondaryLabel, fontSize: 13.5),
                  ),
                  const SizedBox(height: 20),
                  CupertinoSlidingSegmentedControl<bool>(
                    groupValue: _isRegister,
                    thumbColor: c.accent,
                    backgroundColor: c.tertiaryFill,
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
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isRegister) ...[
                          TextField(
                            controller: _nameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'Talal Khan',
                              prefixIcon: Icon(CupertinoIcons.person, size: 18),
                            ),
                          ),
                          const SizedBox(height: 13),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            hintText: 'name@university.edu',
                            prefixIcon: Icon(CupertinoIcons.mail, size: 18),
                          ),
                        ),
                        const SizedBox(height: 13),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePass,
                          textInputAction: _isRegister
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onSubmitted: _isRegister ? null : (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: 'Enter your password',
                            prefixIcon: const Icon(
                              CupertinoIcons.lock,
                              size: 18,
                            ),
                            suffixIcon: IconButton(
                              tooltip: _obscurePass
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePass
                                    ? CupertinoIcons.eye
                                    : CupertinoIcons.eye_slash,
                                size: 19,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                        ),
                        if (_isRegister) ...[
                          const SizedBox(height: 12),
                          PasswordStrengthMeter(password: _passwordCtrl.text),
                          const SizedBox(height: 13),
                          TextField(
                            controller: _confirmCtrl,
                            obscureText: _obscureConfirm,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Confirm Password',
                              hintText: 'Re-enter your password',
                              prefixIcon: const Icon(
                                CupertinoIcons.lock_shield,
                                size: 18,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _obscureConfirm
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _obscureConfirm
                                      ? CupertinoIcons.eye
                                      : CupertinoIcons.eye_slash,
                                  size: 19,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 14),
                    HigBanner(message: err),
                  ],
                  const SizedBox(height: 20),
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
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () =>
                  setState(() => _showServerConfig = !_showServerConfig),
              icon: Icon(
                CupertinoIcons.antenna_radiowaves_left_right,
                size: 15,
                color: c.secondaryLabel,
              ),
              label: Text(
                _showServerConfig
                    ? 'Hide Server Endpoint'
                    : 'API Endpoint: ${state.serverUrl}',
                style: TextStyle(color: c.secondaryLabel, fontSize: 12.5),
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
                      label: 'Ping',
                      expand: false,
                      secondary: true,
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
              ],
            ),
            if (state.healthSummary != null) ...[
              const SizedBox(height: 8),
              HigBanner(message: state.healthSummary!, isError: false),
            ],
          ],
        ],
      ),
    );
  }
}
