import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

class ThreadScreen extends StatefulWidget {
  const ThreadScreen({super.key, required this.threadId});

  final String threadId;

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final _reply = TextEditingController();
  final _scroll = ScrollController();
  var _loading = true;
  var _sending = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _reply.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final session = SessionScope.of(context);
    final thread = session.desk?.threads.where((item) => item.id == widget.threadId).firstOrNull;
    if (thread == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      await session.openThread(thread);
    } catch (error) {
      if (mounted) session.flash(friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
      _jump();
    }
  }

  Future<void> _send() async {
    final session = SessionScope.of(context);
    final thread = session.desk?.threads.where((item) => item.id == widget.threadId).firstOrNull;
    if (thread == null || _reply.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await session.reply(thread, _reply.text);
      _reply.clear();
      _jump();
    } catch (error) {
      if (mounted) session.flash(friendlyError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final thread = SessionScope.of(context).desk?.threads.where((item) => item.id == widget.threadId).firstOrNull;
    return Scaffold(
      backgroundColor: Palette.paper,
      appBar: AppBar(
        backgroundColor: Palette.paper,
        foregroundColor: Palette.ink,
        elevation: 0,
        title: Text(thread?.name ?? 'Thread', style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
      ),
      body: thread == null
          ? const Center(child: Text('This thread has gone.'))
          : Column(
              children: [
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: Palette.copper, strokeWidth: 2))
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                          children: [
                            for (final line in thread.lines) _bubble(line),
                            if (thread.lines.isEmpty)
                              Text('No messages yet.', style: AppType.text(14, Palette.mute)),
                          ],
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 0, 14, 12 + MediaQuery.paddingOf(context).bottom),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _reply,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          style: AppType.text(15, Palette.ink),
                          decoration: const InputDecoration(hintText: 'Write a reply'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Pressable(
                        onTap: _sending ? null : _send,
                        child: Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: Palette.night, borderRadius: BorderRadius.circular(16)),
                          child: _sending
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _bubble(MailLine line) {
    return Align(
      alignment: line.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: line.mine ? Palette.night : Palette.card,
          borderRadius: BorderRadius.circular(16),
          border: line.mine ? null : Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.body, style: AppType.text(14, line.mine ? Colors.white : Palette.ink)),
            const SizedBox(height: 4),
            Text(line.when, style: AppType.text(11, line.mine ? Colors.white60 : Palette.faint)),
          ],
        ),
      ),
    );
  }
}
