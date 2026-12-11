import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.postId});

  final int postId;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _body = TextEditingController();
  var _loading = true;
  var _sending = false;
  var _added = false;
  List<FeedComment> _comments = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await SessionScope.of(context).api.get('/api/feed/posts/${widget.postId}/comments');
      if (!mounted) return;
      setState(() {
        _comments = asMapList(data['comments']).map(FeedComment.fromJson).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showError(context, error);
    }
  }

  Future<void> _send() async {
    final text = _body.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      final data = await SessionScope.of(context).api.post(
        '/api/feed/posts/${widget.postId}/comment',
        body: {'body': text},
      );
      _body.clear();
      _added = true;
      final moderation = asMap(data['moderation']);
      if (mounted && moderation['status'] != null && moderation['status'] != 'visible') {
        showError(context, Exception('${moderation['message'] ?? 'Comment is waiting for review.'}'));
      }
      await _load();
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            const Text('Comments', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _comments.isEmpty
                      ? const EmptyView(icon: Icons.chat_bubble_outline, message: 'No comments yet.')
                      : ListView.builder(
                          itemCount: _comments.length,
                          itemBuilder: (context, index) {
                            final comment = _comments[index];
                            return ListTile(
                              title: Text(comment.authorName ?? 'SiteCrew'),
                              subtitle: Text(comment.body),
                            );
                          },
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _body,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'Write a comment'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _added),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
