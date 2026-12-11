import 'package:flutter/material.dart';

import '../core/session.dart';
import 'common.dart';

Future<bool> submitApplication(
  BuildContext context, {
  required int jobId,
  String? jobTitle,
}) async {
  final note = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _ApplySheet(jobTitle: jobTitle),
    ),
  );
  if (note == null || !context.mounted) return false;

  final session = SessionScope.of(context);
  try {
    await session.api.post('/api/jobs/$jobId/apply', body: {
      if (note.trim().isNotEmpty) 'coverNote': note.trim(),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application sent.')),
      );
    }
    return true;
  } catch (error) {
    if (context.mounted) showError(context, error);
    return false;
  }
}

class _ApplySheet extends StatefulWidget {
  const _ApplySheet({this.jobTitle});

  final String? jobTitle;

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.jobTitle == null ? 'Apply' : 'Apply to ${widget.jobTitle}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('Add a short cover note if you want the company to know why you fit.'),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Cover note (optional)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context, _note.text),
            child: const Text('Send application'),
          ),
        ],
      ),
    );
  }
}
