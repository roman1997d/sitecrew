import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'find_work_screen.dart';
import 'job_detail_screen.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  late Session _session;
  var _started = false;
  var _loading = true;
  var _showApplications = false;
  Object? _error;
  final _trade = TextEditingController();
  final _city = TextEditingController();
  List<Job> _jobs = const [];
  List<JobApplication> _applications = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
    if (!_started) {
      _started = true;
      final interests = _session.profile?.tradeInterests ?? const <String>[];
      if (interests.isNotEmpty) _trade.text = interests.first;
      _load();
    }
  }

  @override
  void dispose() {
    _trade.dispose();
    _city.dispose();
    super.dispose();
  }

  Map<int, JobApplication> get _byJob {
    return {for (final application in _applications) application.jobId: application};
  }

  Future<void> _load() async {
    setState(() {
      _loading = _jobs.isEmpty && _applications.isEmpty;
      _error = null;
    });
    try {
      final trade = _trade.text.trim();
      final city = _city.text.trim();
      final results = await Future.wait([
        _session.api.get('/api/jobs', query: {
          if (trade.isNotEmpty) 'trade': trade,
          if (city.isNotEmpty) 'city': city,
          'status': 'open',
        }),
        _session.api.get('/api/applications/me'),
      ]);
      if (!mounted) return;
      setState(() {
        _jobs = asMapList(results[0]['jobs']).map(Job.fromJson).toList();
        _applications = asMapList(results[1]['applications']).map(JobApplication.fromJson).toList();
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

  Future<void> _openJob(Job job) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JobDetailScreen(job: job, application: _byJob[job.id]),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _withdraw(JobApplication application) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(application.status == 'accepted' ? 'Leave this job?' : 'Withdraw application?'),
        content: Text(application.title ?? 'This updates your application.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _session.api.patch('/api/applications/${application.id}/status', body: {'status': 'withdrawn'});
      await _load();
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const FindWorkScreen()));
              if (mounted) _load();
            },
            icon: const Icon(Icons.travel_explore),
            tooltip: 'Find work',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Open jobs')),
                ButtonSegment(value: true, label: Text('My applications')),
              ],
              selected: {_showApplications},
              onSelectionChanged: (value) => setState(() => _showApplications = value.first),
            ),
          ),
          if (!_showApplications)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _trade,
                      decoration: const InputDecoration(labelText: 'Trade', isDense: true),
                      onSubmitted: (_) => _load(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _city,
                      decoration: const InputDecoration(labelText: 'City', isDense: true),
                      onSubmitted: (_) => _load(),
                    ),
                  ),
                  IconButton(onPressed: _load, icon: const Icon(Icons.search)),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: '$_error', onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _showApplications ? _applicationsList() : _jobsList(),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _jobsList() {
    if (_jobs.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          EmptyView(icon: Icons.work_outline, message: 'No open jobs match this search.'),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _jobs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final job = _jobs[index];
        final application = _byJob[job.id];
        return Card(
          child: ListTile(
            onTap: () => _openJob(job),
            title: Text(job.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text([
              if ((job.companyName ?? '').isNotEmpty) job.companyName,
              if (job.trade.isNotEmpty) job.trade,
              if (job.place.isNotEmpty) job.place,
              if ((job.rate ?? '').isNotEmpty) job.rate,
            ].whereType<String>().join(' · ')),
            trailing: application == null
                ? const Icon(Icons.chevron_right)
                : StatusPill(label: applicationLabel(application.status), color: applicationColor(application.status)),
          ),
        );
      },
    );
  }

  Widget _applicationsList() {
    if (_applications.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          EmptyView(icon: Icons.assignment_outlined, message: 'You have not applied to a job yet.'),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _applications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final application = _applications[index];
        final canWithdraw = application.status == 'pending' || application.status == 'accepted';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(application.title ?? 'Job', style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    StatusPill(label: applicationLabel(application.status), color: applicationColor(application.status)),
                  ],
                ),
                const SizedBox(height: 6),
                Text([
                  application.companyName,
                  application.trade,
                  application.city,
                  application.rate,
                ].whereType<String>().where((part) => part.isNotEmpty).join(' · ')),
                if (canWithdraw)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _withdraw(application),
                      child: Text(application.status == 'accepted' ? 'Leave job' : 'Withdraw'),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
