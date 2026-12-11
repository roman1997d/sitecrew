import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/parse.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import 'story_viewer.dart';

const _postTypes = <String, String>{
  'work_completed': 'Past work',
  'certification': 'Course / qualification',
  'skills': 'Skills offered',
  'progress': 'Current project',
  'company_update': 'Company update',
};

class StudioPage extends StatelessWidget {
  const StudioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final desk = SessionScope.of(context).desk!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        PageHeading(
          kicker: 'The site, in pictures',
          title: 'Studio',
          detail: 'Stories first, then the work you have posted.',
          action: _AddPost(onTap: () => showComposePost(context)),
        ),
        if (desk.stories.isEmpty && desk.posts.isEmpty)
          const EmptyNote(title: 'The studio is quiet', body: 'Add a portfolio item the same way you do on the website.')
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
                        Text(
                          _postTypes[post.postType] ?? 'Past work',
                          style: AppType.text(11, Palette.copper, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(post.title, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
                        if (post.projectSize.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(post.projectSize, style: AppType.text(12, Palette.mute)),
                        ],
                        if (post.caption.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(post.caption, style: AppType.text(13, Palette.mute)),
                        ],
                        if (post.tags.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(post.tags.map((tag) => '#$tag').join('  '), style: AppType.text(12, Palette.faint, weight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 4),
                        Text('${post.place}  ·  ${post.when}', style: AppType.text(12, Palette.faint)),
                        const SizedBox(height: 10),
                        _Stats(post: post),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _PostAction(
                                icon: Icons.edit_outlined,
                                label: 'Edit',
                                onTap: () => showComposePost(context, post),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PostAction(
                                icon: Icons.delete_outline_rounded,
                                label: 'Delete',
                                danger: true,
                                onTap: () => _deletePost(context, post),
                              ),
                            ),
                          ],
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

class _AddPost extends StatelessWidget {
  const _AddPost({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add portfolio item',
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.night,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.post});

  final SitePost post;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.visibility_outlined, post.views, 'Views', 'views'),
      (Icons.favorite_border_rounded, post.likes, 'Likes', 'likes'),
      (Icons.chat_bubble_outline_rounded, post.comments, 'Comments', 'comments'),
      (Icons.bookmark_border_rounded, post.saves, 'Saved', 'saves'),
      (Icons.sentiment_satisfied_alt_outlined, post.reactions, 'Reactions', 'likes'),
    ];
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Pressable(
              onTap: () => showPostEngagement(context, post, item.$4),
              child: Column(
                children: [
                  Icon(item.$1, size: 16, color: Palette.mute),
                  const SizedBox(height: 4),
                  Text('${item.$2}', style: AppType.text(14, Palette.ink, weight: FontWeight.w600)),
                  Text(item.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(10, Palette.faint)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? Palette.rose : Palette.ink;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: danger ? const Color(0xFFF8E8E6) : Palette.paper,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: danger ? const Color(0xFFE7C8C4) : Palette.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: ink),
              const SizedBox(width: 6),
              Text(label, style: AppType.text(13, ink, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _deletePost(BuildContext context, SitePost post) async {
  final remove = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Palette.card,
        title: Text('Delete this post?', style: AppType.display(22, Palette.ink)),
        content: Text('"${post.title}" will be removed from the portfolio.', style: AppType.text(14, Palette.mute)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Keep', style: AppType.text(15, Palette.ink, weight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: AppType.text(15, Palette.rose, weight: FontWeight.w600)),
          ),
        ],
      );
    },
  );
  if (remove != true || !context.mounted) return;
  final session = SessionScope.of(context);
  try {
    await session.deletePost(post);
  } catch (error) {
    session.flash(friendlyError(error));
  }
}

Future<void> showComposePost(BuildContext context, [SitePost? post]) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: _ComposePostSheet(post: post),
      );
    },
  );
}

class _ComposePostSheet extends StatefulWidget {
  const _ComposePostSheet({this.post});

  final SitePost? post;

  @override
  State<_ComposePostSheet> createState() => _ComposePostSheetState();
}

class _ComposePostSheetState extends State<_ComposePostSheet> {
  final _title = TextEditingController();
  final _caption = TextEditingController();
  final _location = TextEditingController();
  final _size = TextEditingController();
  final _tags = TextEditingController();
  String _type = 'work_completed';
  List<XFile> _photos = const [];
  String? _error;
  var _busy = false;

  bool get _editing => widget.post != null;

