import 'package:flutter/material.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/desk_shell.dart';
import 'widgets/ui.dart';

class SiteCrewDeskApp extends StatefulWidget {
  const SiteCrewDeskApp({super.key});

  @override
  State<SiteCrewDeskApp> createState() => _SiteCrewDeskAppState();
}

class _SiteCrewDeskAppState extends State<SiteCrewDeskApp> {
  final _session = CompanySession();

  @override
  void initState() {
    super.initState();
    _session.boot().then((_) {
      if (!mounted) return;
      final params = Uri.base.queryParameters;
      if (params['preview'] == '1' && _session.desk == null) {
        _session.enterPreview();
      }
    });
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: _session,
      child: MaterialApp(
        title: 'SiteCrew Desk',
        debugShowCheckedModeBanner: false,
        theme: buildDeskTheme(),
        home: AnimatedBuilder(
          animation: _session,
          builder: (context, child) {
            final page = !_session.ready
                ? const BootScreen(key: ValueKey('boot'))
                : _session.desk == null
                    ? const LoginScreen(key: ValueKey('login'))
                    : const DeskShell(key: ValueKey('desk'));
            return DeskFrame(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: page,
              ),
            );
          },
        ),
      ),
    );
  }
}

class DeskFrame extends StatelessWidget {
  const DeskFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) return child;
        final maxHeight = constraints.maxHeight - 48;
        final width = (maxHeight * 9 / 19).clamp(320.0, 420.0);
        final height = (width * 19 / 9).clamp(0.0, maxHeight);
        return ColoredBox(
          color: const Color(0xFF090B10),
          child: Center(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(size: Size(width, height)),
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 18))],
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(36), child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.night,
      body: Center(
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
          child: const BrandMark(size: 64, onDark: true),
        ),
      ),
    );
  }
}
