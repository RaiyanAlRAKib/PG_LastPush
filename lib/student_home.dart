import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'explore_courses_tab.dart';
import 'login_page.dart';
import 'models/my_profile.dart';
import 'my_courses_tab.dart';
import 'notification_service.dart';
import 'profile_service.dart';
import 'student_profile_page.dart';
import 'widgets/app_drawer.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  static const _titles = ['Explore', 'My courses'];

  // Both tabs listen to this. Bumping it makes them reload their data.
  final _changeSignal = ValueNotifier<int>(0);
  final _profileService = ProfileService();
  int _index = 0;
  MyProfile? _me;

  // Wide screens: is the left menu panel showing? Hidden until the 3-line
  // icon is clicked, hidden again when it is clicked once more.
  bool _menuOpen = false;

  @override
  void initState() {
    super.initState();
    // Asks for notification permission and saves this phone's push token.
    NotificationService.registerForCurrentUser();
    _loadMe();
  }

  @override
  void dispose() {
    _changeSignal.dispose();
    super.dispose();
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
    return 'Student';
  }

  String get _email => _me?.email.isNotEmpty == true ? _me!.email : (_user?.email ?? '');

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StudentProfilePage()),
    );
    // Reload even if the student just pressed Back: they may have changed
    // their photo without pressing Save.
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

  List<DrawerEntry> get _entries => [
        DrawerEntry(
          icon: Icons.explore_outlined,
          label: 'Explore',
          selected: _index == 0,
          onTap: () => setState(() => _index = 0),
        ),
        DrawerEntry(
          icon: Icons.school_outlined,
          label: 'My courses',
          selected: _index == 1,
          onTap: () => setState(() => _index = 1),
        ),
        DrawerEntry(
          icon: Icons.person_outline,
          label: 'My profile',
          onTap: _openProfile,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final content = IndexedStack(
      index: _index,
      children: [
        ExploreCoursesTab(changeSignal: _changeSignal),
        MyCoursesTab(changeSignal: _changeSignal),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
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
              onProfileTap: _openProfile,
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
                        onProfileTap: _openProfile,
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
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.school_outlined),
                  selectedIcon: Icon(Icons.school),
                  label: 'My courses',
                ),
              ],
            ),
    );
  }
}