  @override
  void initState() {
    super.initState();
    final post = widget.post;
    if (post == null) return;
    _title.text = post.title;
    _caption.text = post.caption;
    _location.text = post.place;
    _size.text = post.projectSize;
    _tags.text = post.tags.join(', ');
    _type = _postTypes.containsKey(post.postType) ? post.postType : 'work_completed';
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    _location.dispose();
    _size.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final files = await ImagePicker().pickMultiImage(limit: 3);
    if (!mounted || files.isEmpty) return;
    setState(() => _photos = files.take(3).toList());
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    final caption = _caption.text.trim();
    if (title.length < 2) {
      setState(() => _error = 'Title must have at least 2 characters.');
      return;
    }
    if (caption.length < 2) {
      setState(() => _error = 'Description must have at least 2 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final tags = _tags.text.split(',').map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toList();
    final photos = _photos.map((file) => file.path).toList();
    try {
      final session = SessionScope.of(context);
      final existing = widget.post;
      if (existing == null) {
        await session.publishPost(
          postType: _type,
          title: title,
          caption: caption,
          location: _location.text,
          projectSize: _size.text,
          tags: tags,
          photos: photos,
        );
      } else {
        await session.updatePost(
          existing: existing,
          postType: _type,
          title: title,
          caption: caption,
          location: _location.text,
          projectSize: _size.text,
          tags: tags,
          photos: photos,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.92,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
        physics: const BouncingScrollPhysics(),
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: Palette.line, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          Text('Portfolio', style: AppType.text(12, Palette.mute, weight: FontWeight.w600)),
          Text(_editing ? 'Edit portfolio item' : 'Add a post', style: AppType.display(28, Palette.ink)),
          const SizedBox(height: 4),
          Text('Same fields as the website: type, title, description, place, size, tags, photos.', style: AppType.text(13, Palette.mute)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in _postTypes.entries)
                Pressable(
                  onTap: () => setState(() => _type = entry.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _type == entry.key ? Palette.night : Palette.paper,
                      borderRadius: BorderRadius.circular(999),
                      border: _type == entry.key ? null : Border.all(color: Palette.line),
                    ),
                    child: Text(entry.value, style: AppType.text(12, _type == entry.key ? Colors.white : Palette.ink, weight: FontWeight.w600)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const FieldLabel(label: 'Title'),
          TextField(controller: _title, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'Chelsea strip-out')),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Description'),
          TextField(
            controller: _caption,
            minLines: 3,
            maxLines: 5,
            style: AppType.text(15, Palette.ink),
            decoration: const InputDecoration(hintText: 'What was done, and what comes next.'),
          ),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Location'),
          TextField(controller: _location, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'Chelsea')),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Project size'),
          TextField(controller: _size, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'Whole flat')),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Tags'),
          TextField(controller: _tags, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'fit-out, electrics')),
          const SizedBox(height: 12),
          Pressable(
            onTap: _busy ? null : _pick,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Palette.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Palette.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.photo_library_outlined, size: 18, color: Palette.ink),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _photos.isEmpty
                          ? (_editing ? 'Replace with up to 3 photos' : 'Add up to 3 photos')
                          : '${_photos.length} photo${_photos.length == 1 ? '' : 's'} selected',
                      style: AppType.text(14, Palette.ink, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: AppType.text(13, Palette.rose, weight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          DeskButton(
            label: _busy ? (_editing ? 'Saving' : 'Publishing') : (_editing ? 'Save changes' : 'Publish to portfolio'),
            busy: _busy,
            onTap: _publish,
          ),
        ],
      ),
    );
  }
}

Future<void> showPostEngagement(BuildContext context, SitePost post, String tab) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) => _EngagementSheet(post: post, initial: tab),
  );
}

class _EngagementSheet extends StatefulWidget {
  const _EngagementSheet({required this.post, required this.initial});

  final SitePost post;
  final String initial;

  @override
  State<_EngagementSheet> createState() => _EngagementSheetState();
}

class _EngagementSheetState extends State<_EngagementSheet> {
  late String _tab = widget.initial;
  Map<String, dynamic>? _data;
  String? _error;
  var _loading = false;
  var _started = false;

  static const _tabs = [
    ('views', 'Views'),
    ('likes', 'Likes'),
    ('comments', 'Comments'),
    ('saves', 'Saved'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final session = SessionScope.of(context);
    if (session.preview || int.tryParse(widget.post.id) == null) {
      setState(() => _data = _sample());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await session.api.get('/api/feed/posts/${widget.post.id}/engagement');
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(error);
      });
    }
  }

  Map<String, dynamic> _sample() {
    const names = ['Lewis Adeyemi', 'Priya Shah', 'Marcus Hale', 'Tom Gallagher'];
    List<Map<String, dynamic>> people(int count) {
      return [
        for (var i = 0; i < count && i < names.length; i++) {'name': names[i], 'at': 'Today'},
      ];
    }

    return {
      'views': people(widget.post.views == 0 ? 0 : 3),
      'likes': people(widget.post.likes == 0 ? 0 : 2),
      'comments': widget.post.comments == 0
          ? const []
          : [
              {'name': 'Lewis Adeyemi', 'at': 'Today', 'body': 'Clean finish. We can follow on Monday.'},
            ],
      'saves': people(widget.post.saves == 0 ? 0 : 1),
      'preview': true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final rows = asList(_data?[_tab]).map(asMap).toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Statistics', style: AppType.text(12, Palette.mute, weight: FontWeight.w600)),
                Text(widget.post.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(24, Palette.ink)),
                if (_data?['preview'] == true)
                  Text('Sample names from the preview desk.', style: AppType.text(12, Palette.faint)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                for (final tab in _tabs) ...[
                  Pressable(
                    onTap: () => setState(() => _tab = tab.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _tab == tab.$1 ? Palette.night : Palette.paper,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(tab.$2, style: AppType.text(13, _tab == tab.$1 ? Colors.white : Palette.ink, weight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Palette.copper))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
                    children: [
                      if (_error != null)
                        Text(_error!, style: AppType.text(13, Palette.rose, weight: FontWeight.w600))
                      else if (rows.isEmpty)
                        Text('Nobody here yet.', style: AppType.text(14, Palette.mute))
                      else
                        for (final row in rows)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(asString(row['name'], fallback: 'SiteCrew user'), style: AppType.text(15, Palette.ink, weight: FontWeight.w600)),
                                Text(timeAgo(row['at']).isEmpty ? asString(row['at']) : timeAgo(row['at']), style: AppType.text(12, Palette.faint)),
                                if (asString(row['body']).isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(asString(row['body']), style: AppType.text(13, Palette.mute)),
                                  ),
                              ],
                            ),
                          ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
