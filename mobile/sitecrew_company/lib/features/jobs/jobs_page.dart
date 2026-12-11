import 'package:flutter/material.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/ui.dart';
import '../sheets.dart';

class JobsPage extends StatefulWidget {
  const JobsPage({super.key});

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  var _open = true;

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final desk = session.desk!;
    final jobs = desk.jobs.where((job) => job.isOpen == _open).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        PageHeading(
          kicker: 'The board',
          title: 'Jobs',
          detail: '${desk.openJobs} open  ·  ${desk.closedJobs} closed',
          action: Pressable(
            onTap: () => showPostJobSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Palette.night, borderRadius: BorderRadius.circular(12)),
              child: Text('Post', style: AppType.text(13, Colors.white, weight: FontWeight.w600)),
            ),
          ),
        ),
        ScrubSegment(
          labels: const ['Open', 'Closed'],
          index: _open ? 0 : 1,
          onChanged: (value) => setState(() => _open = value == 0),
        ),
        const SizedBox(height: 14),
        if (jobs.isEmpty)
          EmptyNote(
            title: _open ? 'Nothing open' : 'Nothing closed',
            body: _open ? 'Post a job and it will sit here until the crew is full.' : 'Closed jobs rest here after the work is done.',
          )
        else
          for (final job in jobs) ...[
            _JobCard(jobId: job.id),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    final job = SessionScope.of(context).desk!.jobs.firstWhere((item) => item.id == jobId);
    return SoftCard(
      onTap: () => showJobSheet(context, job),
      padding: const EdgeInsets.fromLTRB(0, 0, 14, 0),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: job.isOpen ? Palette.copper : Palette.paperDeep,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title, style: AppType.text(16, Palette.ink, weight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text('${job.trade}  ·  ${job.city}', style: AppType.text(13, Palette.mute)),
                    const SizedBox(height: 8),
                    Text(
                      '${job.applicants} applied  ·  ${job.workers} needed',
                      style: AppType.text(12, Palette.faint, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            Text(job.rate, style: AppType.text(12, Palette.ink, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
