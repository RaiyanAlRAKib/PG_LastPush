import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Round avatar: the user's photo when there is one, otherwise the first
/// letter of their name.
class InitialAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool onDark;
  final String? imageUrl;

  const InitialAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.onDark = false,
    this.imageUrl,
  });

  Widget _letterCircle() {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onDark
            ? Colors.white.withValues(alpha: 0.22)
            : AppColors.primary.withValues(alpha: 0.12),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: onDark ? Colors.white : AppColors.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) return _letterCircle();
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // If the picture cannot load, fall back to the letter.
        errorBuilder: (_, __, ___) => _letterCircle(),
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _letterCircle(),
      ),
    );
  }
}

class DrawerEntry {
  final IconData icon;
  final String label;
  final bool selected;

  /// Shows a small red dot on the icon ("needs your attention").
  final bool badge;
  final VoidCallback onTap;

  const DrawerEntry({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge = false,
  });
}

/// The contents of the left menu: photo, name + email on top, a list of pages,
/// Log out at the bottom. Used inside the slide-out [AppDrawer] on phones and
/// as an open/close side panel on wide screens.
class AppMenuPanel extends StatelessWidget {
  final String name;
  final String email;
  final String? avatarUrl;
  final List<DrawerEntry> entries;
  final VoidCallback onProfileTap;
  final VoidCallback onLogout;

  /// True when shown inside a Drawer, so a tap closes the drawer first.
  final bool closeDrawerOnTap;

  const AppMenuPanel({
    super.key,
    required this.name,
    required this.email,
    required this.entries,
    required this.onProfileTap,
    required this.onLogout,
    this.avatarUrl,
    this.closeDrawerOnTap = false,
  });

  void _run(BuildContext context, VoidCallback action) {
    if (closeDrawerOnTap) Navigator.pop(context);
    action();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => _run(context, onProfileTap),
          child: Container(
            width: double.infinity,
            color: AppColors.primary,
            padding: EdgeInsets.fromLTRB(
              20,
              (closeDrawerOnTap ? MediaQuery.paddingOf(context).top : 0) + 24,
              12,
              22,
            ),
            child: Row(
              children: [
                InitialAvatar(
                  name: name,
                  size: 56,
                  onDark: true,
                  imageUrl: avatarUrl,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            children: [
              for (final entry in entries)
                ListTile(
                  leading: entry.badge
                      ? Badge(smallSize: 9, child: Icon(entry.icon))
                      : Icon(entry.icon),
                  title: Text(
                    entry.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  selected: entry.selected,
                  selectedColor: AppColors.primary,
                  selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  onTap: () => _run(context, entry.onTap),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: ListTile(
            leading: const Icon(Icons.logout),
            title: const Text(
              'Log out',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            onTap: () => _run(context, onLogout),
          ),
        ),
      ],
    );
  }
}

/// The slide-out version of the menu (phones).
class AppDrawer extends StatelessWidget {
  final String name;
  final String email;
  final String? avatarUrl;
  final List<DrawerEntry> entries;
  final VoidCallback onProfileTap;
  final VoidCallback onLogout;

  const AppDrawer({
    super.key,
    required this.name,
    required this.email,
    required this.entries,
    required this.onProfileTap,
    required this.onLogout,
    this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: AppMenuPanel(
        name: name,
        email: email,
        avatarUrl: avatarUrl,
        entries: entries,
        onProfileTap: onProfileTap,
        onLogout: onLogout,
        closeDrawerOnTap: true,
      ),
    );
  }
}