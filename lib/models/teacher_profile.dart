class TeacherProfile {
  final String id;
  final String fullName;
  final String? title;
  final String? workplace;
  final String? bio;
  final String? avatarUrl;

  TeacherProfile({
    required this.id,
    required this.fullName,
    required this.title,
    required this.workplace,
    required this.bio,
    this.avatarUrl,
  });

  factory TeacherProfile.fromMap(Map<String, dynamic> map) {
    return TeacherProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? 'Teacher',
      title: map['title'] as String?,
      workplace: map['workplace'] as String?,
      bio: map['bio'] as String?,
      avatarUrl: map['avatar_url'] as String?,
    );
  }
}