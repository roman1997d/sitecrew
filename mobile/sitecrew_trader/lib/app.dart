import 'package:flutter/material.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/shell/home_shell.dart';

class SiteCrewTraderApp extends StatefulWidget {
  const SiteCrewTraderApp({super.key});

  @override
  State<SiteCrewTraderApp> createState() => _SiteCrewTraderAppState();
}

class _SiteCrewTraderAppState extends State<SiteCrewTraderApp> {
  final _session = Session();

  @override
  void initState() {
    super.initState();
    _session.boot();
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
        title: 'SiteCrew Trader',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: ListenableBuilder(
          listenable: _session,
          builder: (context, _) {
            if (!_session.ready) return const _Splash();
            if (!_session.isSignedIn) return const _AuthFlow();
            return const HomeShell();
          },
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image(image: AssetImage('assets/logo.png'), width: 260),
            SizedBox(height: 28),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _AuthFlow extends StatelessWidget {
  const _AuthFlow();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      initialRoute: '/login',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/register':
            return MaterialPageRoute(builder: (_) => const RegisterScreen());
          case '/forgot':
            return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
          default:
            return MaterialPageRoute(builder: (_) => const LoginScreen());
        }
      },
    );
  }
}
