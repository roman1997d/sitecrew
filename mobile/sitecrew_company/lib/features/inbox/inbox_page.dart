import 'package:flutter/material.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import 'thread_screen.dart';

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final desk = SessionScope.of(context).desk!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        PageHeading(
          kicker: 'Messages',
          title: 'Inbox',
          detail: desk.unreadMail == 0 ? 'You are caught up.' : '${desk.unreadMail} still unread',
        ),
        if (desk.threads.isEmpty)
          const EmptyNote(title: 'No conversations yet', body: 'When a worker writes, the thread will sit here.')
        else
          for (final thread in desk.threads) ...[
            SoftCard(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => ThreadScreen(threadId: thread.id)));
              },
              child: Row(
                children: [
                  AvatarMark(name: thread.name, url: thread.photo, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          thread.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.text(15, Palette.ink, weight: thread.unread > 0 ? FontWeight.w700 : FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(thread.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(13, Palette.mute)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(thread.when, style: AppType.text(11, Palette.faint)),
                      const SizedBox(height: 6),
                      if (thread.unread > 0)
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Palette.copper, shape: BoxShape.circle))
                      else
                        const SizedBox(height: 8),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
