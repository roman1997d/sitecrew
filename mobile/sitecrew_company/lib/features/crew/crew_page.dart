import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import '../inbox/thread_screen.dart';
import '../sheets.dart';

class CrewPage extends StatefulWidget {
  const CrewPage({super.key, required this.tab, required this.onTab});

  final int tab;
  final ValueChanged<int> onTab;

  @override
  State<CrewPage> createState() => _CrewPageState();
}

class _CrewPageState extends State<CrewPage> {
  final _trade = TextEditingController();
  final _city = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _trade.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() => _busy = true);
    try {
      await SessionScope.of(context).searchPeople(trade: _trade.text, city: _city.text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final desk = session.desk!;
    final detail = switch (widget.tab) {
      0 => '${desk.waiting.length} waiting',
      1 => '${desk.crew.length} on the tools',
      _ => '${session.found.length} to consider',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      child: Column(
        children: [
          PageHeading(kicker: 'People', title: 'Crew', detail: detail),
          ScrubSegment(
            labels: const ['Waiting', 'Hired', 'Find'],
            index: widget.tab,
            onChanged: widget.onTab,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(widget.tab),
                child: switch (widget.tab) {
                  0 => _people(
                      desk.waiting,
                      emptyTitle: 'No one is waiting',
                      emptyBody: 'Applications from the board will queue here.',
                      trailing: (person) => DecisionTrack(
                        key: ValueKey('track-${person.id}'),
                        onCommit: (hire) => session.decide(person, hire ? 'accepted' : 'rejected'),
                      ),
                    ),
                  1 => _hired(desk.crew),
                  _ => _find(session),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _people(List<Person> people, {required String emptyTitle, required String emptyBody, required Widget Function(Person person) trailing}) {
    if (people.isEmpty) {
      return ListView(physics: const BouncingScrollPhysics(), children: [EmptyNote(title: emptyTitle, body: emptyBody)]);
    }
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: people.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final person = people[index];
        return SoftCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              _identity(context, person),
              const SizedBox(height: 10),
              trailing(person),
            ],
          ),
        );
      },
    );
  }

  Widget _hired(List<Person> people) {
    if (people.isEmpty) {
      return ListView(
        physics: const BouncingScrollPhysics(),
        children: const [EmptyNote(title: 'The team is empty', body: 'Hire from Waiting and they will stand here.')],
      );
    }
    final leads = people.where((person) => person.leader).toList();
    final hands = people.where((person) => !person.leader).toList();
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        if (leads.isNotEmpty) ...[
          Text('Leads', style: AppType.text(12, Palette.mute, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final person in leads) ...[_hiredRow(person), const SizedBox(height: 8)],
        ],
        if (hands.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('On the tools', style: AppType.text(12, Palette.mute, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final person in hands) ...[_hiredRow(person), const SizedBox(height: 8)],
        ],
      ],
    );
  }

  Widget _hiredRow(Person person) {
    return SoftCard(
      onTap: () => showPersonSheet(context, person),
      child: Row(
        children: [
          AvatarMark(name: person.name, url: person.photo, size: 40),
          const SizedBox(width: 10),
          Expanded(child: _nameBlock(person)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: person.leader ? Palette.copperSoft : Palette.paper,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              person.leader ? 'Lead' : 'Crew',
              style: AppType.text(11, person.leader ? Palette.copperDeep : Palette.mute, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _find(CompanySession session) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        Row(
          children: [
            Expanded(child: _searchField(_trade, 'Trade')),
            const SizedBox(width: 8),
            Expanded(child: _searchField(_city, 'City')),
          ],
        ),
        const SizedBox(height: 8),
        DeskButton(label: _busy ? 'Searching' : 'Search the crew', busy: _busy, onTap: _search),
        const SizedBox(height: 14),
        if (session.found.isEmpty)
          const EmptyNote(title: 'No one matched', body: 'Try a trade, a city, or clear both to see suggestions.')
        else
          for (final person in session.found) ...[
            SoftCard(
              child: Row(
                children: [
                  AvatarMark(name: person.name, url: person.photo, size: 40),
                  const SizedBox(width: 10),
                  Expanded(child: _nameBlock(person)),
                  const SizedBox(width: 8),
                  _FindAction(
                    icon: Icons.person_outline_rounded,
                    label: 'View profile',
                    onTap: () => showWorkerProfile(context, person),
                  ),
                  const SizedBox(width: 6),
                  _FindAction(
                    icon: Icons.person_add_alt_rounded,
                    label: 'Invite',
                    filled: true,
                    onTap: () async {
                      try {
                        await session.invite(person);
                      } catch (error) {
                        if (mounted) session.flash(friendlyError(error));
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  _FindAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Message',
                    onTap: () => _message(person),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Future<void> _message(Person person) async {
    final session = SessionScope.of(context);
    try {
      final id = await session.startMessage(person);
      if (!mounted || id == null) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ThreadScreen(threadId: id)));
    } catch (error) {
      if (mounted) session.flash(friendlyError(error));
    }
  }

  Widget _searchField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _search(),
      style: AppType.text(14, Palette.ink),
      decoration: InputDecoration(hintText: hint, isDense: true),
    );
  }

  Widget _identity(BuildContext context, Person person) {
    return GestureDetector(
      onTap: () => showPersonSheet(context, person),
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          AvatarMark(name: person.name, url: person.photo, size: 40),
          const SizedBox(width: 10),
          Expanded(child: _nameBlock(person)),
          if (person.score > 0) Text('${person.score}', style: AppType.display(20, Palette.ink)),
        ],
      ),
    );
  }

  Widget _nameBlock(Person person) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(person.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(15, Palette.ink, weight: FontWeight.w600)),
        Text(
          '${person.trade}  ·  ${person.place}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.text(12, Palette.mute),
        ),
        Text(person.jobTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.text(12, Palette.faint)),
      ],
    );
  }
}

class _FindAction extends StatelessWidget {
  const _FindAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? Palette.night : Palette.paper,
            borderRadius: BorderRadius.circular(12),
            border: filled ? null : Border.all(color: Palette.line),
          ),
          child: Icon(icon, size: 18, color: filled ? Colors.white : Palette.ink),
        ),
      ),
    );
  }
}
