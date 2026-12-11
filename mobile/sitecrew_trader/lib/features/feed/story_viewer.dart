import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/session.dart';
import '../../models/models.dart';

class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.stories});

  final List<StoryItem> stories;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  late final PageController _pages;
  var _index = 0;

  @override
  void initState() {
    super.initState();
    _pages = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markViewed(0));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _markViewed(int index) async {
    final story = widget.stories[index];
    try {
      await SessionScope.of(context).api.post('/api/stories/${story.id}/view');
    } catch (_) {}
  }

  void _go(int next) {
    if (next < 0 || next >= widget.stories.length) {
      Navigator.pop(context);
      return;
    }
    _pages.animateToPage(next, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    final media = resolveMediaUrl(story.mediaUrl);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.stories.length,
            onPageChanged: (index) {
              setState(() => _index = index);
              _markViewed(index);
            },
            itemBuilder: (context, index) {
              final item = widget.stories[index];
              final url = resolveMediaUrl(item.mediaUrl);
              if (url == null || isVideoUrl(url)) {
                return const Center(child: Icon(Icons.play_circle_outline, color: Colors.white, size: 64));
              }
              return Center(child: Image.network(url, fit: BoxFit.contain));
            },
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final width = MediaQuery.sizeOf(context).width;
                if (details.globalPosition.dx < width / 2) {
                  _go(_index - 1);
                } else {
                  _go(_index + 1);
                }
              },
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity > 250) {
                  _go(_index - 1);
                } else if (velocity < -250) {
                  _go(_index + 1);
                }
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      story.name,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          if (story.caption != null && story.caption!.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Text(story.caption!, style: const TextStyle(color: Colors.white, fontSize: 16)),
            ),
          if (media == null) const SizedBox.shrink(),
        ],
      ),
    );
  }
}
