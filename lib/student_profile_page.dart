import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'models/my_profile.dart';
import 'profile_service.dart';
import 'widgets/loading_button.dart';

/// The student's own details. Photo, name and phone can be changed; the
/// email is the login, so it is shown but not editable here.
class StudentProfilePage extends StatefulWidget {
  const StudentProfilePage({super.key});

  @override
  State<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<StudentProfilePage> {
  static const _maxPhotoBytes = 3 * 1024 * 1024; // 3 MB

  final _service = ProfileService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  static final _phonePattern = RegExp(r'^(\+?88)?01[3-9][0-9]{8}$');

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _avatarUrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final MyProfile me = await _service.fetchMyBasicProfile();
      if (!mounted) return;
      setState(() {
        _nameController.text = me.fullName;
        _phoneController.text = me.phone ?? '';
        _emailController.text = me.email;
        _avatarUrl = me.avatarUrl;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load your profile. Check your internet connection.';
      });
    }
  }

  String _cleanPhone(String value) => value.replaceAll(RegExp(r'[\s-]'), '');

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return; // closed the picker

      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        _showMessage('Please choose a photo smaller than 3 MB.');
        return;
      }

      setState(() => _isUploadingPhoto = true);
      final url = await _service.uploadMyAvatar(bytes);
      if (!mounted) return;
      setState(() => _avatarUrl = url);
      _showMessage('Photo updated.');
    } on FormatException catch (e) {
      _showMessage(e.message);
    } on StorageException catch (e) {
      _showMessage('Could not upload the photo: ${e.message}');
    } catch (_) {
      _showMessage('Could not upload the photo. Try again.');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _isUploadingPhoto = true);
    try {
      await _service.removeMyAvatar();
      if (!mounted) return;
      setState(() => _avatarUrl = null);
      _showMessage('Photo removed.');
    } catch (_) {
      _showMessage('Could not remove the photo. Try again.');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final phone = _cleanPhone(_phoneController.text);
      await _service.updateMyBasicProfile(
        fullName: _nameController.text.trim(),
        phone: phone.isEmpty ? null : phone,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile saved.')));
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Could not save your profile. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _photoSection() {
    final hasPhoto = _avatarUrl != null && _avatarUrl!.isNotEmpty;
    final name = _nameController.text.trim();
    final letter = name.isEmpty ? '?' : name[0].toUpperCase();

    return Column(
      children: [
        SizedBox(
          width: 108,
          height: 108,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                backgroundImage: hasPhoto ? NetworkImage(_avatarUrl!) : null,
                onBackgroundImageError: hasPhoto ? (_, __) {} : null,
                child: hasPhoto
                    ? null
                    : Text(
                        letter,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
              ),
              if (_isUploadingPhoto)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black38,
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: AppColors.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _isUploadingPhoto ? null : _pickPhoto,
                    child: const Padding(
                      padding: EdgeInsets.all(9),
                      child: Icon(Icons.camera_alt_outlined, size: 18, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: _isUploadingPhoto ? null : _pickPhoto,
              child: Text(hasPhoto ? 'Change photo' : 'Add a photo (optional)'),
            ),
            if (hasPhoto)
              TextButton(
                onPressed: _isUploadingPhoto ? null : _removePhoto,
                child: const Text('Remove', style: TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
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
                        TextButton(onPressed: _load, child: const Text('Try again')),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _photoSection(),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(labelText: 'Full name'),
                              validator: (value) {
                                if (value == null || value.trim().length < 2) {
                                  return 'Please enter your name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone number (optional)',
                                hintText: '01XXXXXXXXX',
                              ),
                              validator: (value) {
                                final phone = _cleanPhone(value ?? '');
                                if (phone.isEmpty) return null;
                                if (!_phonePattern.hasMatch(phone)) {
                                  return 'Enter a valid Bangladeshi mobile number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              readOnly: true,
                              enabled: false,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                helperText: 'Your email is your login and cannot be changed here.',
                              ),
                            ),
                            const SizedBox(height: 28),
                            LoadingButton(
                              label: 'Save changes',
                              isLoading: _isSaving,
                              onPressed: _save,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}