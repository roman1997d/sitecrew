import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/parse.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'inbox/thread_screen.dart';

Future<void> showAccountSheet(BuildContext context) {
  return _sheet(context, const _AccountSheet());
}

Future<void> showNotesSheet(BuildContext context) {
  return _sheet(context, const _NotesSheet());
}

Future<void> showJobSheet(BuildContext context, SiteJob job) {
  return _sheet(context, _JobSheet(jobId: job.id));
}

Future<void> showPostJobSheet(BuildContext context) {
  return _sheet(context, const _PostJobSheet());
}

Future<void> showPersonSheet(BuildContext context, Person person) {
  return _sheet(context, _PersonSheet(person: person));
}

Future<void> showWorkerProfile(BuildContext context, Person person) {
  return _sheet(context, _WorkerProfileSheet(person: person));
}

Future<void> _sheet(BuildContext context, Widget child) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: child,
      );
    },
  );
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 12),
        decoration: BoxDecoration(color: Palette.paperDeep, borderRadius: BorderRadius.circular(99)),
      ),
    );
  }
}

class _AccountSheet extends StatefulWidget {
  const _AccountSheet();

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  TextEditingController? _name;
  TextEditingController? _city;
  TextEditingController? _website;
  TextEditingController? _description;
  var _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name != null) return;
    final account = SessionScope.of(context).account!;
    _name = TextEditingController(text: account.name);
    _city = TextEditingController(text: account.city);
    _website = TextEditingController(text: account.website);
    _description = TextEditingController(text: account.description);
  }

  @override
  void dispose() {
    _name?.dispose();
    _city?.dispose();
    _website?.dispose();
    _description?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name!.text.trim().length < 2) return;
    setState(() => _busy = true);
    await SessionScope.of(context).saveProfile(
      name: _name!.text.trim(),
      city: _city!.text.trim(),
      website: _website!.text.trim(),
      description: _description!.text.trim(),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final account = session.account!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Handle(),
          Row(
            children: [
              AvatarMark(name: account.name, url: account.logoUrl, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.placeLine, style: AppType.text(13, Palette.mute)),
                    Text(account.email, style: AppType.text(13, Palette.faint)),
                  ],
                ),
              ),
            ],
          ),
          if (account.trades.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final trade in account.trades)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(8)),
                    child: Text(trade, style: AppType.text(12, Palette.ink, weight: FontWeight.w600)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const FieldLabel(label: 'Company'),
          TextField(controller: _name, style: AppType.text(15, Palette.ink)),
          const SizedBox(height: 10),
          const FieldLabel(label: 'City'),
          TextField(controller: _city, style: AppType.text(15, Palette.ink)),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Website'),
          TextField(controller: _website, style: AppType.text(15, Palette.ink)),
          const SizedBox(height: 10),
          const FieldLabel(label: 'About'),
          TextField(controller: _description, minLines: 2, maxLines: 4, style: AppType.text(15, Palette.ink)),
          const SizedBox(height: 16),
          DeskButton(label: _busy ? 'Saving' : 'Save profile', busy: _busy, onTap: _save),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Sign out',
            onTap: () async {
              Navigator.of(context).pop();
              await session.logout();
            },
          ),
        ],
      ),
    );
  }
}

class _NotesSheet extends StatelessWidget {
  const _NotesSheet();

