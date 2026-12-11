import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _city = TextEditingController();
  final _trade = TextEditingController();
  Timer? _debounce;
  List<TradeSuggestion> _suggestions = const [];
  String? _selectedTrade;
  var _busy = false;
  var _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _city.dispose();
    _trade.dispose();
    super.dispose();
  }

  void _onTradeChanged(String value) {
    _selectedTrade = null;
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _searchTrades(value.trim()));
  }

  Future<void> _searchTrades(String query) async {
    setState(() => _searching = true);
    try {
      final data = await SessionScope.of(context).api.get(
        '/api/jobs/trades/search',
        query: {'q': query},
      );
      if (!mounted) return;
      setState(() {
        _suggestions = asMapList(data['trades']).map(TradeSuggestion.fromJson).toList();
      });
    } catch (_) {
      if (mounted) setState(() => _suggestions = const []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_selectedTrade == null) {
      showError(context, Exception('Select your trade from the suggestions.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await SessionScope.of(context).register(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
        trade: _selectedTrade!,
        city: _city.text,
      );
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Full name'),
                        validator: (value) => (value ?? '').trim().length < 2 ? 'Enter your name.' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (value) => (value ?? '').contains('@') ? null : 'Enter a valid email.',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Password'),
                        validator: (value) => (value ?? '').length < 8 ? 'Use at least 8 characters.' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _city,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _trade,
                        decoration: InputDecoration(
                          labelText: 'Trade',
                          hintText: 'Start typing, e.g. elect',
                          suffixIcon: _searching
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                                )
                              : null,
                        ),
                        onChanged: _onTradeChanged,
                        validator: (_) => _selectedTrade == null ? 'Pick a trade from the list.' : null,
                      ),
                      if (_suggestions.isNotEmpty)
                        ..._suggestions.map((trade) => ListTile(
                              dense: true,
                              title: Text(trade.name),
                              subtitle: trade.category == null ? null : Text(trade.category!),
                              onTap: () {
                                _trade.text = trade.name;
                                setState(() {
                                  _selectedTrade = trade.name;
                                  _suggestions = const [];
                                });
                              },
                            )),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(_busy ? 'Creating account…' : 'Create account'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
