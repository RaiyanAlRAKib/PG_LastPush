import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/course_rating.dart';

class RatingService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Every rating/review left for [courseId], newest first. This is public:
  /// students who haven't bought the course can see it too, same as the
  /// teacher who owns it.
  Future<List<CourseRating>> fetchRatings(String courseId) async {
    final data = await _client.rpc(
      'get_course_ratings',
      params: {'p_course_id': courseId},
    );
    return (data as List)
        .map((row) => CourseRating.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// The logged-in student's own rating for this course, if they left one.
  Future<CourseRating?> fetchMyRating(String courseId) async {
    final userId = _client.auth.currentUser!.id;
    final data = await _client
        .from('course_ratings')
        .select()
        .eq('course_id', courseId)
        .eq('student_id', userId)
        .maybeSingle();
    if (data == null) return null;
    return CourseRating(
      id: data['id'] as String,
      studentId: data['student_id'] as String,
      studentName: '',
      rating: (data['rating'] as num).toInt(),
      review: data['review'] as String?,
      createdAt: DateTime.parse(data['created_at'] as String).toLocal(),
    );
  }

  /// Creates the student's rating for this course, or replaces their
  /// previous one. The database only allows this if the student actually
  /// bought the course — see the course_ratings RLS insert policy.
  Future<void> submitRating({
    required String courseId,
    required int rating,
    String? review,
  }) async {
    final userId = _client.auth.currentUser!.id;
    await _client.from('course_ratings').upsert(
      {
        'course_id': courseId,
        'student_id': userId,
        'rating': rating,
        'review': review,
      },
      onConflict: 'course_id,student_id',
    );
  }

  Future<void> deleteMyRating(String courseId) async {
    final userId = _client.auth.currentUser!.id;
    await _client
        .from('course_ratings')
        .delete()
        .eq('course_id', courseId)
        .eq('student_id', userId);
  }
}