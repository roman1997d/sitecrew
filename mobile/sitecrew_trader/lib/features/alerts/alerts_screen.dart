import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../jobs/job_detail_screen.dart';
import '../messages/thread_screen.dart';
import '../shell/home_shell.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  Object? _error;
  List<AppNotification> _items = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final data = await _session.api.get('/api/notifications');
      if (!mounted) return;
      setState(() {
        _items = asMapList(data['notifications']).map(AppNotification.fromJson).toList();
        _loading = false;
      });
      ShellScope.of(context).refreshBadges(_session);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _open(AppNotification item) async {
    if (item.unread) {
      try {
        await _session.api.patch('/api/notifications/${item.id}/read');
        if (!mounted) return;
        setState(() {
          _items = [
            for (final current in _items)
              if (current.id == item.id) current.copyWith(readAt: DateTime.now().toIso8601String()) else current,
          ];
        });
        ShellScope.of(context).refreshBadges(_session);
      } catch (_) {}
    }
    if (!mounted || item.relatedId == null) return;
    if (item.relatedType == 'conversation') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ThreadScreen(conversationId: item.relatedId!, title: item.title),
        ),
      );
      return;
    }
    if (item.relatedType == 'job') {
      try {
        final data = await _session.api.get('/api/jobs/${item.relatedId}');
        if (!mounted) return;
        final job = Job.fromJson(asMap(data['job']));
        await Navigator.push(context, MaterialPageRoute(builder: (_) => JobDetailScreen(job: job)));
      } catch (error) {
        if (mounted) showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: '$_error', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            EmptyView(icon: Icons.notifications_none, message: 'You are all caught up.'),
                          ],
                        )
                      : ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return ListTile(
                              leading: Icon(item.unread ? Icons.notifications_active : Icons.notifications_none),
                              title: Text(
                                item.title,
                                style: TextStyle(fontWeight: item.unread ? FontWeight.w800 : FontWeight.w500),
                              ),
                              subtitle: Text([
                                if ((item.body ?? '').isNotEmpty) item.body,
                                timeAgo(item.createdAt),
                              ].whereType<String>().join(' · ')),
                              onTap: () => _open(item),
                            );
                          },
                        ),
                ),
    );
  }
}
