import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/apply_sheet.dart';
import '../../widgets/common.dart';
import 'company_screen.dart';

class FindWorkScreen extends StatefulWidget {
  const FindWorkScreen({super.key});

  @override
  State<FindWorkScreen> createState() => _FindWorkScreenState();
}

class _FindWorkScreenState extends State<FindWorkScreen> {
  final _trade = TextEditingController();
  final _location = TextEditingController();
  final _company = TextEditingController();
  Timer? _debounce;
  var _vacanciesOnly = true;
  var _loading = false;
  var _searched = false;
  List<TradeSuggestion> _suggestions = const [];
  List<CompanySummary> _companies = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _trade.dispose();
    _location.dispose();
    _company.dispose();
    super.dispose();
  }

  void _onTradeChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final data = await SessionScope.of(context).api.get('/api/jobs/trades/search', query: {'q': value.trim()});
        if (!mounted) return;
        setState(() => _suggestions = asMapList(data['trades']).map(TradeSuggestion.fromJson).toList());
      } catch (_) {}
    });
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _searched = true;
      _suggestions = const [];
    });
    try {
      final profile = SessionScope.of(context).profile;
      final trade = _trade.text.trim();
      final data = await SessionScope.of(context).api.get('/api/companies', query: {
        if (_company.text.trim().isNotEmpty) 'companyName': _company.text.trim(),
        if (_location.text.trim().isNotEmpty) 'location': _location.text.trim(),
        if (trade.isNotEmpty) 'trade': trade,
        if (trade.isEmpty && (profile?.tradeInterests.isNotEmpty ?? false))
          'tradeInterests': profile!.tradeInterests.join(','),
        'vacancies': _vacanciesOnly ? 'open' : 'all',
        'limit': '20',
      });
      if (!mounted) return;
      setState(() {
        _companies = asMapList(data['companies']).map(CompanySummary.fromJson).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find work')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _trade,
            decoration: const InputDecoration(labelText: 'Trade'),
            onChanged: _onTradeChanged,
          ),
          for (final trade in _suggestions)
            ListTile(
              dense: true,
              title: Text(trade.name),
              onTap: () {
                _trade.text = trade.name;
                setState(() => _suggestions = const []);
              },
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _location,
            decoration: const InputDecoration(labelText: 'City or postcode'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _company,
            decoration: const InputDecoration(labelText: 'Company name'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Vacancies only'),
            value: _vacanciesOnly,
            onChanged: (value) => setState(() => _vacanciesOnly = value),
          ),
          FilledButton(onPressed: _loading ? null : _search, child: Text(_loading ? 'Searching…' : 'Search')),
          const SizedBox(height: 16),
          if (_searched && !_loading && _companies.isEmpty)
            const EmptyView(icon: Icons.business_outlined, message: 'No companies match those filters.'),
          for (final company in _companies) ...[
            _CompanyResult(company: company),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _CompanyResult extends StatelessWidget {
  const _CompanyResult({required this.company});

  final CompanySummary company;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CrewAvatar(name: company.name, url: company.logo, verified: company.verified),
              title: Text(company.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text([
                if ((company.city ?? '').isNotEmpty) company.city,
                if (company.rating != null) '${company.rating} ★',
                '${company.openJobCount} open',
              ].whereType<String>().join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CompanyScreen(companyId: company.id)),
              ),
            ),
            for (final job in company.openJobs.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(job.title),
                subtitle: Text([job.trade, job.place, job.rate].where((part) => part != null && part.isNotEmpty).join(' · ')),
                trailing: TextButton(
                  onPressed: () => submitApplication(context, jobId: job.id, jobTitle: job.title),
                  child: const Text('Apply'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
