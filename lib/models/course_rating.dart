class CourseRating {
  final String id;
  final String studentId;
  final String studentName;
  final int rating;
  final String? review;
  final DateTime createdAt;

  CourseRating({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.rating,
    required this.review,
    required this.createdAt,
  });

  factory CourseRating.fromMap(Map<String, dynamic> map) {
    return CourseRating(
      id: map['id'] as String,
      studentId: map['student_id'] as String,
      studentName: (map['full_name'] as String?) ?? 'Student',
      rating: (map['rating'] as num).toInt(),
      review: map['review'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}