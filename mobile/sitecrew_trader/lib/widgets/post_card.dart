import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'common.dart';
import 'fullscreen_gallery.dart';

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onSave,
    required this.onComment,
    this.onAuthor,
    this.onDelete,
  });

  final FeedPost post;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onComment;
  final VoidCallback? onAuthor;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final images = post.mediaUrls.where((url) => !isVideoUrl(url)).toList();
    final hasVideo = post.mediaUrls.any(isVideoUrl);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onAuthor,
                  child: CrewAvatar(
                    name: post.authorName,
                    url: post.authorAvatar,
                    verified: post.authorVerified,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onAuthor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                          '${postTypeLabel(post.postType)} · ${timeAgo(post.createdAt)}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onDelete != null)
                  IconButton(onPressed: onDelete, icon: const Icon(Icons.more_horiz)),
              ],
            ),
            if (post.title != null && post.title!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(post.title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
            if (post.caption.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(post.caption),
            ],
            if (post.location != null && post.location!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 16, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Expanded(child: Text(post.location!, style: const TextStyle(color: AppColors.muted))),
                ],
              ),
            ],
            if (images.isNotEmpty) ...[
              const SizedBox(height: 12),
              _PostImages(urls: images),
            ],
            if (hasVideo)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('This post includes a video. Open SiteCrew on the web to play it.'),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                _Action(
                  icon: post.likedByMe ? Icons.favorite : Icons.favorite_border,
                  color: post.likedByMe ? const Color(0xFFEF4444) : AppColors.muted,
                  label: '${post.likeCount}',
                  onTap: onLike,
                ),
                _Action(
                  icon: Icons.chat_bubble_outline,
                  color: AppColors.muted,
                  label: '${post.commentCount}',
                  onTap: onComment,
                ),
                const Spacer(),
                _Action(
                  icon: post.savedByMe ? Icons.bookmark : Icons.bookmark_border,
                  color: post.savedByMe ? AppColors.blue : AppColors.muted,
                  label: '${post.saveCount}',
                  onTap: onSave,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PostImages extends StatefulWidget {
  const _PostImages({required this.urls});

  final List<String> urls;

  @override
  State<_PostImages> createState() => _PostImagesState();
}

class _PostImagesState extends State<_PostImages> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openFullscreenImages(context, widget.urls, initialIndex: _index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 220,
          child: PageView.builder(
            itemCount: widget.urls.length,
            onPageChanged: (index) => _index = index,
            itemBuilder: (context, index) {
              return Image.network(
                resolveMediaUrl(widget.urls[index])!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFE2E8F0),
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
