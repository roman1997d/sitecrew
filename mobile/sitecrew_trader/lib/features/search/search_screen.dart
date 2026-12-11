import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../jobs/company_screen.dart';
import '../profile/worker_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  var _loading = false;
  var _searched = false;
  List<CompanySummary> _companies = const [];
  List<DirectoryWorker> _workers = const [];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 2) {
      showError(context, Exception('Type at least 2 characters.'));
      return;
    }
    setState(() {
      _loading = true;
      _searched = true;
    });
    try {
      final session = SessionScope.of(context);
      final results = await Future.wait([
        session.api.get('/api/companies', query: {'companyName': query, 'limit': '10'}),
        session.api.get('/api/workers/directory/search', query: {'q': query}),
      ]);
      if (!mounted) return;
      setState(() {
        _companies = asMapList(results[0]['companies']).map(CompanySummary.fromJson).toList();
        _workers = asMapList(results[1]['workers']).map(DirectoryWorker.fromJson).toList();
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
      appBar: AppBar(title: const Text('Search')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(hintText: 'Companies or tradespeople'),
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _loading ? null : _search, child: Text(_loading ? 'Searching…' : 'Search')),
          const SizedBox(height: 16),
          if (_searched && !_loading && _companies.isEmpty && _workers.isEmpty)
            const EmptyView(icon: Icons.search_off, message: 'Nothing matched that search.'),
          if (_companies.isNotEmpty) const Text('Companies', style: TextStyle(fontWeight: FontWeight.w800)),
          for (final company in _companies)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CrewAvatar(name: company.name, url: company.logo, verified: company.verified),
              title: Text(company.name),
              subtitle: Text(company.city ?? ''),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CompanyScreen(companyId: company.id)),
              ),
            ),
          if (_workers.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Tradespeople', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
          for (final worker in _workers)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CrewAvatar(name: worker.name, url: worker.photo, verified: worker.verified),
              title: Text(worker.name),
              subtitle: Text([
                if (worker.trades.isNotEmpty) worker.trades.join(', '),
                if ((worker.city ?? '').isNotEmpty) worker.city,
              ].whereType<String>().join(' · ')),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => WorkerScreen(workerId: worker.id)),
              ),
            ),
        ],
      ),
    );
  }
}
