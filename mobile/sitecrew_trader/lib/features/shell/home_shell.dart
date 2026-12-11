import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../alerts/alerts_screen.dart';
import '../feed/feed_screen.dart';
import '../jobs/jobs_screen.dart';
import '../messages/messages_screen.dart';
import '../profile/profile_screen.dart';

class ShellController extends ChangeNotifier {
  int index = 0;
  int unreadMessages = 0;
  int unreadAlerts = 0;

  void go(int next) {
    index = next;
    notifyListeners();
  }

  Future<void> refreshBadges(Session session) async {
    try {
      final results = await Future.wait([
        session.api.get('/api/conversations'),
        session.api.get('/api/notifications'),
      ]);
      unreadMessages = asMapList(results[0]['conversations']).fold<int>(
        0,
        (sum, row) => sum + asInt(row['unread_count']),
      );
      unreadAlerts = asMapList(results[1]['notifications']).where((row) => row['read_at'] == null).length;
      notifyListeners();
    } catch (_) {}
  }
}

class ShellScope extends InheritedNotifier<ShellController> {
  const ShellScope({required ShellController controller, required super.child, super.key})
      : super(notifier: controller);

  static ShellController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ShellScope>();
    assert(scope != null, 'ShellScope is missing');
    return scope!.notifier!;
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final _shell = ShellController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _shell.refreshBadges(SessionScope.of(context));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shell.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _shell.refreshBadges(SessionScope.of(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShellScope(
      controller: _shell,
      child: ListenableBuilder(
        listenable: _shell,
        builder: (context, _) {
          return Scaffold(
            body: IndexedStack(
              index: _shell.index,
              children: const [
                FeedScreen(),
                JobsScreen(),
                MessagesScreen(),
                AlertsScreen(),
                ProfileScreen(),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _shell.index,
              onDestinationSelected: _shell.go,
              destinations: [
                const NavigationDestination(icon: Icon(Icons.dynamic_feed_outlined), label: 'Feed'),
                const NavigationDestination(icon: Icon(Icons.work_outline), label: 'Jobs'),
                NavigationDestination(
                  icon: _BadgedIcon(icon: Icons.chat_bubble_outline, count: _shell.unreadMessages),
                  label: 'Messages',
                ),
                NavigationDestination(
                  icon: _BadgedIcon(icon: Icons.notifications_none, count: _shell.unreadAlerts),
                  label: 'Alerts',
                ),
                const NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  const _BadgedIcon({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(icon),
    );
  }
}
