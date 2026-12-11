import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../shell/home_shell.dart';
import 'thread_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  Object? _error;
  List<Conversation> _conversations = const [];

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
      _loading = _conversations.isEmpty;
      _error = null;
    });
    try {
      final data = await _session.api.get('/api/conversations');
      if (!mounted) return;
      setState(() {
        _conversations = asMapList(data['conversations']).map(Conversation.fromJson).toList();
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

  @override
  Widget build(BuildContext context) {
    final myId = _session.userId ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: '$_error', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _conversations.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            EmptyView(icon: Icons.chat_bubble_outline, message: 'No conversations yet.'),
                          ],
                        )
                      : ListView.separated(
                          itemCount: _conversations.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final conversation = _conversations[index];
                            final title = conversation.titleFor(myId);
                            return ListTile(
                              leading: CrewAvatar(name: title, url: conversation.avatarFor(myId)),
                              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                (conversation.jobTitle ?? '').isEmpty ? 'Direct message' : conversation.jobTitle!,
                              ),
                              trailing: conversation.unreadCount > 0
                                  ? Badge(label: Text('${conversation.unreadCount}'))
                                  : null,
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ThreadScreen(
                                      conversationId: conversation.id,
                                      title: title,
                                    ),
                                  ),
                                );
                                if (mounted) _load();
                              },
                            );
                          },
                        ),
                ),
    );
  }
}
