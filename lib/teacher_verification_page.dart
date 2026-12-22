import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'verification_service.dart';

class TeacherVerificationPage extends StatefulWidget {
  final TeacherVerification? existing;

  const TeacherVerificationPage({super.key, this.existing});

  @override
  State<TeacherVerificationPage> createState() => _TeacherVerificationPageState();
}

class _TeacherVerificationPageState extends State<TeacherVerificationPage> {
  static const _experienceOptions = [
    'Less than 1 year',
    '1 to 3 years',
    '3 to 5 years',
    'More than 5 years',
  ];

  final _formKey = GlobalKey<FormState>();
  final _service = VerificationService();
  final _subjectController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _proofController = TextEditingController();
  String? _experience;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _subjectController.text = existing.subject ?? '';
      _qualificationController.text = existing.qualification ?? '';
      _proofController.text = existing.proofLink ?? '';
      if (_experienceOptions.contains(existing.experience)) {
        _experience = existing.experience;
      }
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _qualificationController.dispose();
    _proofController.dispose();
    super.dispose();
  }

  String? _required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  String? _validateLink(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please add a link that shows who you are';
    }
    final isLink = RegExp(r'^https?://[^\s]+\.[^\s]+$').hasMatch(value.trim());
    if (!isLink) return 'Enter a valid link starting with http:// or https://';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _service.submit(
        subject: _subjectController.text.trim(),
        experience: _experience!,
        qualification: _qualificationController.text.trim(),
        proofLink: _proofController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isResubmit = widget.existing?.hasSubmitted == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher verification')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tell us a little about your teaching background. '
                'An administrator will review your answers, and you can start '
                'publishing courses once you are approved.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Subject you teach',
                  hintText: 'e.g. Data Structures, English, Physics',
                ),
                validator: (v) => _required(v, 'Please enter the subject you teach'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _experience,
                decoration: const InputDecoration(labelText: 'Teaching experience'),
                items: _experienceOptions
                    .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                    .toList(),
                onChanged: (v) => setState(() => _experience = v),
                validator: (v) => v == null ? 'Please select your experience' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _qualificationController,
                decoration: const InputDecoration(
                  labelText: 'Highest qualification',
                  hintText: 'e.g. BSc in CSE, Leading University',
                ),
                validator: (v) => _required(v, 'Please enter your qualification'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _proofController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Proof link',
                  hintText: 'LinkedIn, Facebook page, university or YouTube link',
                  helperText: 'A public page that shows your name and teaching work',
                ),
                validator: _validateLink,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(isResubmit ? 'Resubmit for review' : 'Submit for review'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}