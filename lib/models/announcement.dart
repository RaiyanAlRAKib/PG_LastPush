class Announcement {
  final String id;
  final String courseId;
  final String message;
  final DateTime createdAt;

  const Announcement({
    required this.id,
    required this.courseId,
    required this.message,
    required this.createdAt,
  });

  factory Announcement.fromMap(Map<String, dynamic> map) {
    return Announcement(
      id: map['id'] as String,
      courseId: map['course_id'] as String,
      message: map['message'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}