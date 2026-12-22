import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'course_service.dart';
import 'edit_teacher_profile_page.dart';
import 'login_page.dart';
import 'models/course.dart';
import 'models/my_profile.dart';
import 'create_course_page.dart';
import 'course_detail_page.dart';
import 'payout_service.dart';
import 'payout_settings_page.dart';
import 'profile_service.dart';
import 'teacher_verification_page.dart';
import 'verification_service.dart';
import 'widgets/app_drawer.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  final _courseService = CourseService();
  final _payoutService = PayoutService();
  final _verificationService = VerificationService();
  final _profileService = ProfileService();
  late Future<List<Course>> _coursesFuture;
  // Starts as true so the red dot doesn't flash before we know.
  bool _hasPayoutNumber = true;
  // Null while loading (or if loading failed). The database still blocks
  // unapproved teachers, so null never lets anyone publish by mistake.
  TeacherVerification? _verification;
  bool _checkingStatus = false;
  MyProfile? _me;

  // Wide screens: is the left menu panel showing? Hidden until the 3-line
  // icon is clicked, hidden again when it is clicked once more.
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    _coursesFuture = _courseService.fetchMyCourses();
    _loadPayoutStatus();
    _loadVerification();
    _loadMe();
  }

  Future<void> _loadMe() async {
    try {
      final me = await _profileService.fetchMyBasicProfile();
      if (!mounted) return;
      setState(() => _me = me);
    } catch (_) {
      // The menu falls back to the name saved at sign-up.
    }
  }

  User? get _user => Supabase.instance.client.auth.currentUser;

  String get _name {
    final fromProfile = _me?.fullName.trim() ?? '';
    if (fromProfile.isNotEmpty) return fromProfile;
    final fromLogin = _user?.userMetadata?['full_name'];
    if (fromLogin is String && fromLogin.trim().isNotEmpty) return fromLogin.trim();
    return 'Teacher';
  }

  String get _email => _me?.email.isNotEmpty == true ? _me!.email : (_user?.email ?? '');

  Future<void> _loadPayoutStatus() async {
    try {
      final number = await _payoutService.fetchBkashNumber();
      if (!mounted) return;
      setState(() => _hasPayoutNumber = number != null);
    } catch (_) {
      // Ignore: the dot just stays hidden.
    }
  }

  Future<void> _loadVerification() async {
    if (mounted) setState(() => _checkingStatus = true);
    try {
      final verification = await _verificationService.fetchMine();
      if (!mounted) return;
      setState(() => _verification = verification);
    } catch (_) {
      // Ignore: no banner is shown if the status can't be loaded.
    } finally {
      if (mounted) setState(() => _checkingStatus = false);
    }
  }

  bool get _canCreateCourses => _verification == null || _verification!.isApproved;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openVerification() async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherVerificationPage(existing: _verification),
      ),
    );
    if (submitted == true) {
      await _loadVerification();
      _showMessage('Application submitted. We will review it soon.');
    }
  }

  /// The menu's "Verification" item.
  void _onVerificationTap() {
    final verification = _verification;
    if (verification == null) {
      _loadVerification();
      _showMessage('Checking your verification status...');
      return;
    }
    if (verification.isApproved) {
      _showMessage('Your teacher account is verified. You can publish courses.');
      return;
    }
    _openVerification();
  }

  Future<void> _openPayoutSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PayoutSettingsPage()),
    );
    _loadPayoutStatus();
  }

  Future<void> _openEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditTeacherProfilePage()),
    );
    // The name or photo may have changed.
    _loadMe();
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _refresh() {
    setState(() {
      _coursesFuture = _courseService.fetchMyCourses();
    });
  }

  Future<void> _addCourse() async {
    if (!_canCreateCourses) {
      _showMessage('Your account must be approved before you can create courses.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateCoursePage()),
    );
    _refresh();
  }

  Future<void> _deleteCourse(Course course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this course?'),
        content: Text('"${course.title}" and all its videos and materials will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _courseService.deleteCourse(course.id);
      _refresh();
    } catch (e) {
      _showMessage('Failed to delete course.');
    }
  }

  List<DrawerEntry> get _entries {
    final verification = _verification;
    return [
      DrawerEntry(
        icon: Icons.menu_book_outlined,
        label: 'My courses',
        selected: true,
        onTap: _refresh,
      ),
      DrawerEntry(
        icon: Icons.badge_outlined,
        label: 'Edit profile',
        onTap: _openEditProfile,
      ),
      DrawerEntry(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Payout settings',
        badge: !_hasPayoutNumber,
        onTap: _openPayoutSettings,
      ),
      DrawerEntry(
        icon: verification != null && verification.isApproved
            ? Icons.verified_outlined
            : Icons.verified_user_outlined,
        label: verification != null && verification.isApproved
            ? 'Verified teacher'
            : 'Verification',
        badge: verification != null && !verification.isApproved,
        onTap: _onVerificationTap,
      ),
    ];
  }

  Widget _buildVerificationBanner() {
    final verification = _verification;
    if (verification == null || verification.isApproved) {
      return const SizedBox.shrink();
    }

    final Color color;
    final IconData icon;
    final String title;
    final String message;
    final String actionLabel;

    if (verification.isRejected) {
      color = Colors.red;
      icon = Icons.error_outline;
      title = 'Application not approved';
      final reason = (verification.note ?? '').trim();
      message = reason.isEmpty
          ? 'Please update your details and submit again.'
          : 'Reason: $reason';
      actionLabel = 'Update and resubmit';
    } else if (verification.hasSubmitted) {
      color = AppColors.primary;
      icon = Icons.hourglass_top;
      title = 'Application under review';
      message = 'You can create courses as soon as an administrator approves your account.';
      actionLabel = 'Edit answers';
    } else {
      color = AppColors.accent;
      icon = Icons.verified_user_outlined;
      title = 'Verify your account to publish courses';
      message = 'Answer a few quick questions about your teaching background.';
      actionLabel = 'Start verification';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: TextStyle(color: AppColors.textMuted, height: 1.35)),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton(onPressed: _openVerification, child: Text(actionLabel)),
              if (!verification.isRejected && verification.hasSubmitted)
                TextButton(
                  onPressed: _checkingStatus ? null : _loadVerification,
                  child: Text(_checkingStatus ? 'Checking...' : 'Check status'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _courseCard(Course course) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CourseDetailPage(course: course)),
          );
          _refresh();
        },
        child: Row(
          children: [
            SizedBox(
              width: 90,
              height: 90,
              child: course.thumbnailUrl != null
                  ? Image.network(course.thumbnailUrl!, fit: BoxFit.cover)
                  : Container(
                      color: AppColors.border,
                      child: const Icon(Icons.image_outlined),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.description,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '৳${course.price.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Delete course',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _deleteCourse(course),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseList() {
    return FutureBuilder<List<Course>>(
      future: _coursesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Something went wrong: ${snapshot.error}'));
        }
        final courses = snapshot.data ?? [];
        if (courses.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.menu_book_outlined, size: 64, color: AppColors.textMuted),
                  const SizedBox(height: 16),
                  const Text(
                    'No courses yet',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _canCreateCourses
                        ? 'Tap the + button to create your first course'
                        : 'You can create courses once your account is approved',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          // Extra space at the bottom so the Add Course button never hides a card.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: courses.length,
          itemBuilder: (context, index) => _courseCard(courses[index]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    // On big screens the list stays a comfortable width instead of
    // stretching from edge to edge.
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          children: [
            _buildVerificationBanner(),
            Expanded(child: _buildCourseList()),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        // Wide screens: our own 3-line button that shows / hides the panel.
        // Phones: leave it to Flutter, which opens the slide-out drawer.
        leading: isWide
            ? IconButton(
                tooltip: _menuOpen ? 'Hide menu' : 'Show menu',
                icon: const Icon(Icons.menu),
                onPressed: () => setState(() => _menuOpen = !_menuOpen),
              )
            : null,
      ),
      drawer: isWide
          ? null
          : AppDrawer(
              name: _name,
              email: _email,
              avatarUrl: _me?.avatarUrl,
              onProfileTap: _openEditProfile,
              onLogout: _logout,
              entries: _entries,
            ),
      body: isWide
          ? Row(
              children: [
                if (_menuOpen) ...[
                  SizedBox(
                    width: 280,
                    child: Material(
                      color: Colors.white,
                      child: AppMenuPanel(
                        name: _name,
                        email: _email,
                        avatarUrl: _me?.avatarUrl,
                        entries: _entries,
                        onProfileTap: _openEditProfile,
                        onLogout: _logout,
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(child: content),
              ],
            )
          : content,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCourse,
        backgroundColor: _canCreateCourses ? null : AppColors.border,
        foregroundColor: _canCreateCourses ? null : AppColors.textMuted,
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
    );
  }
}