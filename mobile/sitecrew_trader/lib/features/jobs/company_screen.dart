import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/apply_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/fullscreen_gallery.dart';
import '../messages/thread_screen.dart';

class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key, required this.companyId});

  final int companyId;

  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends State<CompanyScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  var _following = false;
  Object? _error;
  CompanySummary? _company;
  List<Job> _jobs = const [];
  List<Map<String, dynamic>> _reviews = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = _company == null;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _session.api.get('/api/companies/${widget.companyId}'),
        _session.api.get('/api/follows/me'),
      ]);
      final profile = asMap(results[0]['profile']);
      final rating = asMap(results[0]['rating']);
      final following = asMapList(results[1]['following']);
      if (!mounted) return;
      setState(() {
        _company = CompanySummary.fromJson({
          ...profile,
          'average_rating': rating['average'],
          'review_count': rating['count'],
        });
        _jobs = asMapList(results[0]['jobs']).map(Job.fromJson).map((job) {
          return Job(
            id: job.id,
            title: job.title,
            trade: job.trade,
            description: job.description,
            city: job.city,
            postcode: job.postcode,
            rate: job.rate,
            duration: job.duration,
            experience: job.experience,
            certificates: job.certificates,
            startDate: job.startDate,
            workersRequired: job.workersRequired,
            status: job.status,
            companyId: widget.companyId,
            companyName: profile['company_name']?.toString(),
            logo: profile['logo']?.toString(),
          );
        }).toList();
        _reviews = asMapList(results[0]['reviews']);
        _following = following.any((row) => asInt(row['following_id']) == widget.companyId);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFollow() async {
    try {
      if (_following) {
        await _session.api.delete('/api/follows/${widget.companyId}');
      } else {
        await _session.api.post('/api/follows/${widget.companyId}');
      }
      if (mounted) setState(() => _following = !_following);
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _message() async {
    final workerId = _session.userId;
    if (workerId == null) return;
    try {
      final data = await _session.api.post('/api/conversations', body: {
        'workerId': workerId,
        'companyId': widget.companyId,
      });
      if (!mounted) return;
      final rawConversation = data['conversation'];
      if (rawConversation is! Map) {
        throw Exception('Could not open the conversation.');
      }
      final conversation = Conversation.fromJson(Map<String, dynamic>.from(rawConversation));
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ThreadScreen(
            conversationId: conversation.id,
            title: _company?.name ?? 'Company',
          ),
        ),
      );
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _review() async {
    final result = await showDialog<_ReviewDraft>(
      context: context,
      builder: (_) => const _ReviewDialog(),
    );
    if (result == null || !mounted) return;
    try {
      await _session.api.post('/api/companies/${widget.companyId}/reviews', body: {
        'rating': result.rating,
        if (result.feedback.isNotEmpty) 'feedback': result.feedback,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review sent.')));
      }
      await _load();
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = _company;
    return Scaffold(
      appBar: AppBar(title: Text(company?.name ?? 'Company')),
      body: _loading
          ? const LoadingView()
          : _error != null || company == null
              ? ErrorView(message: '${_error ?? 'Company not found.'}', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final logo = company.logo;
                            if (logo != null && logo.isNotEmpty) openFullscreenImages(context, [logo]);
                          },
                          child: CrewAvatar(name: company.name, url: company.logo, radius: 32, verified: company.verified),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(company.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                              if ((company.city ?? '').isNotEmpty) Text(company.city!),
                              if (company.rating != null)
                                Text('${company.rating} ★ · ${company.reviewCount} reviews', style: const TextStyle(color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _toggleFollow,
                            child: Text(_following ? 'Following' : 'Follow'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(onPressed: _message, child: const Text('Message'))),
                      ],
                    ),
                    if ((company.description ?? '').isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(company.description!),
                    ],
                    const SizedBox(height: 20),
                    const Text('Open jobs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    if (_jobs.isEmpty) const Text('No open jobs right now.'),
                    for (final job in _jobs)
                      Card(
                        child: ListTile(
                          title: Text(job.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text([job.trade, job.place, job.rate].where((part) => part != null && part.isNotEmpty).join(' · ')),
                          trailing: TextButton(
                            onPressed: () => submitApplication(context, jobId: job.id, jobTitle: job.title),
                            child: const Text('Apply'),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Text('Reviews', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                        TextButton(onPressed: _review, child: const Text('Write review')),
                      ],
                    ),
                    if (_reviews.isEmpty) const Text('No reviews yet.'),
                    for (final review in _reviews)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${review['full_name'] ?? 'Worker'} · ${review['rating'] ?? ''}★'),
                        subtitle: Text('${review['feedback'] ?? ''}'),
                      ),
                  ],
                ),
    );
  }
}

class _ReviewDraft {
  const _ReviewDraft(this.rating, this.feedback);
  final int rating;
  final String feedback;
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog();

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  var _rating = 5;
  final _feedback = TextEditingController();

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Review company'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: () => setState(() => _rating = star),
                  icon: Icon(star <= _rating ? Icons.star : Icons.star_border, color: AppColors.orange),
                ),
            ],
          ),
          TextField(
            controller: _feedback,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Feedback (optional)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ReviewDraft(_rating, _feedback.text.trim())),
          child: const Text('Send'),
        ),
      ],
    );
  }
}
