import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/announcement.dart';

class AnnouncementService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Newest first. Teachers see their own courses; students see the courses
  /// they are enrolled in (enforced by the database).
  Future<List<Announcement>> fetchAnnouncements(String courseId) async {
    final data = await _client
        .from('announcements')
        .select()
        .eq('course_id', courseId)
        .order('created_at', ascending: false);
    return (data as List)
        .map((row) => Announcement.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> post({required String courseId, required String message}) async {
    await _client.from('announcements').insert({
      'course_id': courseId,
      'message': message,
    });
  }

  Future<void> delete(String id) async {
    await _client.from('announcements').delete().eq('id', id);
  }
}