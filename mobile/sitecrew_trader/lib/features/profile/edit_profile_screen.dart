import 'package:flutter/material.dart';

import '../../core/session.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.profile});

  final WorkerProfile profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _postcode;
  late final TextEditingController _radius;
  late final TextEditingController _years;
  late final TextEditingController _rate;
  late final TextEditingController _bio;
  late final TextEditingController _trades;
  late final TextEditingController _certificates;
  late final TextEditingController _qualifications;
  late final TextEditingController _englishLevel;
  late bool _permit;
  late bool _native;
  late bool _car;
  late bool _carForWork;
  late String _language;
  var _busy = false;

  static const _languages = {
    'en': 'English',
    'ro': 'Romanian',
    'ru': 'Russian',
    'pl': 'Polish',
    'bg': 'Bulgarian',
    'uk': 'Ukrainian',
  };

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _name = TextEditingController(text: profile.fullName);
    _phone = TextEditingController(text: profile.phone ?? '');
    _city = TextEditingController(text: profile.city ?? '');
    _postcode = TextEditingController(text: profile.postcode ?? '');
    _radius = TextEditingController(text: profile.workingRadius ?? '');
    _years = TextEditingController(text: profile.yearsExperience?.toString() ?? '');
    _rate = TextEditingController(text: profile.expectedRate ?? '');
    _bio = TextEditingController(text: profile.bio ?? '');
    _trades = TextEditingController(text: profile.trades.join(', '));
    _certificates = TextEditingController(text: profile.certificates.join(', '));
    _qualifications = TextEditingController(text: profile.qualifications.join(', '));
    _englishLevel = TextEditingController(text: profile.englishLevel ?? '');
    _permit = profile.hasUkWorkPermit;
    _native = profile.isEnglishNative;
    _car = profile.hasCar;
    _carForWork = profile.canUseCarForWork;
    _language = _languages.containsKey(profile.languagePreference) ? profile.languagePreference! : 'en';
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _city,
      _postcode,
      _radius,
      _years,
      _rate,
      _bio,
      _trades,
      _certificates,
      _qualifications,
      _englishLevel,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> _split(String value) {
    return value.split(',').map((item) => item.trim()).where((item) => item.isNotEmpty).toList();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final trades = _split(_trades.text);
    if (trades.isEmpty) {
      showError(context, Exception('Add at least one trade.'));
      return;
    }
    setState(() => _busy = true);
    final years = int.tryParse(_years.text.trim());
    try {
      await SessionScope.of(context).updateProfile({
        'fullName': _name.text.trim(),
        if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
        if (_city.text.trim().isNotEmpty) 'city': _city.text.trim(),
        if (_postcode.text.trim().isNotEmpty) 'postcode': _postcode.text.trim(),
        if (_radius.text.trim().isNotEmpty) 'workingRadius': _radius.text.trim(),
        'yearsExperience': ?years,
        if (_rate.text.trim().isNotEmpty) 'expectedRate': _rate.text.trim(),
        if (_bio.text.trim().isNotEmpty) 'bio': _bio.text.trim(),
        'trades': trades,
        'certificates': _split(_certificates.text),
        'qualifications': _split(_qualifications.text),
        'hasUkWorkPermit': _permit,
        'isEnglishNative': _native,
        if (_englishLevel.text.trim().isNotEmpty) 'englishLevel': _englishLevel.text.trim(),
        'hasCar': _car,
        'canUseCarForWork': _carForWork,
        'languagePreference': _language,
      });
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
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) => (value ?? '').trim().length < 2 ? 'Enter your name.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone'), keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextFormField(
              controller: _trades,
              decoration: const InputDecoration(labelText: 'Trades', hintText: 'Comma separated'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
            const SizedBox(height: 12),
            TextFormField(controller: _postcode, decoration: const InputDecoration(labelText: 'Postcode')),
            const SizedBox(height: 12),
            TextFormField(controller: _radius, decoration: const InputDecoration(labelText: 'Working radius')),
            const SizedBox(height: 12),
            TextFormField(
              controller: _years,
              decoration: const InputDecoration(labelText: 'Years of experience'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _rate, decoration: const InputDecoration(labelText: 'Expected rate')),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bio,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Bio', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _certificates, decoration: const InputDecoration(labelText: 'Certificates')),
            const SizedBox(height: 12),
            TextFormField(controller: _qualifications, decoration: const InputDecoration(labelText: 'Qualifications')),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('UK work permit'),
              value: _permit,
              onChanged: (value) => setState(() => _permit = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('English is my native language'),
              value: _native,
              onChanged: (value) => setState(() => _native = value),
            ),
            TextFormField(controller: _englishLevel, decoration: const InputDecoration(labelText: 'English level')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('I have a car'),
              value: _car,
              onChanged: (value) => setState(() => _car = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('I can use the car for work'),
              value: _carForWork,
              onChanged: (value) => setState(() => _carForWork = value),
            ),
            DropdownButtonFormField<String>(
              initialValue: _language,
              decoration: const InputDecoration(labelText: 'Website language'),
              items: [
                for (final entry in _languages.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _language = value ?? 'en'),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save profile')),
          ],
        ),
      ),
    );
  }
}
