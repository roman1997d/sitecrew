import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  var _busy = false;
  var _obscure = true;
  var _reset = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _enter.forward();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _enter.dispose();
    _drift.dispose();
    super.dispose();
  }

  Animation<double> _span(double start, double end) {
    return CurvedAnimation(parent: _enter, curve: Interval(start, end, curve: Curves.easeOutCubic));
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter the work email for this company.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Use at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SessionScope.of(context).login(email: email, password: password);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendReset() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter the work email for this company.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final message = await SessionScope.of(context).sendReset(email);
      if (mounted) setState(() => _notice = message);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mark = _span(0, 0.45);
    final title = _span(0.18, 0.62);
    final card = _span(0.38, 1);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Palette.night,
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _drift,
                builder: (context, child) => CustomPaint(painter: _NightGrid(_drift.value)),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      children: [
                        _rise(
                          mark,
                          const BrandMark(size: 72, onDark: true),
                          dy: 12,
                        ),
                        const SizedBox(height: 22),
                        _rise(
                          title,
                          Column(
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: 'Site', style: AppType.display(40, Colors.white)),
                                    TextSpan(text: 'Crew', style: AppType.display(40, Palette.copper)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'The company desk',
                                style: AppType.text(16, Colors.white70, weight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        _rise(card, _card(), dy: 28),
                        const SizedBox(height: 18),
                        Text(
                          'Jobs, crew and the site, in one hand.',
                          style: AppType.text(13, Colors.white38),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 18))],
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: _reset ? _resetBody() : _signInBody(),
      ),
    );
  }

  Widget _signInBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel(label: 'Work email'),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          style: AppType.text(15, Palette.ink),
          decoration: const InputDecoration(hintText: 'studio@company.co.uk'),
        ),
        const SizedBox(height: 14),
        FieldLabel(
          label: 'Password',
          action: GestureDetector(
            onTap: () => setState(() => _obscure = !_obscure),
            child: Text(_obscure ? 'Show' : 'Hide', style: AppType.text(12, Palette.copper, weight: FontWeight.w600)),
          ),
        ),
        TextField(
          controller: _password,
          obscureText: _obscure,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          style: AppType.text(15, Palette.ink),
          decoration: const InputDecoration(hintText: 'At least 8 characters'),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _reset = true;
                      _error = null;
                      _notice = null;
                    }),
            style: TextButton.styleFrom(foregroundColor: Palette.mute, padding: const EdgeInsets.only(top: 8)),
            child: Text('Forgot password', style: AppType.text(13, Palette.mute, weight: FontWeight.w600)),
          ),
        ),
        _feedback(),
        DeskButton(label: _busy ? 'Opening the desk' : 'Enter the desk', busy: _busy, onTap: _submit),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Preview the desk',
          onTap: _busy ? null : () => SessionScope.of(context).enterPreview(),
        ),
      ],
    );
  }

  Widget _resetBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Reset the password', style: AppType.display(26, Palette.ink)),
        const SizedBox(height: 6),
        Text(
          'We will send a link to the work email on the account.',
          style: AppType.text(14, Palette.mute),
        ),
        const SizedBox(height: 16),
        const FieldLabel(label: 'Work email'),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sendReset(),
          style: AppType.text(15, Palette.ink),
          decoration: const InputDecoration(hintText: 'studio@company.co.uk'),
        ),
        const SizedBox(height: 14),
        _feedback(),
        DeskButton(label: _busy ? 'Sending' : 'Send the link', busy: _busy, onTap: _sendReset),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Back to sign in',
          onTap: _busy
              ? null
              : () => setState(() {
                    _reset = false;
                    _error = null;
                    _notice = null;
                  }),
        ),
      ],
    );
  }

  Widget _feedback() {
    final message = _error ?? _notice;
    final color = _error != null ? Palette.rose : Palette.moss;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(message, style: AppType.text(13, color, weight: FontWeight.w600)),
            ),
    );
  }

  Widget _rise(Animation<double> animation, Widget child, {double dy = 16}) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(offset: Offset(0, (1 - animation.value) * dy), child: child),
        );
      },
    );
  }
}

class _NightGrid extends CustomPainter {
  _NightGrid(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Palette.night);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [Palette.copper.withValues(alpha: 0.28), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.82, size.height * (0.12 + 0.04 * math.sin(t * math.pi * 2))),
        radius: size.width * 0.7,
      ));
    canvas.drawRect(Offset.zero & size, glow);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    const gap = 32.0;
    final shift = t * gap;
    for (double x = -gap + shift; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = -gap + shift * 0.35; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _NightGrid oldDelegate) => oldDelegate.t != t;
}
