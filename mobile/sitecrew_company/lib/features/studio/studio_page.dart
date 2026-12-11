import 'package:flutter/material.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import 'story_viewer.dart';

class StudioPage extends StatelessWidget {
  const StudioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final desk = SessionScope.of(context).desk!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        const PageHeading(
          kicker: 'The site, in pictures',
          title: 'Studio',
          detail: 'Stories first, then the work you have posted.',
        ),
        if (desk.stories.isEmpty && desk.posts.isEmpty)
          const EmptyNote(title: 'The studio is quiet', body: 'Posts and stories from the company will gather here.')
        else ...[
          if (desk.stories.isNotEmpty) ...[
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: desk.stories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final story = desk.stories[index];
                  return Pressable(
                    onTap: () => Navigator.of(context).push(
                      PageRouteBuilder(
                        opaque: true,
                        transitionDuration: const Duration(milliseconds: 280),
                        pageBuilder: (context, animation, secondary) => FadeTransition(
                          opacity: animation,
                          child: StoryViewer(initial: index),
                        ),
                      ),
                    ),
                    child: SizedBox(
                      width: 86,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: TonePlate(tone: story.tone, image: story.image, radius: 18)),
                          const SizedBox(height: 6),
                          Text(story.expires, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(11, Palette.mute)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (final post in desk.posts) ...[
            SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 168,
                    child: TonePlate(
                      tone: post.tone,
                      image: post.image,
                      radius: 20,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(post.place, style: AppType.display(26, Colors.white)),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.title, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
                        if (post.caption.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(post.caption, style: AppType.text(13, Palette.mute)),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          '${post.when}  ·  ${post.likes} likes  ·  ${post.comments} notes',
                          style: AppType.text(12, Palette.faint, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}
