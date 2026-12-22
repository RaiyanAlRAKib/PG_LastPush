import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/teacher_profile.dart';

/// Who is teaching: photo (or first letter), name, title/workplace and bio.
class InstructorCard extends StatelessWidget {
  final TeacherProfile teacher;

  const InstructorCard({super.key, required this.teacher});

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (teacher.title != null && teacher.title!.trim().isNotEmpty) teacher.title!.trim(),
      if (teacher.workplace != null && teacher.workplace!.trim().isNotEmpty)
        teacher.workplace!.trim(),
    ];
    final hasPhoto = teacher.avatarUrl != null && teacher.avatarUrl!.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              backgroundImage: hasPhoto ? NetworkImage(teacher.avatarUrl!) : null,
              onBackgroundImageError: hasPhoto ? (_, __) {} : null,
              child: hasPhoto
                  ? null
                  : Text(
                      teacher.fullName.isNotEmpty ? teacher.fullName[0].toUpperCase() : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        color: AppColors.primary,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    teacher.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  if (subtitleParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ],
                  if (teacher.bio != null && teacher.bio!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      teacher.bio!,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}