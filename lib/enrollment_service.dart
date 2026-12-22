import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/enrolled_student.dart';

class EnrollmentService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Students who bought [courseId]. The database only returns rows if the
  /// logged-in user is the teacher who owns that course.
  Future<List<EnrolledStudent>> fetchEnrolledStudents(String courseId) async {
    final data = await _client.rpc(
      'get_course_students',
      params: {'p_course_id': courseId},
    );
    return (data as List)
        .map((row) => EnrolledStudent.fromMap(row as Map<String, dynamic>))
        .toList();
  }
}