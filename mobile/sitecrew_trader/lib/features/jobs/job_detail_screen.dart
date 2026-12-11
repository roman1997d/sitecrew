import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/apply_sheet.dart';
import '../../widgets/common.dart';
import '../messages/thread_screen.dart';
import 'company_screen.dart';

class JobDetailScreen extends StatelessWidget {
  const JobDetailScreen({super.key, required this.job, this.application});

  final Job job;
  final JobApplication? application;

  Future<void> _message(BuildContext context) async {
    final session = SessionScope.of(context);
    final companyId = job.companyId;
    final workerId = session.userId;
    if (companyId == null || workerId == null) return;
    try {
      final data = await session.api.post('/api/conversations', body: {
        'workerId': workerId,
        'companyId': companyId,
        'jobId': job.id,
      });
      if (!context.mounted) return;
      final conversation = asConversation(data);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ThreadScreen(
            conversationId: conversation.id,
            title: job.companyName ?? 'Company',
          ),
        ),
      );
    } catch (error) {
      if (context.mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final applied = application != null && application!.status != 'withdrawn';
    return Scaffold(
      appBar: AppBar(title: const Text('Job')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(job.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if ((job.companyName ?? '').isNotEmpty)
            InkWell(
              onTap: job.companyId == null
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CompanyScreen(companyId: job.companyId!)),
                      ),
              child: Text(job.companyName!, style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (job.trade.isNotEmpty) StatusPill(label: job.trade, color: AppColors.blue),
              if (job.place.isNotEmpty) StatusPill(label: job.place, color: AppColors.navyMid),
              if ((job.rate ?? '').isNotEmpty) StatusPill(label: job.rate!, color: AppColors.green),
              if (application != null)
                StatusPill(label: applicationLabel(application!.status), color: applicationColor(application!.status)),
            ],
          ),
          const SizedBox(height: 16),
          if ((job.description ?? '').isNotEmpty) Text(job.description!),
          const SizedBox(height: 16),
          _line('Start', shortDate(job.startDate)),
          _line('Duration', job.duration),
          _line('Experience', job.experience),
          _line('Workers needed', job.workersRequired?.toString()),
          if (job.certificates.isNotEmpty) _line('Certificates', job.certificates.join(', ')),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (job.companyId != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _message(context),
                    child: const Text('Message'),
                  ),
                ),
              if (job.companyId != null) const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: applied
                      ? null
                      : () async {
                          final sent = await submitApplication(context, jobId: job.id, jobTitle: job.title);
                          if (sent && context.mounted) Navigator.pop(context, true);
                        },
                  child: Text(applied ? 'Applied' : 'Apply'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w800)),
          TextSpan(text: value),
        ]),
      ),
    );
  }
}

Conversation asConversation(Map<String, dynamic> data) {
  final raw = data['conversation'];
  if (raw is Map) {
    return Conversation.fromJson(Map<String, dynamic>.from(raw));
  }
  throw Exception('Could not open the conversation.');
}
