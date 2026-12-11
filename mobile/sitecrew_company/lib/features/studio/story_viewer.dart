import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';

class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.initial});

  final int initial;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> with SingleTickerProviderStateMixin {
  late final PageController _pages = PageController(initialPage: widget.initial);
  late final AnimationController _timer = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  late int _index = widget.initial;

  @override
  void initState() {
    super.initState();
    _timer.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      final count = SessionScope.of(context).desk?.stories.length ?? 0;
      if (_index >= count - 1) {
        Navigator.of(context).pop();
        return;
      }
      _pages.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    });
    _timer.forward();
  }

  @override
  void dispose() {
    _timer.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _go(int index, int count) {
    if (index < 0) return;
    if (index >= count) {
      Navigator.of(context).pop();
      return;
    }
    _pages.animateToPage(index, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final stories = SessionScope.of(context).desk?.stories ?? const [];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Palette.night,
        body: stories.isEmpty
            ? const SizedBox.shrink()
            : GestureDetector(
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 500) Navigator.of(context).pop();
                },
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _pages,
                      itemCount: stories.length,
                      onPageChanged: (index) {
                        setState(() => _index = index);
                        _timer.forward(from: 0);
                      },
                      itemBuilder: (context, index) {
                        final story = stories[index];
                        return TonePlate(
                          tone: story.tone,
                          image: story.image,
                          radius: 0,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(22, 0, 22, 28 + MediaQuery.paddingOf(context).bottom),
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              child: Text(story.caption, style: AppType.display(32, Colors.white)),
                            ),
                          ),
                        );
                      },
                    ),
                    Positioned.fill(
                      child: Row(
                        children: [
                          Expanded(child: GestureDetector(onTap: () => _go(_index - 1, stories.length))),
                          Expanded(child: GestureDetector(onTap: () => _go(_index + 1, stories.length))),
                        ],
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 10,
                      left: 16,
                      right: 16,
                      child: Row(
                        children: [
                          for (var i = 0; i < stories.length; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: SizedBox(
                                    height: 3,
                                    child: i == _index
                                        ? AnimatedBuilder(
                                            animation: _timer,
                                            builder: (context, child) => LinearProgressIndicator(
                                              value: _timer.value,
                                              backgroundColor: Colors.white24,
                                              color: Colors.white,
                                              minHeight: 3,
                                            ),
                                          )
                                        : ColoredBox(color: i < _index ? Colors.white : Colors.white24),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 22,
                      right: 8,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