  @override
  Widget build(BuildContext context) {
    final notes = SessionScope.of(context).desk?.notes ?? const <DeskNote>[];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Handle(),
          Text('Notes', style: AppType.display(28, Palette.ink)),
          const SizedBox(height: 12),
          if (notes.isEmpty)
            const EmptyNote(title: 'All quiet', body: 'Alerts from jobs and messages will collect here.')
          else
            for (final note in notes.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  color: note.unread ? Palette.copperSoft : Palette.paper,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note.title, style: AppType.text(14, Palette.ink, weight: FontWeight.w600)),
                      if (note.body.isNotEmpty) Text(note.body, style: AppType.text(13, Palette.mute)),
                      Text(note.when, style: AppType.text(11, Palette.faint)),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _JobSheet extends StatelessWidget {
  const _JobSheet({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final job = session.desk?.jobs.where((item) => item.id == jobId).firstOrNull;
    if (job == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Handle(),
          Text(job.trade, style: AppType.text(12, Palette.copper, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(job.title, style: AppType.display(28, Palette.ink)),
          const SizedBox(height: 6),
          Text('${job.city}  ·  ${job.rate}', style: AppType.text(14, Palette.mute)),
          if (job.duration.isNotEmpty) Text(job.duration, style: AppType.text(13, Palette.faint)),
          const SizedBox(height: 10),
          Text(
            job.description.isEmpty ? 'No description yet.' : job.description,
            style: AppType.text(14, Palette.ink),
          ),
          const SizedBox(height: 8),
          Text('${job.applicants} applied  ·  ${job.workers} needed', style: AppType.text(13, Palette.mute, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          DeskButton(
            label: job.isOpen ? 'Close this job' : 'Reopen this job',
            onTap: () async {
              await session.toggleJob(job);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _PersonSheet extends StatelessWidget {
  const _PersonSheet({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final live = session.desk?.waiting.where((item) => item.id == person.id).firstOrNull ?? person;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Handle(),
          Row(
            children: [
              AvatarMark(name: live.name, url: live.photo, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(live.name, style: AppType.display(26, Palette.ink)),
                    Text('${live.trade}  ·  ${live.place}', style: AppType.text(13, Palette.mute)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(live.jobTitle, style: AppType.text(14, Palette.ink, weight: FontWeight.w600)),
          Text(live.availability, style: AppType.text(13, Palette.mute)),
          if (live.score > 0) Text('${live.score} match', style: AppType.text(13, Palette.copper, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          if (live.status == 'pending')
            DecisionTrack(
              onCommit: (hire) async {
                final ok = await session.decide(live, hire ? 'accepted' : 'rejected');
                if (ok && context.mounted) Navigator.of(context).pop();
                return ok;
              },
            )
          else if (live.status == 'suggested')
            DeskButton(
              label: 'Send an offer',
              onTap: () async {
                try {
                  await session.invite(live);
                  if (context.mounted) Navigator.of(context).pop();
                } catch (error) {
                  session.flash(friendlyError(error));
                }
              },
            ),
        ],
      ),
    );
  }
}

class _PostJobSheet extends StatefulWidget {
  const _PostJobSheet();

  @override
  State<_PostJobSheet> createState() => _PostJobSheetState();
}

class _PostJobSheetState extends State<_PostJobSheet> {
  final _title = TextEditingController();
  final _trade = TextEditingController();
  final _city = TextEditingController();
  final _rate = TextEditingController();
  final _description = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _trade.dispose();
    _city.dispose();
    _rate.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_title.text.trim().length < 3 || _trade.text.trim().length < 2 || _description.text.trim().length < 10) {
      setState(() => _error = 'Add a title, a trade, and a short description.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SessionScope.of(context).postJob(
        title: _title.text.trim(),
        trade: _trade.text.trim(),
        city: _city.text.trim(),
        rate: _rate.text.trim(),
        description: _description.text.trim(),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Handle(),
          Text('Post a job', style: AppType.display(28, Palette.ink)),
          const SizedBox(height: 12),
          const FieldLabel(label: 'Title'),
          TextField(controller: _title, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'First fix electrics')),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Trade'),
          TextField(controller: _trade, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'Electrician')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FieldLabel(label: 'City'),
                    TextField(controller: _city, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: 'Chelsea')),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FieldLabel(label: 'Rate'),
                    TextField(controller: _rate, style: AppType.text(15, Palette.ink), decoration: const InputDecoration(hintText: '£240 / day')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const FieldLabel(label: 'Description'),
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 5,
            style: AppType.text(15, Palette.ink),
            decoration: const InputDecoration(hintText: 'What is happening on site, and when it starts.'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: AppType.text(13, Palette.rose, weight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          DeskButton(label: _busy ? 'Posting' : 'Put it on the board', busy: _busy, onTap: _post),
        ],
      ),
    );
  }
}

class _WorkerProfileSheet extends StatefulWidget {
  const _WorkerProfileSheet({required this.person});

  final Person person;

  @override
  State<_WorkerProfileSheet> createState() => _WorkerProfileSheetState();
}

class _WorkerProfileSheetState extends State<_WorkerProfileSheet> {
  Map<String, dynamic>? _profile;
  String? _rating;
  String? _company;
  String? _error;
  var _loading = false;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final session = SessionScope.of(context);
    if (session.preview) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await session.api.get('/api/workers/${widget.person.workerId}/profile');
      final profile = asMap(data['profile']);
      final rating = asMap(data['rating']);
      final average = rating['average'];
      final count = asInt(rating['count']);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _company = asString(asMap(data['currentCompany'])['company_name']);
        _rating = average == null || count == 0 ? null : '$average · $count reviews';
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

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final profile = _profile;
    final name = asString(profile?['full_name'], fallback: person.name);
    final trades = asStrings(profile?['trades']);
    final trade = trades.isEmpty ? person.trade : trades.join(', ');
    final city = asString(profile?['city'], fallback: person.place);
    final availability = asString(profile?['availability_status'], fallback: person.availability);
    final years = asInt(profile?['years_experience']);
    final experience = years > 0
        ? '$years years'
        : asString(profile?['experience']);
    final rate = asString(profile?['expected_rate']);
    final certificates = asStrings(profile?['certificates']).join(', ');
    final radius = asString(profile?['working_radius']);
    final bio = asString(profile?['bio']);
    final photo = resolveMedia(asString(profile?['profile_photo'])) ?? person.photo;
    final session = SessionScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Handle(),
          Row(
            children: [
              AvatarMark(name: name, url: photo, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppType.display(26, Palette.ink)),
                    Text('$trade  ·  $city', style: AppType.text(13, Palette.mute)),
                    if (_rating != null) Text(_rating!, style: AppType.text(12, Palette.copper, weight: FontWeight.w600)),
                  ],
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Palette.copper),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: AppType.text(13, Palette.rose, weight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          _fact('Available', availability),
          _fact('Experience', experience),
          _fact('Rate', rate),
          _fact('Tickets', certificates),
          _fact('Radius', radius),
          _fact('With', _company ?? ''),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(bio, style: AppType.text(14, Palette.ink)),
          ],
          if (person.score > 0) ...[
            const SizedBox(height: 8),
            Text('${person.score} match', style: AppType.text(13, Palette.copper, weight: FontWeight.w600)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _ProfileAction(
                icon: Icons.person_add_alt_rounded,
                label: 'Invite',
                filled: true,
                onTap: () async {
                  try {
                    await session.invite(person);
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (error) {
                    session.flash(friendlyError(error));
                  }
                },
              ),
              const SizedBox(width: 8),
              _ProfileAction(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Message',
                onTap: () async {
                  try {
                    final id = await session.startMessage(person);
                    if (!context.mounted || id == null) return;
                    Navigator.of(context).pop();
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ThreadScreen(threadId: id)));
                  } catch (error) {
                    session.flash(friendlyError(error));
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 92, child: Text(label, style: AppType.text(13, Palette.mute))),
          Expanded(child: Text(value, style: AppType.text(14, Palette.ink, weight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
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
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? Palette.night : Palette.paper,
            borderRadius: BorderRadius.circular(14),
            border: filled ? null : Border.all(color: Palette.line),
          ),
          child: Icon(icon, size: 20, color: filled ? Colors.white : Palette.ink),
        ),
      ),
    );
  }
}
