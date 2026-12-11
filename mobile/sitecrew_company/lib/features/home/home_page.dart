import 'package:flutter/material.dart';

import '../../core/parse.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import '../sheets.dart';
import '../shell/desk_shell.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final desk = session.desk!;
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final waiting = desk.waiting;
    final detail = waiting.isEmpty
        ? (desk.openJobs == 0 ? 'The board is clear.' : '${desk.openJobs} open on the board.')
        : '${waiting.length} waiting on a decision.';

    return RefreshIndicator(
      color: Palette.copper,
      backgroundColor: Palette.card,
      onRefresh: session.reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        children: [
          PageHeading(kicker: friendlyDate(now), title: 'Today', detail: '$greeting. $detail'),
          _Stats(deskOpen: desk.openJobs, positions: desk.positions, waiting: waiting.length, crew: desk.crew.length, leads: desk.leads, unread: desk.unreadMail),
          const SizedBox(height: 16),
          const _Actions(),
          const SizedBox(height: 18),
          Text('Needs you', style: AppType.text(13, Palette.mute, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (waiting.isEmpty)
            const EmptyNote(title: 'No one is waiting', body: 'New applications will land here, ready to hire or pass.')
          else
            const _DecisionCard(),
          if (desk.jobs.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: Text('On the board', style: AppType.text(13, Palette.mute, weight: FontWeight.w600))),
                GestureDetector(
                  onTap: () => DeskJump.of(context).go(1),
                  child: Text('All jobs', style: AppType.text(13, Palette.copper, weight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: desk.jobs.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final job = desk.jobs[index];
                  return SizedBox(
                    width: 220,
                    child: SoftCard(
                      onTap: () => showJobSheet(context, job),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(job.trade, style: AppType.text(12, Palette.copper, weight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(job.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
                          const Spacer(),
                          Text('${job.city}  ·  ${job.rate}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(12, Palette.mute)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DecisionCard extends StatelessWidget {
  const _DecisionCard();

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final people = session.desk!.waiting;
    if (people.isEmpty) return const SizedBox.shrink();
    final person = people.first;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (people.length > 1)
          Positioned(
            left: 12,
            right: 12,
            top: 0,
            child: Container(
              height: 18,
              decoration: BoxDecoration(
                color: Palette.paperDeep,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Palette.line),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(top: people.length > 1 ? 8 : 0),
          child: SoftCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => showPersonSheet(context, person),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      AvatarMark(name: person.name, url: person.photo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(person.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('${person.trade}  ·  ${person.place}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(13, Palette.mute)),
                          ],
                        ),
                      ),
                      if (person.score > 0)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${person.score}', style: AppType.display(22, Palette.ink)),
                            Text('match', style: AppType.text(11, Palette.faint)),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Palette.copperSoft, borderRadius: BorderRadius.circular(10)),
                  child: Text(person.jobTitle, style: AppType.text(12, Palette.copperDeep, weight: FontWeight.w600)),
                ),
                const SizedBox(height: 12),
                DecisionTrack(
                  key: ValueKey(person.id),
                  onCommit: (hire) => session.decide(person, hire ? 'accepted' : 'rejected'),
                ),
                if (people.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${people.length - 1} more in Crew', style: AppType.text(12, Palette.faint)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({
    required this.deskOpen,
    required this.positions,
    required this.waiting,
    required this.crew,
    required this.leads,
    required this.unread,
  });

  final int deskOpen;
  final int positions;
  final int waiting;
  final int crew;
  final int leads;
  final int unread;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: [
        _Stat(
          label: 'Open jobs',
          value: deskOpen,
          foot: '$positions positions',
          icon: Icons.work_outline_rounded,
          tint: Palette.copperSoft,
          ink: Palette.copperDeep,
          spark: const [0.2, 0.35, 0.3, 0.55, 0.5, 0.8],
          onTap: () => DeskJump.of(context).go(1),
        ),
        _Stat(
          label: 'Waiting',
          value: waiting,
          foot: 'Need a decision',
          icon: Icons.person_outline_rounded,
          tint: Palette.nightSoft.withValues(alpha: 0.08),
          ink: Palette.night,
          spark: const [0.7, 0.55, 0.6, 0.4, 0.45, 0.25],
          sparkColor: Palette.night,
          onTap: () => DeskJump.of(context).go(2, crewTab: 0),
        ),
        _Stat(
          label: 'On the team',
          value: crew,
          foot: '$leads leads',
          icon: Icons.groups_outlined,
          tint: Palette.mossSoft,
          ink: Palette.moss,
          spark: const [0.3, 0.4, 0.35, 0.6, 0.7, 0.9],
          sparkColor: Palette.moss,
          onTap: () => DeskJump.of(context).go(2, crewTab: 1),
        ),
        _Stat(
          label: 'Unread',
          value: unread,
          foot: 'In the inbox',
          icon: Icons.chat_bubble_outline_rounded,
          tint: Palette.goldSoft,
          ink: const Color(0xFF8A5A12),
          spark: const [0.4, 0.5, 0.35, 0.55, 0.45, 0.6],
          sparkColor: const Color(0xFFC9892D),
          onTap: () => DeskJump.of(context).go(3),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.foot,
    required this.icon,
    required this.tint,
    required this.ink,
    required this.spark,
    required this.onTap,
    this.sparkColor = Palette.copper,
  });

  final String label;
  final int value;
  final String foot;
  final IconData icon;
  final Color tint;
  final Color ink;
  final List<double> spark;
  final Color sparkColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(9)),
                child: Icon(icon, size: 16, color: ink),
              ),
              const Spacer(),
              Sparkline(points: spark, color: sparkColor),
            ],
          ),
          const Spacer(),
          CountText(value: value, style: AppType.display(28, Palette.ink)),
          Text(label, style: AppType.text(13, Palette.ink, weight: FontWeight.w600, height: 1.1)),
          Text(foot, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(11, Palette.mute, height: 1.2)),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _Action(icon: Icons.add_rounded, label: 'Post job', tint: Palette.copperSoft, ink: Palette.copperDeep, onTap: () => showPostJobSheet(context))),
        const SizedBox(width: 10),
        Expanded(child: _Action(icon: Icons.search_rounded, label: 'Find crew', tint: const Color(0xFFE7EAF2), ink: Palette.night, onTap: () => DeskJump.of(context).go(2, crewTab: 2))),
        const SizedBox(width: 10),
        Expanded(child: _Action(icon: Icons.photo_outlined, label: 'Studio', tint: Palette.mossSoft, ink: Palette.moss, onTap: () => DeskJump.of(context).go(4))),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.tint, required this.ink, required this.onTap});

  final IconData icon;
  final String label;
  final Color tint;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Palette.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: ink),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppType.text(12, Palette.ink, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
