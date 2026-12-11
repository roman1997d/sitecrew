import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/post_card.dart';
import '../jobs/company_screen.dart';
import '../jobs/find_work_screen.dart';
import '../profile/worker_screen.dart';
import '../search/search_screen.dart';
import '../shell/home_shell.dart';
import 'comments_sheet.dart';
import 'compose_post_screen.dart';
import 'story_viewer.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  Object? _error;
  List<FeedPost> _posts = const [];
  List<List<StoryItem>> _storyGroups = const [];
  List<RateInsight> _rates = const [];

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
      _loading = _posts.isEmpty;
      _error = null;
    });
    try {
      final profile = _session.profile;
      final interests = profile?.tradeInterests ?? const <String>[];
      final results = await Future.wait([
        _session.api.get('/api/feed'),
        _session.api.get('/api/stories/companies'),
        _session.api.get('/api/follows/me'),
        if (interests.isNotEmpty)
          _session.api.get('/api/jobs/trades/rates', query: {'names': interests.join(',')}),
      ]);
      final followed = asMapList(results[2]['following']).map((row) => asInt(row['following_id'])).toSet();
      final stories = asMapList(results[1]['stories'])
          .map(StoryItem.fromJson)
          .where((story) => story.companyId != null && followed.contains(story.companyId))
          .toList();
      final groups = <int, List<StoryItem>>{};
      for (final story in stories) {
        groups.putIfAbsent(story.companyId!, () => []).add(story);
      }
      if (!mounted) return;
      setState(() {
        _posts = asMapList(results[0]['posts']).map(FeedPost.fromJson).toList();
        _storyGroups = groups.values.toList();
        _rates = results.length > 3
            ? asMapList(results[3]['rates']).map(RateInsight.fromJson).toList()
            : const [];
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
    final index = _posts.indexWhere((item) => item.id == post.id);
    if (index < 0) return;
    final optimistic = post.copyWith(
      likedByMe: !post.likedByMe,
      likeCount: post.likeCount + (post.likedByMe ? -1 : 1),
    );
    setState(() => _posts[index] = optimistic);
    try {
      final data = await _session.api.post('/api/feed/posts/${post.id}/like');
      if (!mounted) return;
      setState(() {
        _posts[index] = post.copyWith(
          likedByMe: data['liked'] == true,
          likeCount: asInt(data['likeCount']),
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _posts[index] = post);
      showError(context, error);
    }
  }

  Future<void> _save(FeedPost post) async {
    final index = _posts.indexWhere((item) => item.id == post.id);
    if (index < 0) return;
    try {
      final data = await _session.api.post('/api/feed/posts/${post.id}/save');
      if (!mounted) return;
      setState(() {
        _posts[index] = post.copyWith(
          savedByMe: data['saved'] == true,
          saveCount: asInt(data['saveCount']),
        );
      });
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _comment(FeedPost post) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CommentsSheet(postId: post.id),
    );
    if (added == true && mounted) {
      final index = _posts.indexWhere((item) => item.id == post.id);
      if (index >= 0) {
        setState(() => _posts[index] = post.copyWith(commentCount: post.commentCount + 1));
      }
    }
  }

  Future<void> _delete(FeedPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('This removes the post from your portfolio.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _session.api.delete('/api/feed/posts/${post.id}');
      if (!mounted) return;
      setState(() => _posts = _posts.where((item) => item.id != post.id).toList());
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  void _openAuthor(FeedPost post) {
    if (post.authorId == _session.userId) {
      ShellScope.of(context).go(4);
      return;
    }
    final screen = post.authorRole == 'company'
        ? CompanyScreen(companyId: post.authorId)
        : WorkerScreen(workerId: post.authorId);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _vote(String vote) async {
    try {
      await _session.api.post('/api/jobs/trades/rates/feedback', body: {
        'insightDate': todayIso(),
        'vote': vote,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks, that helps the rate insight.')),
        );
      }
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppTitle(),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const ComposePostScreen()),
          );
          if (created == true) _load();
        },
        backgroundColor: AppColors.orange,
        foregroundColor: AppColors.navy,
        icon: const Icon(Icons.add),
        label: const Text('Post'),
      ),
      body: _loading
          ? const LoadingView()
          : _error != null && _posts.isEmpty
              ? ErrorView(message: '$_error', onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: _storyRow()),
                      SliverToBoxAdapter(child: _findJobsButton()),
                      if (_rates.isNotEmpty) SliverToBoxAdapter(child: _rateCard()),
                      if (_posts.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyView(
                            icon: Icons.dynamic_feed_outlined,
                            message: 'No posts yet. Share a finished job or follow companies.',
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                          sliver: SliverList.separated(
                            itemCount: _posts.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final post = _posts[index];
                              final mine = post.authorId == _session.userId;
                              return PostCard(
                                post: post,
                                onLike: () => _like(post),
                                onSave: () => _save(post),
                                onComment: () => _comment(post),
                                onAuthor: () => _openAuthor(post),
                                onDelete: mine ? () => _delete(post) : null,
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _storyRow() {
    if (_storyGroups.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
          'Follow companies to see their stories here.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return SizedBox(
      height: 104,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        scrollDirection: Axis.horizontal,
        itemCount: _storyGroups.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final group = _storyGroups[index];
          final first = group.first;
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StoryViewer(stories: group)),
            ),
            child: SizedBox(
              width: 72,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.orange, width: 2),
                    ),
                    child: CrewAvatar(name: first.name, url: first.avatar, radius: 26),
                  ),
                  const SizedBox(height: 6),
                  Text(first.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _rateCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daily rate insight', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final rate in _rates.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${rate.tradeName}: ${[
                      if (money(rate.hourly).isNotEmpty) '${money(rate.hourly)}/hr',
                      if (money(rate.day).isNotEmpty) '${money(rate.day)}/day',
                    ].join(' · ')}',
                  ),
                ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _vote('up'),
                    icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                    label: const Text('Looks right'),
                  ),
                  TextButton.icon(
                    onPressed: () => _vote('down'),
                    icon: const Icon(Icons.thumb_down_alt_outlined, size: 18),
                    label: const Text('Too far off'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _findJobsButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Material(
        color: Colors.white,
        elevation: 0,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FindWorkScreen()),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.blue,
                  child: Icon(Icons.search, color: Colors.white),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Find Jobs', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      SizedBox(height: 2),
                      Text(
                        'Search by trade, city or company',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.navy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
