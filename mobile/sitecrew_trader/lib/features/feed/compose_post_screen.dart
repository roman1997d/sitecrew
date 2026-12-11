import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';

class ComposePostScreen extends StatefulWidget {
  const ComposePostScreen({super.key});

  @override
  State<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends State<ComposePostScreen> {
  final _title = TextEditingController();
  final _caption = TextEditingController();
  final _location = TextEditingController();
  final _picker = ImagePicker();
  List<XFile> _images = const [];
  List<Map<String, dynamic>> _companies = const [];
  String _type = 'work_completed';
  int? _companyId;
  var _busy = false;

  static const _types = {
    'work_completed': 'Work completed',
    'progress': 'Progress',
    'skills': 'Skills',
    'certification': 'Certification',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCompanies());
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _loadCompanies() async {
    try {
      final data = await SessionScope.of(context).api.get('/api/workers/me/company-permissions');
      if (!mounted) return;
      setState(() {
        _companies = asMapList(data['companies']).where((row) => row['can_post_company_posts'] == true).toList();
      });
    } catch (_) {}
  }

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage(limit: 5, imageQuality: 85);
    if (!mounted) return;
    setState(() => _images = files.take(5).toList());
  }

  Future<void> _publish() async {
    final caption = _caption.text.trim();
    if (caption.length < 2) {
      showError(context, Exception('Write a caption of at least 2 characters.'));
      return;
    }
    setState(() => _busy = true);
    try {
      final session = SessionScope.of(context);
      var mediaUrls = const <String>[];
      if (_images.isNotEmpty) {
        final uploaded = await session.api.upload(
          '/api/feed/posts/upload',
          field: 'media',
          filePaths: _images.map((file) => file.path).toList(),
        );
        mediaUrls = asStringList(uploaded['mediaUrls']);
      }
      final title = _title.text.trim();
      final location = _location.text.trim();
      final data = await session.api.post('/api/feed/posts', body: {
        'postType': _companyId == null ? _type : 'company_update',
        'caption': caption,
        'mediaUrls': mediaUrls,
        'tags': const <String>[],
        if (title.length >= 2) 'title': title,
        if (location.isNotEmpty) 'location': location,
        if (_companyId != null) 'companyId': _companyId,
      });
      if (!mounted) return;
      final moderation = asMap(data['moderation']);
      if (moderation['status'] != null && moderation['status'] != 'visible') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${moderation['message'] ?? 'Your post is waiting for review.'}')),
        );
      }
      Navigator.pop(context, true);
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
        title: const Text('New post'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _publish,
            child: Text(_busy ? 'Posting…' : 'Publish', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Post type'),
            items: [
              for (final entry in _types.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: _companyId == null ? (value) => setState(() => _type = value ?? _type) : null,
          ),
          if (_companies.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _companyId,
              decoration: const InputDecoration(labelText: 'Post as'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('My profile')),
                for (final company in _companies)
                  DropdownMenuItem<int?>(
                    value: asInt(company['company_id']),
                    child: Text('${company['company_name']}'),
                  ),
              ],
              onChanged: (value) => setState(() => _companyId = value),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Title (optional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _caption,
            minLines: 4,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Caption', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _location,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Location (optional)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickImages,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(_images.isEmpty ? 'Add up to 5 photos' : '${_images.length} photo(s) selected'),
          ),
          if (_images.isNotEmpty)
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final image in _images)
                    Padding(
                      padding: const EdgeInsets.only(right: 8, top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(File(image.path), width: 88, height: 88, fit: BoxFit.cover),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _publish,
            child: Text(_busy ? 'Publishing…' : 'Publish post'),
          ),
        ],
      ),
    );
  }
}
