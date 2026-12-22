import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';
import 'date_utils.dart';
import 'models/assignment.dart';
import 'models/submission_entry.dart';
import 'submission_service.dart';
import 'widgets/status_chip.dart';

/// Teacher view: who has submitted this assignment, and what they sent.
class AssignmentSubmissionsPage extends StatefulWidget {
  final Assignment assignment;
  const AssignmentSubmissionsPage({super.key, required this.assignment});

  @override
  State<AssignmentSubmissionsPage> createState() => _AssignmentSubmissionsPageState();
}

class _AssignmentSubmissionsPageState extends State<AssignmentSubmissionsPage> {
  final _service = SubmissionService();

  List<SubmissionEntry> _entries = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final entries = await _service.fetchForAssignment(widget.assignment.id);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _isLoading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load submissions. Check your internet connection.';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openFile(String path) async {
    try {
      final url = await _service.signedUrl(path);
      final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened && mounted) _showMessage('Could not open the file.');
    } catch (_) {
      _showMessage('Could not open the file.');
    }
  }

  Widget _header() {
    final assignment = widget.assignment;
    final submittedCount = _entries.where((e) => e.hasSubmitted).length;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              assignment.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              assignment.isOverdue
                  ? 'Closed ${formatDateTime(assignment.dueAt)}'
                  : 'Due ${formatDateTime(assignment.dueAt)}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: assignment.isOverdue ? Colors.red : AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              assignment.description,
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const Divider(height: 28),
            Text(
              '$submittedCount of ${_entries.length} students submitted',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entryCard(SubmissionEntry entry) {
    final text = (entry.textAnswer ?? '').trim();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.studentName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                StatusChip(
                  label: entry.hasSubmitted
                      ? 'Submitted'
                      : (widget.assignment.isOverdue ? 'Missed' : 'Not yet'),
                  color: entry.hasSubmitted
                      ? Colors.green.shade700
                      : (widget.assignment.isOverdue ? Colors.red : Colors.orange.shade800),
                ),
              ],
            ),
            if (entry.hasSubmitted) ...[
              const SizedBox(height: 4),
              Text(
                'Submitted ${formatDateTime(entry.submittedAt!)}',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              if (text.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SelectableText(text, style: const TextStyle(height: 1.4)),
                ),
              ],
              if (entry.filePath != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _openFile(entry.filePath!),
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    entry.fileName ?? 'Open file',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submissions')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _load();
                          },
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          _header(),
                          if (_entries.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No students are enrolled in this course yet.',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            )
                          else
                            ..._entries.map(_entryCard),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}