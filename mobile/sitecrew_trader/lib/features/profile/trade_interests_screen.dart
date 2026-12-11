import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class TradeInterestsScreen extends StatefulWidget {
  const TradeInterestsScreen({super.key});

  @override
  State<TradeInterestsScreen> createState() => _TradeInterestsScreenState();
}

class _TradeInterestsScreenState extends State<TradeInterestsScreen> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<String> _selected = const [];
  List<TradeSuggestion> _suggestions = const [];
  var _busy = false;
  var _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _selected = List<String>.from(SessionScope.of(context).profile?.tradeInterests ?? const []);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search(String value) {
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

  Future<void> _save() async {
    if (_selected.isEmpty) {
      showError(context, Exception('Keep at least one trade interest.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await SessionScope.of(context).updateProfile({'tradeInterests': _selected});
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trade interests')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('These trades decide which jobs and rate insights you see.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final trade in _selected)
                InputChip(
                  label: Text(trade),
                  onDeleted: () => setState(() => _selected.remove(trade)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _query,
            decoration: const InputDecoration(labelText: 'Add a trade'),
            onChanged: _search,
          ),
          for (final trade in _suggestions)
            ListTile(
              title: Text(trade.name),
              subtitle: trade.category == null ? null : Text(trade.category!),
              trailing: Icon(_selected.contains(trade.name) ? Icons.check : Icons.add, color: AppColors.blue),
              onTap: () {
                if (!_selected.contains(trade.name)) {
                  setState(() => _selected.add(trade.name));
                }
                _query.clear();
                setState(() => _suggestions = const []);
              },
            ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save interests')),
        ],
      ),
    );
  }
}
