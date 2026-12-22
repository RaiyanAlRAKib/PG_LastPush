import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/my_profile.dart';
import 'models/teacher_profile.dart';

class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Public instructor info for [teacherId] — any logged-in user can see
  /// this (the "Anyone can read teacher profiles" RLS policy), since a
  /// student needs to see who's teaching before they buy a course.
  Future<TeacherProfile> fetchTeacherProfile(String teacherId) async {
    final data = await _client
        .from('profiles')
        .select('id, full_name, title, workplace, bio, avatar_url')
        .eq('id', teacherId)
        .single();
    return TeacherProfile.fromMap(data);
  }

  /// The logged-in teacher's own profile, for the edit screen.
  Future<TeacherProfile> fetchMyProfile() async {
    final userId = _client.auth.currentUser!.id;
    return fetchTeacherProfile(userId);
  }

  /// Goes through a security-definer database function rather than a
  /// direct table update, so a teacher can only ever change their own
  /// name/title/workplace/bio — never their role or approval status.
  Future<void> updateMyTeacherProfile({
    required String fullName,
    String? title,
    String? workplace,
    String? bio,
  }) async {
    await _client.rpc('update_my_teacher_profile', params: {
      'p_full_name': fullName,
      'p_title': title,
      'p_workplace': workplace,
      'p_bio': bio,
    });
  }

  // ---------- Profile photo (teachers and students) ----------

  /// Works out the image type from the first bytes of the file, so a wrongly
  /// named file can't sneak in. Returns null for anything but JPG/PNG/WebP.
  String? _imageContentType(Uint8List b) {
    if (b.length < 12) return null;
    if (b[0] == 0xFF && b[1] == 0xD8) return 'image/jpeg';
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return 'image/png';
    }
    if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
        b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  /// Uploads the logged-in user's photo (replacing the old one) and saves the
  /// link on their profile. Returns the new photo address.
  Future<String> uploadMyAvatar(Uint8List bytes) async {
    final contentType = _imageContentType(bytes);
    if (contentType == null) {
      throw const FormatException('Please choose a JPG, PNG or WebP photo.');
    }

    final userId = _client.auth.currentUser!.id;
    final path = '$userId/avatar';

    await _client.storage.from('avatars').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );

    // The "?v=" part makes phones and browsers fetch the new picture instead
    // of showing the old one from their cache.
    final url = '${_client.storage.from('avatars').getPublicUrl(path)}'
        '?v=${DateTime.now().millisecondsSinceEpoch}';

    await _client.rpc('set_my_avatar', params: {'p_url': url});
    return url;
  }

  Future<void> removeMyAvatar() async {
    final userId = _client.auth.currentUser!.id;
    await _client.rpc('set_my_avatar', params: {'p_url': null});
    try {
      await _client.storage.from('avatars').remove(['$userId/avatar']);
    } catch (_) {
      // The link is already cleared; a leftover file is harmless.
    }
  }

  // ---------- Basic profile (name, email, phone, photo) for any logged-in user ----------

  /// Name, phone and photo of the logged-in user, plus the email they signed up with.
  Future<MyProfile> fetchMyBasicProfile() async {
    final user = _client.auth.currentUser!;

    final profile = await _client
        .from('profiles')
        .select('full_name, avatar_url')
        .eq('id', user.id)
        .single();

    String? phone;
    try {
      final contact = await _client
          .from('user_contacts')
          .select('phone')
          .eq('user_id', user.id)
          .maybeSingle();
      phone = contact?['phone'] as String?;
    } catch (_) {
      // The phone is optional: never block the app if it cannot be read.
    }

    return MyProfile(
      fullName: (profile['full_name'] as String?) ?? '',
      email: user.email ?? '',
      phone: phone,
      avatarUrl: profile['avatar_url'] as String?,
    );
  }

  /// Saves name + phone through the security-definer function, so the
  /// role and approval fields can never be touched from the app.
  Future<void> updateMyBasicProfile({
    required String fullName,
    String? phone,
  }) async {
    await _client.rpc('update_my_basic_profile', params: {
      'p_full_name': fullName,
      'p_phone': phone,
    });
    try {
      // Keep the name stored with the login in step with the profile.
      await _client.auth.updateUser(
        UserAttributes(data: {'full_name': fullName}),
      );
    } catch (_) {
      // Not critical.
    }
  }
}