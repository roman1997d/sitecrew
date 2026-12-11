import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';
import '../feed/comments_sheet.dart';
import '../jobs/company_screen.dart';
import '../shell/home_shell.dart';
import 'worker_screen.dart';

class SavedPostsScreen extends StatefulWidget {
  const SavedPostsScreen({super.key});

  @override
  State<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends State<SavedPostsScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  Object? _error;
  List<FeedPost> _posts = const [];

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
    setState(() => _error = null);
    try {
      final data = await _session.api.get('/api/feed/saved');
      if (!mounted) return;
      setState(() {
        _posts = asMapList(data['posts']).map(FeedPost.fromJson).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _like(FeedPost post) async {
    try {
      final data = await _session.api.post('/api/feed/posts/${post.id}/like');
      if (!mounted) return;
      setState(() {
        _posts = [
          for (final item in _posts)
            if (item.id == post.id)
              item.copyWith(likedByMe: data['liked'] == true, likeCount: asInt(data['likeCount']))
            else
              item,
        ];
      });
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _comment(FeedPost post) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CommentsSheet(postId: post.id),
    );
  }

  Future<void> _unsave(FeedPost post) async {
    try {
      await _session.api.post('/api/feed/posts/${post.id}/save');
      if (!mounted) return;
      setState(() => _posts = _posts.where((item) => item.id != post.id).toList());
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  void _openAuthor(FeedPost post) {
    if (post.authorId == _session.userId) {
      Navigator.pop(context);
      ShellScope.of(context).go(4);
      return;
    }
    final screen = post.authorRole == 'company'
        ? CompanyScreen(companyId: post.authorId)
        : WorkerScreen(workerId: post.authorId);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved posts')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: '$_error', onRetry: _load)
              : _posts.isEmpty
                  ? const EmptyView(icon: Icons.bookmark_outline, message: 'Posts you save will show up here.')
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final post = _posts[index];
                        return PostCard(
                          post: post,
                          onLike: () => _like(post),
                          onSave: () => _unsave(post),
                          onComment: () => _comment(post),
                          onAuthor: () => _openAuthor(post),
                        );
                      },
                    ),
    );
  }
}
