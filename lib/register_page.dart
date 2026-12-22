import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'validators.dart';
import 'verify_email_page.dart';
import 'widgets/auth_layout.dart';
import 'widgets/loading_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _titleController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _bioController = TextEditingController();
  final _authService = AuthService();
  String _role = 'student';
  bool _isLoading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _titleController.dispose();
    _workplaceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final email = _emailController.text.trim();
      final response = await _authService.register(
        fullName: _nameController.text.trim(),
        email: email,
        password: _passwordController.text,
        role: _role,
        title: _role == 'teacher' ? _titleController.text.trim() : null,
        workplace: _role == 'teacher' ? _workplaceController.text.trim() : null,
        bio: _role == 'teacher' && _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
      );
      if (!mounted) return;
      if (response.user?.identities?.isEmpty ?? false) {
        _showMessage('This email is already registered. Please log in.');
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => VerifyEmailPage(email: email)),
      );
    } on AuthException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Something went wrong. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = _role == 'teacher';
    return AuthLayout(
      title: 'Create your account',
      subtitle: 'Join as a student or a teacher',
      showBack: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _RoleCard(
                    label: 'Student',
                    description: 'Learn from courses',
                    icon: Icons.school_outlined,
                    isSelected: _role == 'student',
                    onTap: () => setState(() => _role = 'student'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RoleCard(
                    label: 'Teacher',
                    description: 'Create and sell courses',
                    icon: Icons.person_outline,
                    isSelected: _role == 'teacher',
                    onTap: () => setState(() => _role = 'teacher'),
                  ),
                ),
              ],
            ),
            if (isTeacher)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.textMuted),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Teacher accounts are reviewed before you can publish courses.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: Validators.name,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: _hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'At least 8 characters, with letters and numbers',
                suffixIcon: IconButton(
                  icon: Icon(
                    _hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: Validators.password,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmController,
              obscureText: _hidePassword,
              decoration: const InputDecoration(labelText: 'Confirm password'),
              validator: (value) =>
                  Validators.confirmPassword(value, _passwordController.text),
            ),
            if (isTeacher) ...[
              const SizedBox(height: 26),
              const Text(
                'Tell students who you are',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title / Designation',
                  hintText: 'e.g. Lecturer, Software Engineer',
                ),
                validator: (v) => Validators.requiredField(v, 'title'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _workplaceController,
                decoration: const InputDecoration(
                  labelText: 'Workplace / Institution',
                  hintText: 'e.g. University of Dhaka',
                ),
                validator: (v) => Validators.requiredField(v, 'workplace'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _bioController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Short bio (optional)',
                  hintText: 'A couple of lines about your background',
                  alignLabelWithHint: true,
                ),
              ),
            ],
            const SizedBox(height: 26),
            LoadingButton(
              label: 'Create account',
              isLoading: _isLoading,
              onPressed: _register,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Already have an account?',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Log in'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : AppColors.textMuted),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: isSelected ? AppColors.primary : AppColors.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}