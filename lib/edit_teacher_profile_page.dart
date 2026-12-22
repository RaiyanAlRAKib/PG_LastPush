import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'profile_service.dart';
import 'validators.dart';
import 'widgets/loading_button.dart';

/// Lets a teacher update their photo, name, title, workplace and bio any time
/// after registration — not just at signup.
class EditTeacherProfilePage extends StatefulWidget {
  const EditTeacherProfilePage({super.key});

  @override
  State<EditTeacherProfilePage> createState() => _EditTeacherProfilePageState();
}

class _EditTeacherProfilePageState extends State<EditTeacherProfilePage> {
  static const _maxPhotoBytes = 3 * 1024 * 1024; // 3 MB

  final _formKey = GlobalKey<FormState>();
  final _profileService = ProfileService();
  final _nameController = TextEditingController();
  final _titleController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _bioController = TextEditingController();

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
    _titleController.dispose();
    _workplaceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await _profileService.fetchMyProfile();
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.fullName;
        _titleController.text = profile.title ?? '';
        _workplaceController.text = profile.workplace ?? '';
        _bioController.text = profile.bio ?? '';
        _avatarUrl = profile.avatarUrl;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load your profile. Check your internet connection.';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return; // the teacher closed the picker

      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        _showMessage('Please choose a photo smaller than 3 MB.');
        return;
      }

      setState(() => _isUploadingPhoto = true);
      final url = await _profileService.uploadMyAvatar(bytes);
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
      await _profileService.removeMyAvatar();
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
      await _profileService.updateMyTeacherProfile(
        fullName: _nameController.text.trim(),
        title: _titleController.text.trim(),
        workplace: _workplaceController.text.trim(),
        bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
      );
      if (!mounted) return;
      _showMessage('Profile updated.');
      Navigator.pop(context);
    } catch (e) {
      _showMessage('Could not save your profile. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
              child: Text(hasPhoto ? 'Change photo' : 'Add a photo'),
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
      appBar: AppBar(title: const Text('Edit Profile')),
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
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _photoSection(),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: Validators.name,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _titleController,
                              decoration: const InputDecoration(
                                labelText: 'Title / Designation',
                                hintText: 'e.g. Lecturer, Software Engineer',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (v) => Validators.requiredField(v, 'title'),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _workplaceController,
                              decoration: const InputDecoration(
                                labelText: 'Workplace / Institution',
                                hintText: 'e.g. University of Dhaka',
                                prefixIcon: Icon(Icons.apartment_outlined),
                              ),
                              validator: (v) => Validators.requiredField(v, 'workplace'),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _bioController,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                labelText: 'Short bio (optional)',
                                alignLabelWithHint: true,
                              ),
                            ),
                            const SizedBox(height: 24),
                            LoadingButton(
                              label: 'Save Changes',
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