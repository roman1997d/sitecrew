import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/fullscreen_gallery.dart';
import '../messages/thread_screen.dart';

class WorkerScreen extends StatefulWidget {
  const WorkerScreen({super.key, required this.workerId});

  final int workerId;

  @override
  State<WorkerScreen> createState() => _WorkerScreenState();
}

class _WorkerScreenState extends State<WorkerScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  var _following = false;
  Object? _error;
  WorkerProfile? _profile;
  List<FeedPost> _posts = const [];
  Map<String, dynamic> _rating = const {};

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
    try {
      final results = await Future.wait([
        _session.api.get('/api/workers/${widget.workerId}/profile'),
        _session.api.get('/api/follows/me'),
      ]);
      if (!mounted) return;
      final following = asMapList(results[1]['following']);
      setState(() {
        _profile = WorkerProfile.fromJson(asMap(results[0]['profile']));
        _posts = asMapList(results[0]['posts']).map(FeedPost.fromJson).toList();
        _rating = asMap(results[0]['rating']);
        _following = following.any((row) => asInt(row['following_id']) == widget.workerId);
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

  Future<void> _toggleFollow() async {
    try {
      if (_following) {
        await _session.api.delete('/api/follows/${widget.workerId}');
      } else {
        await _session.api.post('/api/follows/${widget.workerId}');
      }
      if (mounted) setState(() => _following = !_following);
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _message() async {
    try {
      final data = await _session.api.post('/api/conversations/workers', body: {
        'recipientWorkerId': widget.workerId,
      });
      final raw = data['conversation'];
      if (raw is! Map || !mounted) return;
      final conversation = Conversation.fromJson(Map<String, dynamic>.from(raw));
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ThreadScreen(
            conversationId: conversation.id,
            title: _profile?.fullName ?? 'Worker',
          ),
        ),
      );
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final isMe = widget.workerId == _session.userId;
    return Scaffold(
      appBar: AppBar(title: Text(profile?.fullName ?? 'Worker')),
      body: _loading
          ? const LoadingView()
          : _error != null || profile == null
              ? ErrorView(message: '${_error ?? 'Worker not found.'}', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final photo = resolveMediaUrl(profile.photo);
                            if (photo != null) openFullscreenImages(context, [photo]);
                          },
                          child: CrewAvatar(name: profile.fullName, url: profile.photo, radius: 32, verified: profile.verified),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                              Text(profile.tradeLabel),
                              if ((profile.city ?? '').isNotEmpty) Text(profile.city!),
                              if (_rating['average'] != null)
                                Text('${_rating['average']} ★', style: const TextStyle(color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    StatusPill(label: profile.availability, color: availabilityColor(profile.availability)),
                    if ((profile.bio ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(profile.bio!),
                    ],
                    if (!isMe) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _toggleFollow,
                              child: Text(_following ? 'Following' : 'Follow'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: OutlinedButton(onPressed: _message, child: const Text('Message'))),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text('Portfolio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    if (_posts.isEmpty) const Text('No posts yet.'),
                    for (final post in _posts) ...[
                      const SizedBox(height: 12),
                      Text(post.title ?? post.caption, maxLines: 3, overflow: TextOverflow.ellipsis),
                      if (post.mediaUrls.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: GestureDetector(
                            onTap: () => openFullscreenImages(context, post.mediaUrls),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                resolveMedia(post.mediaUrls.first),
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
    );
  }

  String resolveMedia(String path) {
    return resolveMediaUrl(path) ?? path;
  }
}
